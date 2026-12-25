const mongoose = require('mongoose');

const orderSchema = new mongoose.Schema(
  {
    code: { type: String, required: true, trim: true },
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    customer: { type: String, required: true, trim: true, maxlength: 140 },
    customerPhone: { type: String, trim: true, default: '' },
    deliveryAddress: { type: String, trim: true, default: '' },
    product: { type: String, required: true, trim: true, maxlength: 120 },
    quantity: { type: Number, required: true, min: 0.0001 },
    unit: { type: String, required: true, trim: true, maxlength: 30, default: 'units' },
    unitPrice: { type: Number, default: 0, min: 0 },
    costPrice: { type: Number, default: 0, min: 0 },
    totalValue: { type: Number, default: 0, min: 0 },
    costValue: { type: Number, default: 0, min: 0 },
    godown: { type: mongoose.Schema.Types.ObjectId, ref: 'Godown', required: true },
    status: {
      type: String,
      enum: ['pending', 'dispatched', 'in-transit', 'delivered', 'cancelled'],
      default: 'pending',
    },
    timeSlot: { type: String, trim: true, default: '' },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

orderSchema.index({ owner: 1, createdAt: -1 });

module.exports = mongoose.model('Order', orderSchema);
