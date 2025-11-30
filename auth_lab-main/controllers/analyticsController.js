const Order = require('../models/Order');
const MenuItem = require('../models/MenuItem');

exports.getRestaurantAnalytics = async (req, res) => {
  try {
    if (req.userType !== 'hotel') {
      return res.status(403).json({
        success: false,
        message: 'Only restaurants can access analytics'
      });
    }

    const restaurantId = req.userId;

    const orders = await Order.find({ hotelId: restaurantId })
      .populate('customerId', 'name email')
      .sort({ createdAt: -1 });

    const totalOrders = orders.length;
    const completedOrders = orders.filter(o => o.status === 'completed').length;
    
    const totalRevenue = orders
      .filter(o => o.status === 'completed')
      .reduce((sum, order) => sum + (order.total || 0), 0);
    
    const avgOrderValue = completedOrders > 0 
      ? totalRevenue / completedOrders 
      : 0;

    const now = new Date();
    const last7Days = Array.from({ length: 7 }, (_, i) => {
      const date = new Date(now);
      date.setDate(date.getDate() - (6 - i));
      date.setHours(0, 0, 0, 0);
      return date;
    });

    const dailyRevenue = last7Days.map(date => {
      const dayEnd = new Date(date);
      dayEnd.setHours(23, 59, 59, 999);
      
      const dayOrders = orders.filter(order => {
        const orderDate = new Date(order.createdAt);
        return orderDate >= date && orderDate <= dayEnd && order.status === 'completed';
      });

      const revenue = dayOrders.reduce((sum, order) => sum + (order.total || 0), 0);
      
      return {
        date: date.toISOString().split('T')[0],
        revenue: revenue
      };
    });

    const dailyOrders = last7Days.map(date => {
      const dayEnd = new Date(date);
      dayEnd.setHours(23, 59, 59, 999);
      
      const dayOrders = orders.filter(order => {
        const orderDate = new Date(order.createdAt);
        return orderDate >= date && orderDate <= dayEnd;
      });

      return {
        date: date.toISOString().split('T')[0],
        count: dayOrders.length
      };
    });

    const statusDistribution = {
      pending: orders.filter(o => o.status === 'pending').length,
      confirmed: orders.filter(o => o.status === 'confirmed').length,
      preparing: orders.filter(o => o.status === 'preparing').length,
      ready: orders.filter(o => o.status === 'ready').length,
      completed: orders.filter(o => o.status === 'completed').length,
      cancelled: orders.filter(o => o.status === 'cancelled').length,
    };

    const itemQuantities = {};
    const itemRevenue = {};

    orders.forEach(order => {
      order.items.forEach(item => {
        const itemName = item.name;
        if (!itemQuantities[itemName]) {
          itemQuantities[itemName] = 0;
          itemRevenue[itemName] = 0;
        }
        itemQuantities[itemName] += item.quantity || 0;
        if (order.status === 'completed') {
          itemRevenue[itemName] += (item.price || 0) * (item.quantity || 0);
        }
      });
    });

    const topItems = Object.keys(itemQuantities)
      .map(itemName => ({
        name: itemName,
        quantity: itemQuantities[itemName],
        revenue: itemRevenue[itemName] || 0
      }))
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 10);

    res.json({
      success: true,
      data: {
        totalRevenue,
        totalOrders,
        avgOrderValue,
        completedOrders,
        dailyRevenue,
        dailyOrders,
        statusDistribution,
        topItems
      }
    });
  } catch (err) {
    console.error('Get analytics error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching analytics',
      error: err.message
    });
  }
};

