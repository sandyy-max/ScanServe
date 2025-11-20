const express = require('express');
const router = express.Router();
const menuController = require('../controllers/menuController');
const authMiddleware = require('../middleware/authMiddleware');

// Restaurant management routes
router.get('/me', authMiddleware.verifyToken, menuController.getMyMenu);
router.post('/', authMiddleware.verifyToken, menuController.createMenuItem);
router.put('/:itemId', authMiddleware.verifyToken, menuController.updateMenuItem);
router.patch('/:itemId/availability', authMiddleware.verifyToken, menuController.toggleMenuAvailability);
router.delete('/:itemId', authMiddleware.verifyToken, menuController.deleteMenuItem);

// Public menu by hotel ID or slug
router.get('/:hotelId/qr', menuController.getMenuQr);
router.get('/:hotelId', menuController.getMenuForHotel);

module.exports = router;

