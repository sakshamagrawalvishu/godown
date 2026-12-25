/**
 * Ownership helpers — multi-tenant workspace isolation.
 *
 * - OWNER: effective owner id is req.user.id.
 * - Any staff role (MANAGER, GODOWN_INCHARGE, SALES, DELIVERY, STAFF):
 *   effective owner id is the linked User.owner.
 *   Legacy records with owner=null are denied (403) — deny-by-default.
 */

const User = require('../models/User');

async function resolveOwnerId(req) {
  if (!req.user) return null;
  const role = String(req.user.role || '').toUpperCase();
  if (role === 'OWNER') return String(req.user.id);
  if (User.STAFF_ROLES.includes(role)) {
    const staff = await User.findById(req.user.id).select('owner isActive');
    if (!staff || !staff.isActive) return null;
    return staff.owner ? String(staff.owner) : null;
  }
  return null;
}

async function requireOwnerScope(req, res) {
  const ownerId = await resolveOwnerId(req);
  if (!ownerId) {
    res.status(403).json({
      success: false,
      message: 'Forbidden. Account is not assigned to an active business workspace.',
    });
    return null;
  }
  return ownerId;
}

module.exports = { resolveOwnerId, requireOwnerScope };
