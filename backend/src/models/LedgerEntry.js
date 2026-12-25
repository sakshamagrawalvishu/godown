const mongoose = require('mongoose');

const ledgerEntrySchema = new mongoose.Schema(
  {
    owner: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    type: {
      type: String,
      enum: ['receivable', 'payable', 'expense', 'cash', 'bank'],
      required: true,
    },
    partyName: { type: String, required: true, trim: true, maxlength: 140 },
    amount: { type: Number, required: true, min: 0 },
    paidAmount: { type: Number, default: 0, min: 0 },
    dueDate: { type: Date, default: null },
    notes: { type: String, trim: true, default: '' },
    status: { type: String, enum: ['pending', 'overdue', 'paid'], default: 'pending' },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

ledgerEntrySchema.index({ owner: 1, type: 1, createdAt: -1 });

module.exports = mongoose.model('LedgerEntry', ledgerEntrySchema);
