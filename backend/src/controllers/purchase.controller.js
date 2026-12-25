const mongoose = require('mongoose');
const Godown = require('../models/Godown');
const PurchaseOrder = require('../models/PurchaseOrder');
const InwardEntry = require('../models/InwardEntry');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { nextCode, adjustStock, logActivity } = require('../utils/stock');

const listPurchases = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const orders = await PurchaseOrder.find({ owner: ownerId })
    .populate('godown', 'name location')
    .populate('requestedBy', 'name role')
    .populate('reviewedBy', 'name role')
    .sort({ createdAt: -1 })
    .limit(200);

  return res.status(200).json({ success: true, data: { orders } });
});

const createPurchase = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { supplier, product, quantity, unit, estimatedValue, godown, notes } = req.body || {};
  const qty = Number(quantity);
  if (!supplier || !product || !Number.isFinite(qty) || qty <= 0) {
    return res.status(400).json({
      success: false,
      message: 'Supplier, product and positive quantity are required.',
    });
  }

  let godownId = null;
  if (godown) {
    if (!mongoose.isValidObjectId(godown)) {
      return res.status(400).json({ success: false, message: 'Invalid godown id.' });
    }
    const exists = await Godown.exists({ _id: godown, owner: ownerId });
    if (!exists) return res.status(404).json({ success: false, message: 'Godown not found.' });
    godownId = godown;
  }

  const code = await nextCode(PurchaseOrder, ownerId, 'PO');
  const po = await PurchaseOrder.create({
    code,
    owner: ownerId,
    supplier: String(supplier).trim(),
    product: String(product).trim(),
    quantity: qty,
    unit: unit ? String(unit).trim() : 'bags',
    estimatedValue: Number.isFinite(Number(estimatedValue)) && Number(estimatedValue) >= 0 ? Number(estimatedValue) : 0,
    godown: godownId,
    notes: notes ? String(notes).trim() : '',
    status: 'pending',
    requestedBy: req.user.id,
  });

  await po.populate([
    { path: 'godown', select: 'name location' },
    { path: 'requestedBy', select: 'name role' },
  ]);

  await logActivity({
    ownerId,
    type: 'purchase',
    title: `Purchase request ${code}: ${qty} ${po.unit} ${po.product}`,
    subtitle: `Supplier: ${po.supplier}`,
    actorId: req.user.id,
  });

  return res.status(201).json({ success: true, message: 'Purchase order submitted.', data: { order: po } });
});

const approvePurchase = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid purchase order id.' });
  }

  const po = await PurchaseOrder.findOne({ _id: req.params.id, owner: ownerId }).populate('godown', 'name location');
  if (!po) return res.status(404).json({ success: false, message: 'Purchase order not found.' });
  if (po.status !== 'pending') {
    return res.status(400).json({ success: false, message: `Purchase order is already ${po.status}.` });
  }

  po.status = 'approved';
  po.reviewedBy = req.user.id;
  po.reviewedAt = new Date();
  await po.save();

  // Optional: immediately receive stock into target godown.
  if (req.body && req.body.receiveNow && po.godown) {
    const inwCode = await nextCode(InwardEntry, ownerId, 'INW');
    const unitCost = po.quantity > 0 ? Number((po.estimatedValue / po.quantity).toFixed(2)) : 0;
    await InwardEntry.create({
      code: inwCode,
      owner: ownerId,
      supplier: po.supplier,
      product: po.product,
      quantity: po.quantity,
      unit: po.unit,
      unitCost,
      totalValue: po.estimatedValue,
      godown: po.godown._id,
      invoiceRef: po.code,
      status: 'received',
      createdBy: req.user.id,
    });
    await adjustStock({
      godownId: po.godown._id,
      itemName: po.product,
      unit: po.unit,
      delta: po.quantity,
      userId: req.user.id,
      costPrice: unitCost > 0 ? unitCost : undefined,
    });
  }

  await logActivity({
    ownerId,
    type: 'purchase',
    title: `PO ${po.code} approved`,
    subtitle: `${po.supplier} · ${po.quantity} ${po.unit} ${po.product}`,
    actorId: req.user.id,
  });

  return res.status(200).json({ success: true, message: 'Purchase order approved.', data: { order: po } });
});

const rejectPurchase = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid purchase order id.' });
  }

  const po = await PurchaseOrder.findOne({ _id: req.params.id, owner: ownerId });
  if (!po) return res.status(404).json({ success: false, message: 'Purchase order not found.' });
  if (po.status !== 'pending') {
    return res.status(400).json({ success: false, message: `Purchase order is already ${po.status}.` });
  }

  po.status = 'rejected';
  po.reviewedBy = req.user.id;
  po.reviewedAt = new Date();
  await po.save();

  await logActivity({
    ownerId,
    type: 'purchase',
    title: `PO ${po.code} rejected`,
    subtitle: `${po.supplier} · ${po.product}`,
    actorId: req.user.id,
  });

  return res.status(200).json({ success: true, message: 'Purchase order rejected.', data: { order: po } });
});

module.exports = { listPurchases, createPurchase, approvePurchase, rejectPurchase };
