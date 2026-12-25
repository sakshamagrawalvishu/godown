const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const {
  listPurchases,
  createPurchase,
  approvePurchase,
  rejectPurchase,
} = require('../controllers/purchase.controller');

const router = express.Router();
router.use(authenticate);

router.get('/', authorize(...ROLE_GROUPS.ALL), listPurchases);
router.post('/', authorize(...ROLE_GROUPS.STOCK), createPurchase);
router.put('/:id/approve', authorize(...ROLE_GROUPS.MANAGE), approvePurchase);
router.put('/:id/reject', authorize(...ROLE_GROUPS.MANAGE), rejectPurchase);

module.exports = router;
