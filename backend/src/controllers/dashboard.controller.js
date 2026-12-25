const Godown = require('../models/Godown');
const InventoryItem = require('../models/InventoryItem');
const Order = require('../models/Order');
const Transfer = require('../models/Transfer');
const PurchaseOrder = require('../models/PurchaseOrder');
const InwardEntry = require('../models/InwardEntry');
const LedgerEntry = require('../models/LedgerEntry');
const ActivityLog = require('../models/ActivityLog');
const User = require('../models/User');
const asyncHandler = require('../utils/asyncHandler');
const { requireOwnerScope } = require('../utils/ownership');

const DEAD_INVENTORY_DAYS = 30;

const getDashboard = asyncHandler(async (req, res) => {
  const ownerId = await requireOwnerScope(req, res);
  if (!ownerId) return undefined;

  const now = new Date();
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1);
  const deadCutoff = new Date(now.getTime() - DEAD_INVENTORY_DAYS * 24 * 60 * 60 * 1000);

  const [godowns, orders, transfers, purchases, inwards, expenses, activities, staffCount] =
    await Promise.all([
      Godown.find({ owner: ownerId }).sort({ createdAt: 1 }),
      Order.find({ owner: ownerId, status: { $ne: 'cancelled' } }).populate('godown', 'name'),
      Transfer.find({ owner: ownerId, status: 'in-transit' }).populate('fromGodown toGodown', 'name'),
      PurchaseOrder.find({ owner: ownerId, status: 'pending' }),
      InwardEntry.find({ owner: ownerId, createdAt: { $gte: startOfMonth } }),
      LedgerEntry.find({ owner: ownerId, type: 'expense', createdAt: { $gte: startOfMonth } }),
      ActivityLog.find({ owner: ownerId }).sort({ createdAt: -1 }).limit(15),
      User.countDocuments({ owner: ownerId, isActive: true }),
    ]);

  const godownIds = godowns.map((g) => g._id);
  const items = await InventoryItem.find({ godown: { $in: godownIds } }).populate('godown', 'name location');

  let totalStockValue = 0;
  const lowStockAlerts = [];
  const deadInventoryAlerts = [];
  const godownStats = new Map();

  for (const g of godowns) {
    godownStats.set(String(g._id), {
      id: String(g._id),
      name: g.name,
      location: g.location,
      capacity: g.capacity,
      totalQuantity: 0,
      stockValue: 0,
      utilizationPercent: 0,
      itemCount: 0,
    });
  }

  for (const item of items) {
    const qty = Number(item.quantity) || 0;
    const val = qty * (Number(item.unitPrice) || 0);
    totalStockValue += val;

    const gId = String(item.godown?._id || item.godown);
    const stat = godownStats.get(gId);
    if (stat) {
      stat.totalQuantity += qty;
      stat.stockValue += val;
      stat.itemCount += 1;
    }

    if (Number(item.minStock) > 0 && qty <= Number(item.minStock)) {
      lowStockAlerts.push({
        itemId: String(item._id),
        itemName: item.itemName,
        godownName: item.godown?.name || '',
        quantity: qty,
        minStock: Number(item.minStock),
        unit: item.unit,
      });
    }

    const lastMoved = item.lastMovedAt || item.updatedAt || item.createdAt;
    if (qty > 0 && lastMoved && new Date(lastMoved) < deadCutoff) {
      const days = Math.floor((now.getTime() - new Date(lastMoved).getTime()) / (24 * 60 * 60 * 1000));
      deadInventoryAlerts.push({
        itemId: String(item._id),
        itemName: item.itemName,
        godownName: item.godown?.name || '',
        quantity: qty,
        unit: item.unit,
        daysIdle: days,
      });
    }
  }

  const godownSummary = Array.from(godownStats.values()).map((s) => ({
    ...s,
    utilizationPercent: s.capacity > 0 ? Math.min(100, Math.round((s.totalQuantity / s.capacity) * 100)) : 0,
  }));

  // Sales & profit aggregates
  let todaySales = 0;
  let todayOrderCount = 0;
  let monthSales = 0;
  let monthCost = 0;
  const productProfitMap = new Map();
  const godownProfitMap = new Map();

  for (const ord of orders) {
    const rev = Number(ord.totalValue) || 0;
    const cost = Number(ord.costValue) || 0;
    const created = new Date(ord.createdAt);

    if (created >= startOfToday) {
      todaySales += rev;
      todayOrderCount += 1;
    }
    if (created >= startOfMonth) {
      monthSales += rev;
      monthCost += cost;

      const pKey = ord.product;
      const pCur = productProfitMap.get(pKey) || { product: pKey, revenue: 0, cost: 0, profit: 0 };
      pCur.revenue += rev;
      pCur.cost += cost;
      pCur.profit += rev - cost;
      productProfitMap.set(pKey, pCur);

      const gName = ord.godown?.name || 'Unknown';
      const gCur = godownProfitMap.get(gName) || { godown: gName, profit: 0, revenue: 0 };
      gCur.revenue += rev;
      gCur.profit += rev - cost;
      godownProfitMap.set(gName, gCur);
    }
  }

  const operatingExpenses = expenses.reduce((sum, e) => sum + (Number(e.amount) || 0), 0);
  const purchaseCost = inwards.reduce((sum, i) => sum + (Number(i.totalValue) || 0), 0);
  const grossProfit = monthSales - monthCost;
  const marginPercent = monthSales > 0 ? Number(((grossProfit / monthSales) * 100).toFixed(1)) : 0;

  return res.status(200).json({
    success: true,
    data: {
      kpis: {
        totalStockValue: Number(totalStockValue.toFixed(2)),
        totalGodowns: godowns.length,
        totalItems: items.length,
        staffCount,
        todaySales: Number(todaySales.toFixed(2)),
        todayOrderCount,
        monthSales: Number(monthSales.toFixed(2)),
        purchaseCost: Number(purchaseCost.toFixed(2)),
        operatingExpenses: Number(operatingExpenses.toFixed(2)),
        grossProfit: Number(grossProfit.toFixed(2)),
        marginPercent,
        lowStockCount: lowStockAlerts.length,
        deadInventoryCount: deadInventoryAlerts.length,
        pendingTransfers: transfers.length,
        pendingPurchases: purchases.length,
      },
      godownSummary,
      lowStockAlerts,
      deadInventoryAlerts,
      pendingTransfers: transfers,
      productProfits: Array.from(productProfitMap.values()).sort((a, b) => b.profit - a.profit),
      godownProfits: Array.from(godownProfitMap.values()).sort((a, b) => b.profit - a.profit),
      recentActivity: activities,
    },
  });
});

module.exports = { getDashboard };
