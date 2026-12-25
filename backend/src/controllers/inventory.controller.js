const mongoose = require('mongoose');
const Godown = require('../models/Godown');
const InventoryItem = require('../models/InventoryItem');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { logActivity } = require('../utils/stock');

function badId(res, id, label) {
  if (!mongoose.isValidObjectId(id)) {
    res.status(400).json({ success: false, message: `Invalid ${label || 'id'}.` });
    return true;
  }
  return false;
}

function validateNonNeg(val) {
  return typeof val === 'number' && Number.isFinite(val) && val >= 0;
}

async function ownedGodownExists(godownId, ownerId) {
  return Godown.exists({ _id: godownId, owner: ownerId });
}

async function ownedGodownIds(ownerId) {
  const godowns = await Godown.find({ owner: ownerId }).select('_id');
  return godowns.map((g) => g._id);
}

async function itemBelongsToOwner(item, ownerId) {
  if (!item || !item.godown) return false;
  const godownId = item.godown._id ? item.godown._id : item.godown;
  return !!(await ownedGodownExists(godownId, ownerId));
}

const createItem = asyncHandler(async (req, res) => {
  const { itemName, quantity, unit, godown, minStock, unitPrice, costPrice } = req.body || {};

  if (!itemName || quantity === undefined || quantity === null || !unit || !godown) {
    return res.status(400).json({
      success: false,
      message: 'itemName, quantity, unit and godown are required.',
    });
  }
  if (!validateNonNeg(quantity)) {
    return res.status(400).json({ success: false, message: 'Quantity must be a non-negative number.' });
  }
  if (minStock !== undefined && !validateNonNeg(minStock)) {
    return res.status(400).json({ success: false, message: 'Minimum stock must be a non-negative number.' });
  }
  if (unitPrice !== undefined && !validateNonNeg(unitPrice)) {
    return res.status(400).json({ success: false, message: 'Unit price must be a non-negative number.' });
  }
  if (costPrice !== undefined && !validateNonNeg(costPrice)) {
    return res.status(400).json({ success: false, message: 'Cost price must be a non-negative number.' });
  }
  if (badId(res, godown, 'godown id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!(await ownedGodownExists(godown, ownerId))) {
    return res.status(404).json({ success: false, message: 'Godown not found.' });
  }

  const item = await InventoryItem.create({
    itemName: String(itemName).trim(),
    quantity,
    unit: String(unit).trim(),
    minStock: minStock ?? 0,
    unitPrice: unitPrice ?? 0,
    costPrice: costPrice ?? 0,
    lastMovedAt: new Date(),
    godown,
    createdBy: req.user.id,
  });
  await item.populate('godown', 'name location');

  await logActivity({
    ownerId,
    type: 'adjust',
    title: `Stock item added: ${item.itemName} (${item.quantity} ${item.unit})`,
    subtitle: `${item.godown?.name || ''}`,
    actorId: req.user.id,
  });

  return res.status(201).json({ success: true, message: 'Inventory item created.', data: { item } });
});

const listItems = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  const ids = await ownedGodownIds(ownerId);
  const filter = { godown: { $in: ids } };
  if (req.query.godown) {
    if (badId(res, req.query.godown, 'godown filter id')) return undefined;
    if (!(await ownedGodownExists(req.query.godown, ownerId))) {
      return res.status(404).json({ success: false, message: 'Godown not found.' });
    }
    filter.godown = req.query.godown;
  }
  const items = await InventoryItem.find(filter)
    .populate('godown', 'name location')
    .populate('createdBy', 'name email')
    .sort({ createdAt: -1 });
  return res.status(200).json({ success: true, data: { items } });
});

const getItem = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'item id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  const raw = await InventoryItem.findById(req.params.id);
  if (!raw) return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  if (!(await itemBelongsToOwner(raw, ownerId))) {
    return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  }
  const item = await InventoryItem.findById(req.params.id)
    .populate('godown', 'name location')
    .populate('createdBy', 'name email');
  if (!item) return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  return res.status(200).json({ success: true, data: { item } });
});

