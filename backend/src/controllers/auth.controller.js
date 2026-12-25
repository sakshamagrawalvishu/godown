/**
 * Authentication controllers: open multi-tenant signup (register), login, me.
 *
 * - Public registration creates a NEW OWNER with their own isolated workspace.
 *   Public callers can never supply an `owner` id or join someone else's business.
 * - Staff accounts are created by an OWNER/MANAGER via POST /api/users.
 */

const crypto = require('crypto');
const User = require('../models/User');
const PasswordResetToken = require('../models/PasswordResetToken');
const asyncHandler = require('../utils/asyncHandler');
const { signToken } = require('../utils/jwt');
const { isMailerConfigured, sendPasswordResetOtpEmail } = require('../utils/mailer');

const EMAIL_RE = /^\S+@\S+\.\S+$/;
const OTP_RE = /^\d{6}$/;
const RESET_TTL_MS = 10 * 60 * 1000;
const MAX_RESET_ATTEMPTS = 5;

function hashOtp(otp) {
  return crypto.createHash('sha256').update(String(otp)).digest('hex');
}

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

const forgotPassword = asyncHandler(async (req, res) => {
  const { email } = req.body || {};
  if (!email || !EMAIL_RE.test(String(email))) {
    return res.status(400).json({ success: false, message: 'Please provide a valid email address.' });
  }

  if (!isMailerConfigured()) {
    return res.status(503).json({
      success: false,
      message:
        'Password reset email is not configured yet. Add RESEND_API_KEY in Render environment variables.',
    });
  }

  const normalizedEmail = String(email).toLowerCase().trim();
  const user = await User.findOne({ email: normalizedEmail, isActive: true });

  // Generic success response prevents email enumeration.
  const genericOk = () =>
    res.status(200).json({
      success: true,
      message: 'If an account exists for that email, a 6-digit reset code has been sent.',
    });

  if (!user) return genericOk();

  const otp = String(crypto.randomInt(100000, 1000000));
  await PasswordResetToken.deleteMany({ user: user._id, used: false });
  await PasswordResetToken.create({
    user: user._id,
    otpHash: hashOtp(otp),
    expiresAt: new Date(Date.now() + RESET_TTL_MS),
  });

  await sendPasswordResetOtpEmail({ to: user.email, name: user.name, otp });
  return genericOk();
});

const resetPassword = asyncHandler(async (req, res) => {
  const { email, otp, newPassword } = req.body || {};
  if (!email || !EMAIL_RE.test(String(email))) {
    return res.status(400).json({ success: false, message: 'Please provide a valid email address.' });
  }
  if (!otp || !OTP_RE.test(String(otp).trim())) {
    return res.status(400).json({ success: false, message: 'Enter the 6-digit reset code.' });
  }
  if (!newPassword || String(newPassword).length < 6) {
    return res.status(400).json({ success: false, message: 'New password must be at least 6 characters.' });
  }

  const normalizedEmail = String(email).toLowerCase().trim();
  const user = await User.findOne({ email: normalizedEmail, isActive: true });
  if (!user) {
    return res.status(400).json({ success: false, message: 'Invalid or expired reset code.' });
  }

  const record = await PasswordResetToken.findOne({
    user: user._id,
    used: false,
    expiresAt: { $gt: new Date() },
  }).sort({ createdAt: -1 });

  if (!record) {
    return res.status(400).json({ success: false, message: 'Invalid or expired reset code.' });
  }
  if (record.attempts >= MAX_RESET_ATTEMPTS) {
    record.used = true;
    await record.save();
    return res.status(429).json({
      success: false,
      message: 'Too many invalid attempts. Request a new reset code.',
    });
  }

  const expected = Buffer.from(record.otpHash, 'hex');
  const actual = Buffer.from(hashOtp(String(otp).trim()), 'hex');
  const matched = expected.length === actual.length && crypto.timingSafeEqual(expected, actual);

  if (!matched) {
    record.attempts += 1;
    await record.save();
    return res.status(400).json({ success: false, message: 'Invalid reset code. Please check and try again.' });
  }

  user.password = String(newPassword);
  await user.save();

  record.used = true;
  await record.save();

  return res.status(200).json({
    success: true,
    message: 'Password reset successfully. You can now log in.',
  });
});

module.exports = { register, login, me, forgotPassword, resetPassword };
