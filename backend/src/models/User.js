/**
 * User model — multi-tenant Owner + Staff roles.
 *
 * - Public signup creates an OWNER with their own isolated workspace (businessName).
 * - OWNER creates staff accounts scoped via owner=workspaceOwnerId.
 * - Legacy STAFF role is kept for backward compatibility with existing accounts.
 */

const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const ALL_ROLES = ['OWNER', 'MANAGER', 'GODOWN_INCHARGE', 'SALES', 'DELIVERY', 'STAFF'];
const STAFF_ROLES = ['MANAGER', 'GODOWN_INCHARGE', 'SALES', 'DELIVERY', 'STAFF'];

const userSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: [true, 'Name is required'],
      trim: true,
      maxlength: [100, 'Name must be at most 100 characters'],
    },
    businessName: {
      type: String,
      trim: true,
      maxlength: [140, 'Business name must be at most 140 characters'],
      default: '',
    },
    mobile: {
      type: String,
      trim: true,
      maxlength: [20, 'Mobile must be at most 20 characters'],
      default: '',
    },
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,
      lowercase: true,
      trim: true,
      match: [/^\S+@\S+\.\S+$/, 'Please provide a valid email address'],
    },
    password: {
      type: String,
      required: [true, 'Password is required'],
      minlength: [6, 'Password must be at least 6 characters'],
      select: false,
    },
    role: {
      type: String,
      enum: {
        values: ALL_ROLES,
        message: 'Invalid role',
      },
      default: 'OWNER',
      uppercase: true,
      trim: true,
    },
    assignedGodown: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Godown',
      default: null,
    },
    isActive: {
      type: Boolean,
      default: true,
    },
    owner: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
  },
  { timestamps: true }
);

userSchema.pre('save', async function hashPassword() {
  if (!this.isModified('password')) return;
  const salt = await bcrypt.genSalt(10);
  this.password = await bcrypt.hash(this.password, salt);
});

userSchema.methods.comparePassword = function comparePassword(candidatePassword) {
  return bcrypt.compare(candidatePassword, this.password);
};

userSchema.methods.toSafeJSON = function toSafeJSON(extra = {}) {
  const godownPopulated =
    this.assignedGodown && typeof this.assignedGodown === 'object' && this.assignedGodown.name;
  return {
    id: this._id.toString(),
    name: this.name,
    businessName: extra.businessName ?? this.businessName ?? '',
    mobile: this.mobile || '',
    email: this.email,
    role: this.role,
    isActive: this.isActive,
    owner: this.owner ? this.owner.toString() : null,
    assignedGodown: godownPopulated
      ? { id: this.assignedGodown._id.toString(), name: this.assignedGodown.name }
      : this.assignedGodown
        ? this.assignedGodown.toString()
        : null,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

const User = mongoose.model('User', userSchema);
User.ALL_ROLES = ALL_ROLES;
User.STAFF_ROLES = STAFF_ROLES;

module.exports = User;
