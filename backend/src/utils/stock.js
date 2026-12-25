/**
 * Shared helpers for sequential document codes, stock adjustment,
 * and workspace activity logging.
 */

const InventoryItem = require('../models/InventoryItem');
const ActivityLog = require('../models/ActivityLog');

function escapeRegex(value) {
  return String(value).replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function nextCode(Model, ownerId, prefix) {
  const count = await Model.countDocuments({ owner: ownerId });
  return `${prefix}-${String(count + 1).padStart(3, '0')}`;
}

async function logActivity({ ownerId, type, title, subtitle = '', actorId = null }) {
  try {
    await ActivityLog.create({
      owner: ownerId,
      type,
      title,
      subtitle,
      actor: actorId,
    });
  } catch (_) {
    // Activity logs must never break primary transactions.
  }
}

/**
 * Adds (delta > 0) or subtracts (delta < 0) stock for an item inside a godown.
 * Matches itemName case-insensitively inside godownId.
 * Returns { item, error? }.
 */
async function adjustStock({
  godownId,
  itemName,
  unit = 'units',
  delta,
  userId,
  unitPrice,
  costPrice,
}) {
  const cleanName = String(itemName || '').trim();
  const cleanUnit = String(unit || 'units').trim();
  const numDelta = Number(delta);

  if (!cleanName || !Number.isFinite(numDelta) || numDelta === 0) {
    return { error: 'Valid item name and non-zero quantity delta are required.', status: 400 };
  }

  let item = await InventoryItem.findOne({
    godown: godownId,
    itemName: new RegExp(`^${escapeRegex(cleanName)}$`, 'i'),
  });

  if (!item) {
    if (numDelta < 0) {
      return {
        error: `Insufficient stock: "${cleanName}" is not available in the selected godown.`,
        status: 400,
      };
    }
    item = await InventoryItem.create({
      itemName: cleanName,
      quantity: numDelta,
      unit: cleanUnit,
      unitPrice: Number.isFinite(Number(unitPrice)) && Number(unitPrice) >= 0 ? Number(unitPrice) : 0,
      costPrice: Number.isFinite(Number(costPrice)) && Number(costPrice) >= 0 ? Number(costPrice) : 0,
      lastMovedAt: new Date(),
      godown: godownId,
      createdBy: userId,
    });
    return { item };
  }

  const nextQty = item.quantity + numDelta;
  if (nextQty < 0) {
    return {
      error: `Insufficient stock for "${item.itemName}". Available: ${item.quantity} ${item.unit}, required: ${Math.abs(numDelta)}.`,
      status: 400,
    };
  }

  item.quantity = Number(nextQty.toFixed(4));
  item.lastMovedAt = new Date();
  if (unitPrice !== undefined && Number(unitPrice) > 0) item.unitPrice = Number(unitPrice);
  if (costPrice !== undefined && Number(costPrice) > 0) item.costPrice = Number(costPrice);
  await item.save();

  return { item };
}

module.exports = { escapeRegex, nextCode, logActivity, adjustStock };
