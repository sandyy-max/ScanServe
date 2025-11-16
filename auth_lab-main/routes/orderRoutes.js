const express = require('express');
const router = express.Router();
const orderController = require('../controllers/orderController');
const authMiddleware = require('../middleware/authMiddleware');

// Protected routes
// Get order history for customers
router.get('/history', authMiddleware.verifyToken, orderController.getOrderHistory);

// Get orders for restaurants (when userType is 'hotel')
router.get('/', authMiddleware.verifyToken, orderController.getRestaurantOrders);

// Create new order (for customers)
router.post('/', authMiddleware.verifyToken, orderController.createOrder);

// Update order status (for restaurants)
router.put('/:orderId/status', authMiddleware.verifyToken, orderController.updateOrderStatus);

module.exports = router;

