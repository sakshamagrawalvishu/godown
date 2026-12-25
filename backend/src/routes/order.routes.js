const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const { listOrders, createOrder, updateOrderStatus } = require('../controllers/order.controller');

const router = express.Router();
router.use(authenticate);

router.get('/', authorize(...ROLE_GROUPS.ALL), listOrders);
router.post('/', authorize(...ROLE_GROUPS.SALES), createOrder);
router.put('/:id/status', authorize(...ROLE_GROUPS.DELIVERY), updateOrderStatus);

module.exports = router;
