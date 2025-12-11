const express = require('express');
const router = express.Router();
const paymentController = require('../controllers/paymentController');
const authMiddleware = require('../middleware/authMiddleware');

// Protected routes
router.get('/history', authMiddleware.verifyToken, paymentController.getPaymentHistory);
router.get('/restaurant', authMiddleware.verifyToken, paymentController.getRestaurantPayments);
router.post('/', authMiddleware.verifyToken, paymentController.createPayment);

// Public route for eSewa callback (no auth required)
router.get('/verify-esewa', paymentController.verifyEsewaPayment);

module.exports = router;