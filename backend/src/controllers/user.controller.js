/**
 * Staff management controllers — OWNER and MANAGER only (enforced in routes).
 * Scoped strictly to the caller's workspace owner id.
 */

const mongoose = require('mongoose');
const User = require('../models/User');
const Godown = require('../models/Godown');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { logActivity } = require('../utils/stock');

const EMAIL_RE = /^\S+@\S+\.\S+$/;

function badId(res, id, label) {
  if (!mongoose.isValidObjectId(id)) {
    res.status(400).json({ success: false, message: `Invalid ${label || 'id'}.` });
    return true;
  }
  return false;
}

const createStaff = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { name, email, password, role, mobile, assignedGodown } = req.body || {};

  if (!name || !email || !password) {
    return res.status(400).json({ success: false, message: 'Name, email and password are required.' });
  }
  if (!EMAIL_RE.test(String(email))) {
    return res.status(400).json({ success: false, message: 'Please provide a valid email address.' });
  }
  if (String(password).length < 6) {
    return res.status(400).json({ success: false, message: 'Password must be at least 6 characters.' });
  }

  const normalizedRole = role ? String(role).toUpperCase().trim() : 'STAFF';
  if (!User.STAFF_ROLES.includes(normalizedRole)) {
    return res.status(400).json({
      success: false,
      message: `Role must be one of: ${User.STAFF_ROLES.join(', ')}.`,
    });
  }
  if (req.user.role === 'MANAGER' && normalizedRole === 'MANAGER') {
    return res.status(403).json({ success: false, message: 'Only the owner can create manager accounts.' });
  }

  let godownId = null;
  if (assignedGodown) {
    if (badId(res, assignedGodown, 'godown id')) return undefined;
    const exists = await Godown.exists({ _id: assignedGodown, owner: ownerId });
    if (!exists) return res.status(404).json({ success: false, message: 'Assigned godown not found.' });
    godownId = assignedGodown;
  }

  const normalizedEmail = String(email).toLowerCase().trim();
  const existing = await User.findOne({ email: normalizedEmail });
  if (existing) {
    return res.status(409).json({ success: false, message: 'Email is already registered.' });
  }

  const staff = await User.create({
    name: String(name).trim(),
    email: normalizedEmail,
    password,
    role: normalizedRole,
    mobile: mobile ? String(mobile).trim() : '',
    assignedGodown: godownId,
    owner: ownerId,
  });
  await staff.populate('assignedGodown', 'name location');

  await logActivity({
    ownerId,
    type: 'staff',
    title: `Staff added: ${staff.name}`,
    subtitle: `${staff.role}${staff.assignedGodown?.name ? ` · ${staff.assignedGodown.name}` : ''}`,
    actorId: req.user.id,
  });

  return res.status(201).json({
    success: true,
    message: 'Staff account created.',
    data: { user: staff.toSafeJSON() },
  });
});

const listStaff = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const includeOwner = req.query.includeOwner === 'true';
  const roleFilter = req.query.role ? String(req.query.role).toUpperCase().trim() : null;

  if (roleFilter === 'OWNER') {
    const ownerDoc = await User.findById(ownerId).populate('assignedGodown', 'name location');
    return res.status(200).json({
      success: true,
      data: { users: ownerDoc ? [ownerDoc.toSafeJSON()] : [] },
    });
  }

  const query = { owner: ownerId };
  if (roleFilter && User.STAFF_ROLES.includes(roleFilter)) {
    query.role = roleFilter;
  } else {
    query.role = { $in: User.STAFF_ROLES };
  }

  const staff = await User.find(query)
    .populate('assignedGodown', 'name location')
    .sort({ createdAt: -1 });

  let users = staff.map((u) => u.toSafeJSON());
  if (includeOwner) {
    const ownerDoc = await User.findById(ownerId);
    if (ownerDoc) users = [ownerDoc.toSafeJSON(), ...users];
  }

  return res.status(200).json({ success: true, data: { users } });
});

const updateStaff = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'user id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const user = await User.findOne({ _id: req.params.id, owner: ownerId });
  if (!user) return res.status(404).json({ success: false, message: 'Staff member not found.' });

  if (req.user.role === 'MANAGER' && user.role === 'MANAGER') {
    return res.status(403).json({ success: false, message: 'Only the owner can edit manager accounts.' });
  }

  const { name, mobile, role, assignedGodown, isActive, password } = req.body || {};

  if (name !== undefined && String(name).trim()) user.name = String(name).trim();
  if (mobile !== undefined) user.mobile = String(mobile).trim();
  if (isActive !== undefined) user.isActive = Boolean(isActive);
  if (role !== undefined) {
    const normalizedRole = String(role).toUpperCase().trim();
    if (!User.STAFF_ROLES.includes(normalizedRole)) {
      return res.status(400).json({
        success: false,
        message: `Role must be one of: ${User.STAFF_ROLES.join(', ')}.`,
      });
    }
    if (req.user.role === 'MANAGER' && normalizedRole === 'MANAGER') {
      return res.status(403).json({ success: false, message: 'Only the owner can assign MANAGER role.' });
    }
    user.role = normalizedRole;
  }
  if (assignedGodown !== undefined) {
    if (!assignedGodown) {
      user.assignedGodown = null;
    } else {
      if (badId(res, assignedGodown, 'godown id')) return undefined;
      const exists = await Godown.exists({ _id: assignedGodown, owner: ownerId });
      if (!exists) return res.status(404).json({ success: false, message: 'Assigned godown not found.' });
      user.assignedGodown = assignedGodown;
    }
  }
  if (password !== undefined && String(password).length > 0) {
    if (String(password).length < 6) {
      return res.status(400).json({ success: false, message: 'Password must be at least 6 characters.' });
    }
    user.password = password;
  }

  await user.save();
  await user.populate('assignedGodown', 'name location');

  return res.status(200).json({
    success: true,
    message: 'Staff account updated.',
    data: { user: user.toSafeJSON() },
  });
});

const deleteStaff = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'user id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const user = await User.findOne({ _id: req.params.id, owner: ownerId });
  if (!user) return res.status(404).json({ success: false, message: 'Staff member not found.' });

  if (String(user._id) === String(req.user.id)) {
    return res.status(400).json({ success: false, message: 'You cannot delete your own account.' });
  }
  if (req.user.role === 'MANAGER' && user.role === 'MANAGER') {
    return res.status(403).json({ success: false, message: 'Only the owner can remove manager accounts.' });
  }

  await user.deleteOne();

  await logActivity({
    ownerId,
    type: 'staff',
    title: `Staff removed: ${user.name}`,
    subtitle: `${user.role}`,
    actorId: req.user.id,
  });

  return res.status(200).json({ success: true, message: 'Staff account deleted.' });
});

module.exports = { createStaff, listStaff, updateStaff, deleteStaff };
