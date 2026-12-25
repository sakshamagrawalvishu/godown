const mongoose = require('mongoose');

const inwardEntrySchema = new mongoose.Schema(
  {
    code: { type: String, required: true, trim: true },
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    supplier: { type: String, required: true, trim: true, maxlength: 140 },
    product: { type: String, required: true, trim: true, maxlength: 120 },
    quantity: { type: Number, required: true, min: 0.0001 },
    unit: { type: String, required: true, trim: true, maxlength: 30, default: 'bags' },
    unitCost: { type: Number, default: 0, min: 0 },
    totalValue: { type: Number, default: 0, min: 0 },
    godown: { type: mongoose.Schema.Types.ObjectId, ref: 'Godown', required: true },
    vehicle: { type: String, trim: true, default: '' },
    invoiceRef: { type: String, trim: true, default: '' },
    status: { type: String, enum: ['received', 'pending'], default: 'received' },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

inwardEntrySchema.index({ owner: 1, createdAt: -1 });

module.exports = mongoose.model('InwardEntry', inwardEntrySchema);
