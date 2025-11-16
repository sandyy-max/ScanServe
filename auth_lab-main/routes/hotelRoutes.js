const express = require('express');
const router = express.Router();
const hotelController = require('../controllers/hotelController');
const authMiddleware = require('../middleware/authMiddleware');

// Public routes
router.post('/register', hotelController.register);
router.post('/login', hotelController.login);

// Protected routes
router.get('/profile', authMiddleware.verifyToken, hotelController.getProfile);
router.put('/profile', authMiddleware.verifyToken, hotelController.updateProfile);

module.exports = router;