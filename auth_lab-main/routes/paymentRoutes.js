const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentController');
const authMiddleware = require('../middleware/authMiddleware');

// Protected routes
router.get('/history', authMiddleware.verifyToken, paymentController.getPaymentHistory);

module.exports = router;

