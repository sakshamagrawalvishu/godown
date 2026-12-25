const express = require('express');
const { authenticate, authorize, ROLE_GROUPS } = require('../middleware/auth');
const {
  listAccounts,
  createEntry,
  updateEntry,
  deleteEntry,
} = require('../controllers/account.controller');

const router = express.Router();
router.use(authenticate, authorize(...ROLE_GROUPS.MANAGE));

router.get('/', listAccounts);
router.post('/', createEntry);
router.put('/:id', updateEntry);
router.delete('/:id', deleteEntry);

module.exports = router;
