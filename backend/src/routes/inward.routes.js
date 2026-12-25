const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const { listInward, createInward, markReceived } = require('../controllers/inward.controller');

const router = express.Router();
router.use(authenticate);

router.get('/', authorize(...ROLE_GROUPS.ALL), listInward);
router.post('/', authorize(...ROLE_GROUPS.STOCK), createInward);
router.put('/:id/receive', authorize(...ROLE_GROUPS.STOCK), markReceived);

module.exports = router;
