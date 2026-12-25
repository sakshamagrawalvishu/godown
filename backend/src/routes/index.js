const express = require('express');
const healthRoutes = require('./health.routes');
const authRoutes = require('./auth.routes');
const godownRoutes = require('./godown.routes');
const inventoryRoutes = require('./inventory.routes');
const userRoutes = require('./user.routes');
const inwardRoutes = require('./inward.routes');
const orderRoutes = require('./order.routes');
const transferRoutes = require('./transfer.routes');
const purchaseRoutes = require('./purchase.routes');
const accountRoutes = require('./account.routes');
const dashboardRoutes = require('./dashboard.routes');

const router = express.Router();

router.use('/health', healthRoutes);
router.use('/api/v1/health', healthRoutes);

router.use('/api/auth', authRoutes);
router.use('/api/users', userRoutes);
router.use('/api/godowns', godownRoutes);
router.use('/api/inventory', inventoryRoutes);
router.use('/api/inward', inwardRoutes);
router.use('/api/orders', orderRoutes);
router.use('/api/transfers', transferRoutes);
router.use('/api/purchases', purchaseRoutes);
router.use('/api/accounts', accountRoutes);
router.use('/api/dashboard', dashboardRoutes);

module.exports = router;
