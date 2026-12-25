const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const { getDashboard } = require('../controllers/dashboard.controller');

const router = express.Router();
router.use(authenticate, authorize(...ROLE_GROUPS.ALL));

router.get('/', getDashboard);

module.exports = router;
