const mongoose = require('mongoose');
const Godown = require('../models/Godown');
const Transfer = require('../models/Transfer');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { nextCode, adjustStock, logActivity } = require('../utils/stock');

const listTransfers = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const transfers = await Transfer.find({ owner: ownerId })
    .populate('fromGodown', 'name location')
    .populate('toGodown', 'name location')
    .populate('createdBy', 'name role')
    .sort({ createdAt: -1 })
    .limit(200);

  return res.status(200).json({ success: true, data: { transfers } });
});

const createTransfer = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { fromGodown, toGodown, product, quantity, unit, driver, vehicle } = req.body || {};
  const qty = Number(quantity);

  if (!fromGodown || !toGodown || !product || !Number.isFinite(qty) || qty <= 0) {
    return res.status(400).json({
      success: false,
      message: 'Source godown, destination godown, product and positive quantity are required.',
    });
  }
  if (String(fromGodown) === String(toGodown)) {
    return res.status(400).json({ success: false, message: 'Source and destination godowns must be different.' });
  }
  if (!mongoose.isValidObjectId(fromGodown) || !mongoose.isValidObjectId(toGodown)) {
    return res.status(400).json({ success: false, message: 'Invalid godown id.' });
  }

  const [src, dst] = await Promise.all([
    Godown.findOne({ _id: fromGodown, owner: ownerId }),
    Godown.findOne({ _id: toGodown, owner: ownerId }),
  ]);
  if (!src || !dst) return res.status(404).json({ success: false, message: 'Godown not found.' });

  const cleanUnit = unit ? String(unit).trim() : 'units';
  const adj = await adjustStock({
    godownId: src._id,
    itemName: String(product).trim(),
    unit: cleanUnit,
    delta: -qty,
    userId: req.user.id,
  });
  if (adj.error) return res.status(adj.status || 400).json({ success: false, message: adj.error });

  const code = await nextCode(Transfer, ownerId, 'TRF');
  const transfer = await Transfer.create({
    code,
    owner: ownerId,
    fromGodown: src._id,
    toGodown: dst._id,
    product: adj.item.itemName,
    quantity: qty,
    unit: cleanUnit || adj.item.unit,
    driver: driver ? String(driver).trim() : '',
    vehicle: vehicle ? String(vehicle).trim() : '',
    status: 'in-transit',
    createdBy: req.user.id,
  });

  await transfer.populate([
    { path: 'fromGodown', select: 'name location' },
    { path: 'toGodown', select: 'name location' },
  ]);

  await logActivity({
    ownerId,
    type: 'transfer',
    title: `Transfer ${code}: ${qty} ${transfer.unit} ${transfer.product}`,
    subtitle: `${src.name} → ${dst.name}${transfer.driver ? ` · Driver: ${transfer.driver}` : ''}`,
    actorId: req.user.id,
  });

  return res.status(201).json({
    success: true,
    message: 'Transfer initiated and stock deducted from source godown.',
    data: { transfer },
  });
});

const receiveTransfer = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid transfer id.' });
  }

  const transfer = await Transfer.findOne({ _id: req.params.id, owner: ownerId })
    .populate('fromGodown', 'name location')
    .populate('toGodown', 'name location');
  if (!transfer) return res.status(404).json({ success: false, message: 'Transfer not found.' });
  if (transfer.status !== 'in-transit') {
    return res.status(400).json({ success: false, message: `Cannot receive a ${transfer.status} transfer.` });
  }

  await adjustStock({
    godownId: transfer.toGodown._id,
    itemName: transfer.product,
    unit: transfer.unit,
    delta: transfer.quantity,
    userId: req.user.id,
  });

  transfer.status = 'received';
  await transfer.save();

  await logActivity({
    ownerId,
    type: 'transfer',
    title: `Transfer ${transfer.code} received at ${transfer.toGodown.name}`,
    subtitle: `${transfer.quantity} ${transfer.unit} ${transfer.product}`,
    actorId: req.user.id,
  });

  return res.status(200).json({
    success: true,
    message: 'Transfer received and added to destination godown.',
    data: { transfer },
  });
});

const cancelTransfer = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid transfer id.' });
  }

  const transfer = await Transfer.findOne({ _id: req.params.id, owner: ownerId })
    .populate('fromGodown', 'name location')
    .populate('toGodown', 'name location');
  if (!transfer) return res.status(404).json({ success: false, message: 'Transfer not found.' });
  if (transfer.status !== 'in-transit') {
    return res.status(400).json({ success: false, message: `Cannot cancel a ${transfer.status} transfer.` });
  }

  await adjustStock({
    godownId: transfer.fromGodown._id,
    itemName: transfer.product,
    unit: transfer.unit,
    delta: transfer.quantity,
    userId: req.user.id,
  });

  transfer.status = 'cancelled';
  await transfer.save();

  await logActivity({
    ownerId,
    type: 'transfer',
    title: `Transfer ${transfer.code} cancelled`,
    subtitle: `Stock restored to ${transfer.fromGodown.name}`,
    actorId: req.user.id,
  });

  return res.status(200).json({
    success: true,
    message: 'Transfer cancelled and stock restored to source godown.',
    data: { transfer },
  });
});

module.exports = { listTransfers, createTransfer, receiveTransfer, cancelTransfer };
