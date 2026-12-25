const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const { createStaff, listStaff, updateStaff, deleteStaff } = require('../controllers/user.controller');

const router = express.Router();

router.use(authenticate, authorize(...ROLE_GROUPS.MANAGE));

router.post('/', createStaff);
router.get('/', listStaff);
router.put('/:id', updateStaff);
router.delete('/:id', deleteStaff);

module.exports = router;
