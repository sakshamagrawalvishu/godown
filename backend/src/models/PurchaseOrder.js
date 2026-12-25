const mongoose = require('mongoose');

const purchaseOrderSchema = new mongoose.Schema(
  {
    code: { type: String, required: true, trim: true },
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    supplier: { type: String, required: true, trim: true, maxlength: 140 },
    product: { type: String, required: true, trim: true, maxlength: 120 },
    quantity: { type: Number, required: true, min: 0.0001 },
    unit: { type: String, required: true, trim: true, maxlength: 30, default: 'bags' },
    estimatedValue: { type: Number, default: 0, min: 0 },
    godown: { type: mongoose.Schema.Types.ObjectId, ref: 'Godown', default: null },
    notes: { type: String, trim: true, default: '' },
    status: { type: String, enum: ['pending', 'approved', 'rejected'], default: 'pending' },
    requestedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
    reviewedBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
    reviewedAt: { type: Date, default: null },
  },
  { timestamps: true }
);

purchaseOrderSchema.index({ owner: 1, createdAt: -1 });

module.exports = mongoose.model('PurchaseOrder', purchaseOrderSchema);
