const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const {
  listTransfers,
  createTransfer,
  receiveTransfer,
  cancelTransfer,
} = require('../controllers/transfer.controller');

const router = express.Router();
router.use(authenticate);

router.get('/', authorize(...ROLE_GROUPS.ALL), listTransfers);
router.post('/', authorize(...ROLE_GROUPS.STOCK), createTransfer);
router.put('/:id/receive', authorize(...ROLE_GROUPS.STOCK), receiveTransfer);
router.put('/:id/cancel', authorize(...ROLE_GROUPS.STOCK), cancelTransfer);

module.exports = router;
