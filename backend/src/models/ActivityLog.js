const mongoose = require('mongoose');

const activityLogSchema = new mongoose.Schema(
  {
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    type: {
      type: String,
      enum: ['inward', 'outward', 'transfer', 'adjust', 'purchase', 'staff', 'godown', 'account', 'alert'],
      default: 'adjust',
    },
    title: { type: String, required: true, trim: true },
    subtitle: { type: String, trim: true, default: '' },
    actor: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true }
);

activityLogSchema.index({ owner: 1, createdAt: -1 });

module.exports = mongoose.model('ActivityLog', activityLogSchema);
