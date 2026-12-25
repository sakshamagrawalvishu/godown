/**
 * Authentication controllers: open multi-tenant signup (register), login, me.
 *
 * - Public registration creates a NEW OWNER with their own isolated workspace.
 *   Public callers can never supply an `owner` id or join someone else's business.
 * - Staff accounts are created by an OWNER/MANAGER via POST /api/users.
 */

const User = require('../models/User');
const asyncHandler = require('../utils/asyncHandler');
const { signToken } = require('../utils/jwt');

const EMAIL_RE = /^\S+@\S+\.\S+$/;

async function hydrateUserResponse(user) {
  if (!user) return null;
  if (user.assignedGodown && typeof user.assignedGodown !== 'object') {
    await user.populate('assignedGodown', 'name location');
  }
  let businessName = user.businessName || '';
  if (user.role !== 'OWNER' && user.owner) {
    const ownerDoc = await User.findById(user.owner).select('businessName name');
    if (ownerDoc) {
      businessName = ownerDoc.businessName || ownerDoc.name || '';
    }
  }
  return user.toSafeJSON({ businessName });
}

const register = asyncHandler(async (req, res) => {
  const { name, email, password, businessName, mobile } = req.body || {};

  if (!name || !email || !password) {
    return res.status(400).json({ success: false, message: 'Name, email and password are required.' });
  }
  if (!EMAIL_RE.test(String(email))) {
    return res.status(400).json({ success: false, message: 'Please provide a valid email address.' });
  }
  if (String(password).length < 6) {
    return res.status(400).json({ success: false, message: 'Password must be at least 6 characters.' });
  }

  const normalizedEmail = String(email).toLowerCase().trim();
  const existing = await User.findOne({ email: normalizedEmail });
  if (existing) {
    return res.status(409).json({ success: false, message: 'Email is already registered.' });
  }

  const trimmedName = String(name).trim();
  const trimmedBiz = businessName && String(businessName).trim()
    ? String(businessName).trim()
    : `${trimmedName}'s Business`;

  const user = await User.create({
    name: trimmedName,
    businessName: trimmedBiz,
    mobile: mobile ? String(mobile).trim() : '',
    email: normalizedEmail,
    password,
    role: 'OWNER',
    owner: null,
  });

  const token = signToken(user);

  return res.status(201).json({
    success: true,
    message: 'Business workspace created successfully.',
    data: { token, user: await hydrateUserResponse(user) },
  });
});

const login = asyncHandler(async (req, res) => {
  const { email, password } = req.body || {};

  if (!email || !password) {
    return res.status(400).json({ success: false, message: 'Email and password are required.' });
  }

  const invalidCredentials = () =>
    res.status(401).json({ success: false, message: 'Invalid email or password.' });

  const user = await User.findOne({ email: String(email).toLowerCase().trim() })
    .select('+password')
    .populate('assignedGodown', 'name location');
  if (!user) return invalidCredentials();

  const matches = await user.comparePassword(password);
  if (!matches) return invalidCredentials();

  if (!user.isActive) {
    return res.status(403).json({ success: false, message: 'Account is deactivated. Contact the owner.' });
  }

  const token = signToken(user);

  return res.status(200).json({
    success: true,
    message: 'Login successful.',
    data: { token, user: await hydrateUserResponse(user) },
  });
});

const me = asyncHandler(async (req, res) => {
  const user = await User.findById(req.user.id).populate('assignedGodown', 'name location');
  if (!user || !user.isActive) {
    return res.status(401).json({ success: false, message: 'User not found or deactivated.' });
  }
  return res.status(200).json({ success: true, data: { user: await hydrateUserResponse(user) } });
});

module.exports = { register, login, me };
