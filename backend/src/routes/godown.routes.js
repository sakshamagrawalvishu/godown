const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const { createGodown, listGodowns, getGodown, updateGodown, deleteGodown } = require('../controllers/godown.controller');

const router = express.Router();

router.use(authenticate);

router.post('/', authorize(...ROLE_GROUPS.MANAGE), createGodown);
router.get('/', authorize(...ROLE_GROUPS.ALL), listGodowns);
router.get('/:id', authorize(...ROLE_GROUPS.ALL), getGodown);
router.put('/:id', authorize(...ROLE_GROUPS.MANAGE), updateGodown);
router.delete('/:id', authorize(...ROLE_GROUPS.MANAGE), deleteGodown);

module.exports = router;
