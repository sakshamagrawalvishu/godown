/**
 * Inventory item model.
 *
 * - godown references an existing Godown.
 * - quantity must be a non-negative number.
 * - minStock triggers low-stock alerts when minStock > 0 and quantity <= minStock.
 * - unitPrice / costPrice power stock value & profit tracking.
 * - lastMovedAt tracks dead inventory (>30 days without stock movement).
 */

const mongoose = require('mongoose');

const inventoryItemSchema = new mongoose.Schema(
  {
    itemName: {
      type: String,
      required: [true, 'Item name is required'],
      trim: true,
      maxlength: [120, 'Item name must be at most 120 characters'],
    },
    quantity: {
      type: Number,
      required: [true, 'Quantity is required'],
      min: [0, 'Quantity cannot be negative'],
    },
    unit: {
      type: String,
      required: [true, 'Unit is required (e.g. bags, tons, pieces, kg)'],
      trim: true,
      maxlength: [30, 'Unit must be at most 30 characters'],
    },
    minStock: {
      type: Number,
      default: 0,
      min: [0, 'Minimum stock cannot be negative'],
    },
    unitPrice: {
      type: Number,
      default: 0,
      min: [0, 'Unit price cannot be negative'],
    },
    costPrice: {
      type: Number,
      default: 0,
      min: [0, 'Cost price cannot be negative'],
    },
    lastMovedAt: {
      type: Date,
      default: Date.now,
    },
    godown: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Godown',
      required: [true, 'Godown reference is required'],
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: [true, 'CreatedBy user reference is required'],
    },
  },
  { timestamps: true }
);

inventoryItemSchema.index({ godown: 1, itemName: 1 });

module.exports = mongoose.model('InventoryItem', inventoryItemSchema);
