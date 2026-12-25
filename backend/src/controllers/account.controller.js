const mongoose = require('mongoose');
const LedgerEntry = require('../models/LedgerEntry');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { logActivity } = require('../utils/stock');

const VALID_TYPES = ['receivable', 'payable', 'expense', 'cash', 'bank'];

const listAccounts = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const entries = await LedgerEntry.find({ owner: ownerId }).sort({ createdAt: -1 }).limit(300);

  let totalReceivable = 0;
  let totalPayable = 0;
  let operatingExpenses = 0;
  let cashBalance = 0;
  let bankBalance = 0;

  for (const e of entries) {
    const outstanding = Math.max(0, (e.amount || 0) - (e.paidAmount || 0));
    if (e.type === 'receivable' && e.status !== 'paid') totalReceivable += outstanding;
    if (e.type === 'payable' && e.status !== 'paid') totalPayable += outstanding;
    if (e.type === 'expense') operatingExpenses += e.amount || 0;
    if (e.type === 'cash') cashBalance += e.amount || 0;
    if (e.type === 'bank') bankBalance += e.amount || 0;
  }

  return res.status(200).json({
    success: true,
    data: {
      summary: { totalReceivable, totalPayable, operatingExpenses, cashBalance, bankBalance },
      entries,
    },
  });
});

const createEntry = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { type, partyName, amount, paidAmount, dueDate, notes, status } = req.body || {};
  const numAmount = Number(amount);

  if (!VALID_TYPES.includes(type)) {
    return res.status(400).json({ success: false, message: `Type must be one of: ${VALID_TYPES.join(', ')}.` });
  }
  if (!partyName || !Number.isFinite(numAmount) || numAmount < 0) {
    return res.status(400).json({ success: false, message: 'Party name and a valid amount are required.' });
  }

  const paid = Number.isFinite(Number(paidAmount)) && Number(paidAmount) >= 0 ? Number(paidAmount) : 0;
  const computedStatus = status && ['pending', 'overdue', 'paid'].includes(status)
    ? status
    : paid >= numAmount && numAmount > 0
      ? 'paid'
      : 'pending';

  const entry = await LedgerEntry.create({
    owner: ownerId,
    type,
    partyName: String(partyName).trim(),
    amount: numAmount,
    paidAmount: paid,
    dueDate: dueDate ? new Date(dueDate) : null,
    notes: notes ? String(notes).trim() : '',
    status: computedStatus,
    createdBy: req.user.id,
  });

  await logActivity({
    ownerId,
    type: 'account',
    title: `${type.toUpperCase()}: ${entry.partyName}`,
    subtitle: `₹${entry.amount}`,
    actorId: req.user.id,
  });

  return res.status(201).json({ success: true, message: 'Account entry created.', data: { entry } });
});

const updateEntry = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid entry id.' });
  }

  const entry = await LedgerEntry.findOne({ _id: req.params.id, owner: ownerId });
  if (!entry) return res.status(404).json({ success: false, message: 'Entry not found.' });

  const { partyName, amount, paidAmount, dueDate, notes, status } = req.body || {};
  if (partyName !== undefined && String(partyName).trim()) entry.partyName = String(partyName).trim();
  if (amount !== undefined && Number(amount) >= 0) entry.amount = Number(amount);
  if (paidAmount !== undefined && Number(paidAmount) >= 0) entry.paidAmount = Number(paidAmount);
  if (dueDate !== undefined) entry.dueDate = dueDate ? new Date(dueDate) : null;
  if (notes !== undefined) entry.notes = String(notes).trim();
  if (status && ['pending', 'overdue', 'paid'].includes(status)) {
    entry.status = status;
    if (status === 'paid') entry.paidAmount = entry.amount;
  }

  await entry.save();
  return res.status(200).json({ success: true, message: 'Entry updated.', data: { entry } });
});

const deleteEntry = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid entry id.' });
  }

  const entry = await LedgerEntry.findOneAndDelete({ _id: req.params.id, owner: ownerId });
  if (!entry) return res.status(404).json({ success: false, message: 'Entry not found.' });
  return res.status(200).json({ success: true, message: 'Entry deleted.' });
});

module.exports = { listAccounts, createEntry, updateEntry, deleteEntry };
