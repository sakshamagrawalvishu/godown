const mongoose = require('mongoose');
const Godown = require('../models/Godown');
const InwardEntry = require('../models/InwardEntry');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { nextCode, adjustStock, logActivity } = require('../utils/stock');

const listInward = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const entries = await InwardEntry.find({ owner: ownerId })
    .populate('godown', 'name location')
    .populate('createdBy', 'name role')
    .sort({ createdAt: -1 })
    .limit(200);

  return res.status(200).json({ success: true, data: { entries } });
});

const createInward = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { supplier, product, quantity, unit, godown, vehicle, invoiceRef, unitCost, status } = req.body || {};
  const qty = Number(quantity);
  if (!supplier || !product || !godown || !Number.isFinite(qty) || qty <= 0) {
    return res.status(400).json({
      success: false,
      message: 'Supplier, product, godown and a positive quantity are required.',
    });
  }
  if (!mongoose.isValidObjectId(godown)) {
    return res.status(400).json({ success: false, message: 'Invalid godown id.' });
  }
  const godownDoc = await Godown.findOne({ _id: godown, owner: ownerId });
  if (!godownDoc) return res.status(404).json({ success: false, message: 'Godown not found.' });

  const cost = Number.isFinite(Number(unitCost)) && Number(unitCost) >= 0 ? Number(unitCost) : 0;
  const finalStatus = status === 'pending' ? 'pending' : 'received';
  const cleanUnit = unit ? String(unit).trim() : 'bags';
  const code = await nextCode(InwardEntry, ownerId, 'INW');

  const entry = await InwardEntry.create({
    code,
    owner: ownerId,
    supplier: String(supplier).trim(),
    product: String(product).trim(),
    quantity: qty,
    unit: cleanUnit,
    unitCost: cost,
    totalValue: Number((cost * qty).toFixed(2)),
    godown: godownDoc._id,
    vehicle: vehicle ? String(vehicle).trim() : '',
    invoiceRef: invoiceRef ? String(invoiceRef).trim() : '',
    status: finalStatus,
    createdBy: req.user.id,
  });

  if (finalStatus === 'received') {
    await adjustStock({
      godownId: godownDoc._id,
      itemName: entry.product,
      unit: entry.unit,
      delta: qty,
      userId: req.user.id,
      costPrice: cost > 0 ? cost : undefined,
    });
  }

  await entry.populate('godown', 'name location');

  await logActivity({
    ownerId,
    type: 'inward',
    title: `${qty} ${cleanUnit} ${entry.product} ${finalStatus === 'received' ? 'received at' : 'scheduled for'} ${godownDoc.name}`,
    subtitle: `Supplier: ${entry.supplier} · ${code}`,
    actorId: req.user.id,
  });

  return res.status(201).json({
    success: true,
    message: finalStatus === 'received' ? 'Stock inward recorded & stock added.' : 'Inward entry saved as pending.',
    data: { entry },
  });
});

const markReceived = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid inward id.' });
  }

  const entry = await InwardEntry.findOne({ _id: req.params.id, owner: ownerId }).populate('godown', 'name location');
  if (!entry) return res.status(404).json({ success: false, message: 'Inward entry not found.' });
  if (entry.status === 'received') {
    return res.status(400).json({ success: false, message: 'Entry is already marked as received.' });
  }

  entry.status = 'received';
  await entry.save();

  await adjustStock({
    godownId: entry.godown._id,
    itemName: entry.product,
    unit: entry.unit,
    delta: entry.quantity,
    userId: req.user.id,
    costPrice: entry.unitCost > 0 ? entry.unitCost : undefined,
  });

  await logActivity({
    ownerId,
    type: 'inward',
    title: `${entry.quantity} ${entry.unit} ${entry.product} received at ${entry.godown.name}`,
    subtitle: `Supplier: ${entry.supplier} · ${entry.code}`,
    actorId: req.user.id,
  });

  return res.status(200).json({ success: true, message: 'Stock inward marked received.', data: { entry } });
});

module.exports = { listInward, createInward, markReceived };
