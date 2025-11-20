const Order = require('../models/Order');
const User = require('../models/User');

// Get order history for customer
exports.getOrderHistory = async (req, res) => {
  try {
    // Only customers can access their order history
    if (req.userType !== 'user') {
      return res.status(403).json({
        success: false,
        message: 'Only customers can access order history'
      });
    }

    const orders = await Order.find({ customerId: req.userId })
      .populate('hotelId', 'contact panNumber')
      .sort({ createdAt: -1 });

    res.json({
      success: true,
      orders: orders
    });
  } catch (err) {
    console.error('Get order history error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching order history',
      error: err.message
    });
  }
};

// Get orders for restaurant
exports.getRestaurantOrders = async (req, res) => {
  try {
    // Only restaurants can access their orders
    if (req.userType !== 'hotel') {
      return res.status(403).json({
        success: false,
        message: 'Only restaurants can access their orders'
      });
    }

    const orders = await Order.find({ hotelId: req.userId })
      .populate('customerId', 'name email phoneNumber')
      .sort({ createdAt: -1 });

    res.json({
      success: true,
      orders: orders
    });
  } catch (err) {
    console.error('Get restaurant orders error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching restaurant orders',
      error: err.message
    });
  }
};

// Create new order
exports.createOrder = async (req, res) => {
  try {
    // Only customers can create orders
    if (req.userType !== 'user') {
      return res.status(403).json({
        success: false,
        message: 'Only customers can create orders'
      });
    }

    const { hotelId, items, customerName, customerPhone } = req.body;

    // Validate required fields
    if (!hotelId || !items || !Array.isArray(items) || items.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'Hotel ID and items are required'
      });
    }

    // Calculate total
    const total = items.reduce((sum, item) => {
      return sum + (item.price * item.quantity);
    }, 0);

    // Get customer info
    const customer = await User.findById(req.userId);
    if (!customer) {
      return res.status(404).json({
        success: false,
        message: 'Customer not found'
      });
    }

    // Create order
    const newOrder = new Order({
      customerId: req.userId,
      hotelId: hotelId,
      items: items,
      total: total,
      customerName: customerName || customer.name,
      customerPhone: customerPhone || customer.phoneNumber || '',
      status: 'pending'
    });

    await newOrder.save();

    res.status(201).json({
      success: true,
      message: 'Order created successfully',
      order: newOrder
    });
  } catch (err) {
    console.error('Create order error:', err);
    res.status(500).json({
      success: false,
      message: 'Error creating order',
      error: err.message
    });
  }
};

// Update order status (for restaurant)
exports.updateOrderStatus = async (req, res) => {
  try {
    // Only restaurants can update order status
    if (req.userType !== 'hotel') {
      return res.status(403).json({
        success: false,
        message: 'Only restaurants can update order status'
      });
    }

    const { orderId } = req.params;
    const { status } = req.body;

    if (!status) {
      return res.status(400).json({
        success: false,
        message: 'Status is required'
      });
    }

    const order = await Order.findById(orderId);
    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Order not found'
      });
    }

    // Check if restaurant owns this order
    if (order.hotelId.toString() !== req.userId.toString()) {
      return res.status(403).json({
        success: false,
        message: 'Not authorized to update this order'
      });
    }

    order.status = status;
    await order.save();

    res.json({
      success: true,
      message: 'Order status updated successfully',
      order: order
    });
  } catch (err) {
    console.error('Update order status error:', err);
    res.status(500).json({
      success: false,
      message: 'Error updating order status',
      error: err.message
    });
  }
};

// Cancel order (for customers)
exports.cancelOrder = async (req, res) => {
  try {
    if (req.userType !== 'user') {
      return res.status(403).json({
        success: false,
        message: 'Only customers can cancel orders'
      });
    }

    const { orderId } = req.params;
    if (!orderId) {
      return res.status(400).json({
        success: false,
        message: 'Order ID is required'
      });
    }

    const order = await Order.findOne({ _id: orderId, customerId: req.userId });
    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Order not found'
      });
    }

    if (!['pending', 'confirmed'].includes(order.status)) {
      return res.status(400).json({
        success: false,
        message: 'Only pending or confirmed orders can be cancelled'
      });
    }

    order.status = 'cancelled';
    await order.save();

    res.json({
      success: true,
      message: 'Order cancelled successfully',
      order
    });
  } catch (err) {
    console.error('Cancel order error:', err);
    res.status(500).json({
      success: false,
      message: 'Error cancelling order',
      error: err.message
    });
  }
};

