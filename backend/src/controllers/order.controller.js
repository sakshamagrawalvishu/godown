const mongoose = require('mongoose');
const Godown = require('../models/Godown');
const InventoryItem = require('../models/InventoryItem');
const Order = require('../models/Order');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');
const { nextCode, adjustStock, escapeRegex, logActivity } = require('../utils/stock');

const VALID_STATUSES = ['pending', 'dispatched', 'in-transit', 'delivered', 'cancelled'];

const listOrders = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const filter = { owner: ownerId };
  if (req.query.status && VALID_STATUSES.includes(String(req.query.status))) {
    filter.status = String(req.query.status);
  }

  const orders = await Order.find(filter)
    .populate('godown', 'name location')
    .populate('createdBy', 'name role')
    .sort({ createdAt: -1 })
    .limit(200);

  return res.status(200).json({ success: true, data: { orders } });
});

const createOrder = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const {
    customer,
    customerPhone,
    deliveryAddress,
    product,
    quantity,
    unit,
    unitPrice,
    godown,
    timeSlot,
  } = req.body || {};

  const qty = Number(quantity);
  if (!customer || !product || !Number.isFinite(qty) || qty <= 0) {
    return res.status(400).json({
      success: false,
      message: 'Customer, product and a positive quantity are required.',
    });
  }

  const cleanProduct = String(product).trim();
  let selectedGodown = null;
  let matchedItem = null;

  if (godown) {
    if (!mongoose.isValidObjectId(godown)) {
      return res.status(400).json({ success: false, message: 'Invalid godown id.' });
    }
    selectedGodown = await Godown.findOne({ _id: godown, owner: ownerId });
    if (!selectedGodown) return res.status(404).json({ success: false, message: 'Godown not found.' });
    matchedItem = await InventoryItem.findOne({
      godown: selectedGodown._id,
      itemName: new RegExp(`^${escapeRegex(cleanProduct)}$`, 'i'),
    });
  } else {
    // Auto-assign the godown with the highest available stock of this product.
    const ownedGodowns = await Godown.find({ owner: ownerId });
    const ownedIds = ownedGodowns.map((g) => g._id);
    const candidates = await InventoryItem.find({
      godown: { $in: ownedIds },
      itemName: new RegExp(`^${escapeRegex(cleanProduct)}$`, 'i'),
      quantity: { $gte: qty },
    })
      .populate('godown', 'name location')
      .sort({ quantity: -1 });

    if (candidates.length === 0) {
      return res.status(400).json({
        success: false,
        message: `No godown has enough stock of "${cleanProduct}" for ${qty} units.`,
      });
    }
    matchedItem = candidates[0];
    selectedGodown = matchedItem.godown;
  }

  const adj = await adjustStock({
    godownId: selectedGodown._id,
    itemName: cleanProduct,
    unit: unit || matchedItem?.unit || 'units',
    delta: -qty,
    userId: req.user.id,
  });
  if (adj.error) {
    return res.status(adj.status || 400).json({ success: false, message: adj.error });
  }

  const price =
    unitPrice !== undefined && Number(unitPrice) >= 0
      ? Number(unitPrice)
      : Number(matchedItem?.unitPrice || 0);
  const cost = Number(matchedItem?.costPrice || 0);
  const code = await nextCode(Order, ownerId, 'ORD');

  const order = await Order.create({
    code,
    owner: ownerId,
    customer: String(customer).trim(),
    customerPhone: customerPhone ? String(customerPhone).trim() : '',
    deliveryAddress: deliveryAddress ? String(deliveryAddress).trim() : '',
    product: adj.item.itemName,
    quantity: qty,
    unit: unit ? String(unit).trim() : adj.item.unit,
    unitPrice: price,
    costPrice: cost,
    totalValue: Number((price * qty).toFixed(2)),
    costValue: Number((cost * qty).toFixed(2)),
    godown: selectedGodown._id,
    status: 'pending',
    timeSlot: timeSlot ? String(timeSlot).trim() : '',
    createdBy: req.user.id,
  });

  await order.populate('godown', 'name location');

  await logActivity({
    ownerId,
    type: 'outward',
    title: `Order ${code} created for ${order.customer}`,
    subtitle: `${qty} ${order.unit} ${order.product} · ${selectedGodown.name}`,
    actorId: req.user.id,
  });

  return res.status(201).json({
    success: true,
    message: `Order ${code} created and stock deducted from ${selectedGodown.name}.`,
    data: { order },
  });
});

const updateOrderStatus = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;
  if (!mongoose.isValidObjectId(req.params.id)) {
    return res.status(400).json({ success: false, message: 'Invalid order id.' });
  }

  const { status, timeSlot } = req.body || {};
  if (status && !VALID_STATUSES.includes(status)) {
    return res.status(400).json({ success: false, message: `Status must be one of: ${VALID_STATUSES.join(', ')}.` });
  }

  const order = await Order.findOne({ _id: req.params.id, owner: ownerId }).populate('godown', 'name location');
  if (!order) return res.status(404).json({ success: false, message: 'Order not found.' });

  const prevStatus = order.status;
  if (timeSlot !== undefined) order.timeSlot = String(timeSlot).trim();

  if (status && status !== prevStatus) {
    if (status === 'cancelled' && prevStatus !== 'cancelled') {
      await adjustStock({
        godownId: order.godown._id,
        itemName: order.product,
        unit: order.unit,
        delta: order.quantity,
        userId: req.user.id,
      });
    } else if (prevStatus === 'cancelled' && status !== 'cancelled') {
      const adj = await adjustStock({
        godownId: order.godown._id,
        itemName: order.product,
        unit: order.unit,
        delta: -order.quantity,
        userId: req.user.id,
      });
      if (adj.error) return res.status(adj.status || 400).json({ success: false, message: adj.error });
    }
    order.status = status;
  }

  await order.save();

  await logActivity({
    ownerId,
    type: 'outward',
    title: `Order ${order.code} → ${order.status}`,
    subtitle: `${order.customer} · ${order.product}`,
    actorId: req.user.id,
  });

  return res.status(200).json({ success: true, message: 'Order status updated.', data: { order } });
});

module.exports = { listOrders, createOrder, updateOrderStatus };