const updateItem = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'item id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  const existing = await InventoryItem.findById(req.params.id);
  if (!existing) return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  if (!(await itemBelongsToOwner(existing, ownerId))) {
    return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  }
  const { itemName, quantity, unit, godown, minStock, unitPrice, costPrice } = req.body || {};
  const updates = {};

  if (itemName !== undefined) {
    if (!String(itemName).trim()) {
      return res.status(400).json({ success: false, message: 'Item name cannot be empty.' });
    }
    updates.itemName = String(itemName).trim();
  }
  if (quantity !== undefined) {
    if (!validateNonNeg(quantity)) {
      return res.status(400).json({ success: false, message: 'Quantity must be a non-negative number.' });
    }
    updates.quantity = quantity;
    updates.lastMovedAt = new Date();
  }
  if (unit !== undefined) {
    if (!String(unit).trim()) return res.status(400).json({ success: false, message: 'Unit cannot be empty.' });
    updates.unit = String(unit).trim();
  }
  if (minStock !== undefined) {
    if (!validateNonNeg(minStock)) {
      return res.status(400).json({ success: false, message: 'Minimum stock must be a non-negative number.' });
    }
    updates.minStock = minStock;
  }
  if (unitPrice !== undefined) {
    if (!validateNonNeg(unitPrice)) {
      return res.status(400).json({ success: false, message: 'Unit price must be a non-negative number.' });
    }
    updates.unitPrice = unitPrice;
  }
  if (costPrice !== undefined) {
    if (!validateNonNeg(costPrice)) {
      return res.status(400).json({ success: false, message: 'Cost price must be a non-negative number.' });
    }
    updates.costPrice = costPrice;
  }
  if (godown !== undefined) {
    if (badId(res, godown, 'godown id')) return undefined;
    if (!(await ownedGodownExists(godown, ownerId))) {
      return res.status(404).json({ success: false, message: 'Godown not found.' });
    }
    updates.godown = godown;
  }

  const item = await InventoryItem.findByIdAndUpdate(req.params.id, updates, {
    new: true,
    runValidators: true,
  }).populate('godown', 'name location');
  if (!item) return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  return res.status(200).json({ success: true, message: 'Inventory item updated.', data: { item } });
});

const adjustItem = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'item id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const { delta, reason } = req.body || {};
  const numDelta = Number(delta);
  if (!Number.isFinite(numDelta) || numDelta === 0) {
    return res.status(400).json({ success: false, message: 'Delta must be a non-zero number.' });
  }

  const item = await InventoryItem.findById(req.params.id).populate('godown', 'name location owner');
  if (!item || !item.godown || String(item.godown.owner) !== String(ownerId)) {
    return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  }

  const nextQty = Number((item.quantity + numDelta).toFixed(4));
  if (nextQty < 0) {
    return res.status(400).json({
      success: false,
      message: `Cannot subtract ${Math.abs(numDelta)}. Only ${item.quantity} ${item.unit} available.`,
    });
  }

  item.quantity = nextQty;
  item.lastMovedAt = new Date();
  await item.save();

  const sign = numDelta > 0 ? `+${numDelta}` : `${numDelta}`;
  await logActivity({
    ownerId,
    type: 'adjust',
    title: `${item.itemName}: ${sign} ${item.unit} (${item.godown.name})`,
    subtitle: reason ? String(reason).trim() : `New balance: ${item.quantity} ${item.unit}`,
    actorId: req.user.id,
  });

  return res.status(200).json({
    success: true,
    message: `Stock updated to ${item.quantity} ${item.unit}.`,
    data: { item },
  });
});

const deleteItem = asyncHandler(async (req, res) => {
  if (badId(res, req.params.id, 'item id')) return undefined;
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  const item = await InventoryItem.findById(req.params.id);
  if (!item) return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  if (!(await itemBelongsToOwner(item, ownerId))) {
    return res.status(404).json({ success: false, message: 'Inventory item not found.' });
  }
  await item.deleteOne();
  return res.status(200).json({ success: true, message: 'Inventory item deleted.' });
});

module.exports = { createItem, listItems, getItem, updateItem, adjustItem, deleteItem };
