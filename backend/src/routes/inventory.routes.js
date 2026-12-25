const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const {
  createItem,
  listItems,
  getItem,
  updateItem,
  adjustItem,
  deleteItem,
} = require('../controllers/inventory.controller');

const router = express.Router();

router.use(authenticate);

router.post('/', authorize(...ROLE_GROUPS.STOCK), createItem);
router.get('/', authorize(...ROLE_GROUPS.ALL), listItems);
router.get('/:id', authorize(...ROLE_GROUPS.ALL), getItem);
router.put('/:id', authorize(...ROLE_GROUPS.STOCK), updateItem);
router.post('/:id/adjust', authorize(...ROLE_GROUPS.STOCK), adjustItem);
router.delete('/:id', authorize(...ROLE_GROUPS.MANAGE), deleteItem);

module.exports = router;
