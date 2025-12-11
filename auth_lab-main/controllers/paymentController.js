const Payment = require('../models/Payment');
const Order = require('../models/Order');

// Get payment history
exports.getPaymentHistory = async (req, res) => {
  try {
    // Only customers can access payment history
    if (req.userType !== 'user') {
      return res.status(403).json({
        success: false,
        message: 'Only customers can access payment history'
      });
    }

    const payments = await Payment.find({ customerId: req.userId })
      .populate('orderId')
      .sort({ createdAt: -1 });

    res.json({
      success: true,
      payments: payments
    });
  } catch (err) {
    console.error('Get payment history error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching payment history',
      error: err.message
    });
  }
};

// Create payment
exports.createPayment = async (req, res) => {
  try {
    // Only customers can create payments
    if (req.userType !== 'user') {
      return res.status(403).json({
        success: false,
        message: 'Only customers can create payments'
      });
    }

    const { orderId, amount, paymentMethod = 'eSewa', transactionId, status = 'pending' } = req.body;

    // Validate required fields
    if (!orderId || !amount) {
      return res.status(400).json({
        success: false,
        message: 'Order ID and amount are required'
      });
    }

    // Check if order exists
    const order = await Order.findById(orderId);
    if (!order) {
      return res.status(404).json({
        success: false,
        message: 'Order not found'
      });
    }

    // Check if order belongs to customer
    if (order.customerId.toString() !== req.userId.toString()) {
      return res.status(403).json({
        success: false,
        message: 'Not authorized to pay for this order'
      });
    }

    // Create payment
    const newPayment = new Payment({
      customerId: req.userId,
      orderId: orderId,
      amount: amount || order.total,
      paymentMethod,
      transactionId: transactionId || null,
      status: status || 'pending'
    });

    await newPayment.save();

    // Update order status when payment is confirmed
    if ((status || '').toLowerCase() === 'completed') {
      order.status = 'completed';
      await order.save();
    }

    res.status(201).json({
      success: true,
      message: 'Payment created successfully',
      payment: newPayment
    });
  } catch (err) {
    console.error('Create payment error:', err);
    res.status(500).json({
      success: false,
      message: 'Error creating payment',
      error: err.message
    });
  }
};

exports.getRestaurantPayments = async (req, res) => {
  try {
    if (req.userType !== 'hotel') {
      return res.status(403).json({
        success: false,
        message: 'Only restaurants can access payment history'
      });
    }

    const orders = await Order.find({ hotelId: req.userId }).select('_id');
    const orderIds = orders.map(order => order._id);

    const payments = await Payment.find({ orderId: { $in: orderIds } })
      .populate('orderId', 'total items customerName customerPhone status')
      .populate('customerId', 'name email phoneNumber')
      .sort({ createdAt: -1 });

    res.json({
      success: true,
      payments: payments
    });
  } catch (err) {
    console.error('Get restaurant payments error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching payments',
      error: err.message
    });
  }
};

// Verify eSewa payment callback
exports.verifyEsewaPayment = async (req, res) => {
  try {
    const { oid, amt, refId, status } = req.query;

    if (!oid || !amt || !refId) {
      return res.status(400).json({
        success: false,
        message: 'Missing payment parameters'
      });
    }

    // Find payment by orderId (oid)
    const payment = await Payment.findOne({ orderId: oid }).populate('orderId');
    
    if (!payment) {
      return res.status(404).json({
        success: false,
        message: 'Payment not found'
      });
    }

    // Verify amount matches
    const expectedAmount = parseFloat(amt);
    if (Math.abs(payment.amount - expectedAmount) > 0.01) {
      return res.status(400).json({
        success: false,
        message: 'Amount mismatch'
      });
    }

    // Update payment status
    const isSuccess = status === 'success' || refId !== '0';
    payment.status = isSuccess ? 'completed' : 'failed';
    payment.transactionId = refId !== '0' ? refId : null;
    await payment.save();

    // Update order status if payment successful
    if (isSuccess && payment.orderId) {
      payment.orderId.status = 'completed';
      await payment.orderId.save();
    }

    res.json({
      success: isSuccess,
      message: isSuccess ? 'Payment verified successfully' : 'Payment verification failed',
      payment: payment
    });
  } catch (err) {
    console.error('Verify eSewa payment error:', err);
    res.status(500).json({
      success: false,
      message: 'Error verifying payment',
      error: err.message
    });
  }
};