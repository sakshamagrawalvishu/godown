const mongoose = require('mongoose');

const transferSchema = new mongoose.Schema(
  {
    code: { type: String, required: true, trim: true },
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    fromGodown: { type: mongoose.Schema.Types.ObjectId, ref: 'Godown', required: true },
    toGodown: { type: mongoose.Schema.Types.ObjectId, ref: 'Godown', required: true },
    product: { type: String, required: true, trim: true, maxlength: 120 },
    quantity: { type: Number, required: true, min: 0.0001 },
    unit: { type: String, required: true, trim: true, maxlength: 30, default: 'units' },
    driver: { type: String, trim: true, default: '' },
    vehicle: { type: String, trim: true, default: '' },
    status: { type: String, enum: ['in-transit', 'received', 'cancelled'], default: 'in-transit' },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

transferSchema.index({ owner: 1, createdAt: -1 });

module.exports = mongoose.model('Transfer', transferSchema);
