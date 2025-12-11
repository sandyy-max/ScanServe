const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');
require('dotenv').config();
const Hotel = require('./models/Hotel');
const MenuItem = require('./models/MenuItem');

const app = express();

// Middleware
app.use(express.json());

// Ngrok warning page bypass (for free tier)
app.use((req, res, next) => {
  // Bypass ngrok warning page by setting ngrok-skip-browser-warning header
  if (req.headers['ngrok-skip-browser-warning']) {
    // Already set, continue
  }
  next();
});

// CORS configuration for mobile access
app.use(cors({
  origin: '*', // Allow all origins for mobile development
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH'],
  allowedHeaders: ['Content-Type', 'Authorization', 'ngrok-skip-browser-warning'],
  credentials: false
}));

// MongoDB Atlas Connection
mongoose.connect(process.env.MONGODB_URI || "mongodb://localhost:27017/auth_lab", {
  useNewUrlParser: true,
  useUnifiedTopology: true
})
.then(() => {
  console.log("✅ Connected to MongoDB Atlas");
})
.catch((err) => {
  console.error("❌ Error connecting to MongoDB", err);
});

// Import Routes
const userRoutes = require('./routes/userRoutes');
const hotelRoutes = require('./routes/hotelRoutes');
const orderRoutes = require('./routes/orderRoutes');
const paymentRoutes = require('./routes/paymentRoutes');
const menuRoutes = require('./routes/menuRoutes');
const analyticsRoutes = require('./routes/analyticsRoutes');

// Use Routes
app.use('/api/users', userRoutes);
app.use('/api/hotels', hotelRoutes);
app.use('/api/orders', orderRoutes);
app.use('/api/payments', paymentRoutes);
app.use('/api/menu', menuRoutes);
app.use('/api/analytics', analyticsRoutes);

const escapeHtml = (value = '') => value
  .toString()
  .replace(/&/g, '&amp;')
  .replace(/</g, '&lt;')
  .replace(/>/g, '&gt;')
  .replace(/"/g, '&quot;')
  .replace(/'/g, '&#39;');

const renderMenuPage = (hotel, menuItems) => {
  const itemsHtml = menuItems.length
    ? menuItems.map(item => `
        <div class="menu-card">
          <div class="menu-card__header">
            <div>
              <h3>${escapeHtml(item.name)}</h3>
              ${item.description ? `<p>${escapeHtml(item.description)}</p>` : ''}
            </div>
            <span class="menu-card__price">₹${item.price.toFixed(2)}</span>
          </div>
          ${item.imageUrl ? `<img src="${escapeHtml(item.imageUrl)}" alt="${escapeHtml(item.name)}"/>` : ''}
        </div>
      `).join('')
    : '<p class="empty-state">Menu coming soon. Please check back later.</p>';

  const wifiHtml = hotel.wifiNetworkName ? `
    <section class="wifi">
      <h2>Free Wi-Fi</h2>
      <p><strong>Network:</strong> ${escapeHtml(hotel.wifiNetworkName)}</p>
      ${hotel.wifiPassword ? `<p><strong>Password:</strong> ${escapeHtml(hotel.wifiPassword)}</p>` : ''}
    </section>
  ` : '';

  return `
  <!DOCTYPE html>
  <html lang="en">
    <head>
      <meta charset="UTF-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1" />
      <title>${escapeHtml(hotel.restaurantName)} • Menu</title>
      <style>
        :root {
          font-family: 'Inter', system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif;
          color: #1f2933;
          background-color: #f7f9fc;
        }
        body {
          margin: 0;
          padding: 0;
          background: #f7f9fc;
        }
        .page {
          max-width: 960px;
          margin: 0 auto;
          padding: 32px 16px 64px;
        }
        header {
          text-align: center;
          margin-bottom: 32px;
        }
        header h1 {
          margin: 0 0 12px;
          font-size: 2.5rem;
        }
        header p {
          margin: 4px 0;
          color: #4b5563;
        }
        .menu-grid {
          display: grid;
          grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
          gap: 16px;
        }
        .menu-card {
          background: #fff;
          border-radius: 16px;
          padding: 20px;
          box-shadow: 0 10px 25px rgba(15, 23, 42, 0.08);
        }
        .menu-card__header {
          display: flex;
          justify-content: space-between;
          gap: 16px;
          align-items: flex-start;
        }
        .menu-card h3 {
          margin: 0;
          font-size: 1.2rem;
        }
        .menu-card p {
          margin: 6px 0 0;
          color: #6b7280;
          font-size: 0.95rem;
        }
        .menu-card__price {
          font-weight: 600;
          color: #111827;
          font-size: 1.1rem;
        }
        .menu-card img {
          width: 100%;
          height: 180px;
          object-fit: cover;
          margin-top: 16px;
          border-radius: 12px;
        }
        .wifi, .empty-state {
          background: #fff;
          border-radius: 16px;
          padding: 20px;
          margin-bottom: 24px;
          box-shadow: 0 10px 25px rgba(15, 23, 42, 0.08);
        }
        .wifi h2 {
          margin-top: 0;
        }
        footer {
          text-align: center;
          margin-top: 48px;
          color: #94a3b8;
          font-size: 0.85rem;
        }
      </style>
    </head>
    <body>
      <main class="page">
        <header>
          <h1>${escapeHtml(hotel.restaurantName)}</h1>
          <p>Scan • Browse • Order</p>
          ${hotel.contact ? `<p>Contact: ${escapeHtml(hotel.contact)}</p>` : ''}
        </header>
        ${wifiHtml}
        <section class="menu-grid">
          ${itemsHtml}
        </section>
        <footer>
          Powered by Scan Serve
        </footer>
      </main>
    </body>
  </html>
  `;
};

const renderMenuError = (message) => `
  <!DOCTYPE html>
  <html lang="en">
    <head>
      <meta charset="UTF-8" />
      <meta name="viewport" content="width=device-width, initial-scale=1" />
      <title>Menu not available</title>
      <style>
        body {
          font-family: 'Inter', system-ui, sans-serif;
          background: #f7f9fc;
          min-height: 100vh;
          display: flex;
          align-items: center;
          justify-content: center;
          margin: 0;
        }
        .card {
          background: #fff;
          padding: 32px;
          border-radius: 16px;
          box-shadow: 0 10px 25px rgba(15, 23, 42, 0.08);
          max-width: 420px;
          text-align: center;
        }
        h1 {
          margin-top: 0;
        }
        p {
          color: #6b7280;
        }
      </style>
    </head>
    <body>
      <div class="card">
        <h1>We can't find that menu</h1>
        <p>${escapeHtml(message)}</p>
      </div>
    </body>
  </html>
`;

// Root Route
app.get('/', (req, res) => {
  res.json({ 
    message: 'Welcome to Auth API',
    endpoints: {
      users: {
        register: 'POST /api/users/register',
        login: 'POST /api/users/login',
        profile: 'GET /api/users/profile'
      },
      hotels: {
        register: 'POST /api/hotels/register',
        login: 'POST /api/hotels/login',
        profile: 'GET /api/hotels/profile'
      }
    }
  });
});

app.get('/menu/:slug', async (req, res) => {
  res.set('Content-Type', 'text/html; charset=utf-8');
  res.set('Cache-Control', 'public, max-age=60');
  try {
    const hotel = await Hotel.findOne({ menuSlug: req.params.slug }).select('restaurantName contact wifiNetworkName wifiPassword');
    if (!hotel) {
      return res.status(404).send(renderMenuError('This restaurant has not published their menu yet.'));
    }

    const menuItems = await MenuItem.find({ hotelId: hotel._id, available: true }).sort({ createdAt: 1 });
    res.send(renderMenuPage(hotel, menuItems));
  } catch (error) {
    console.error('Public menu render error:', error);
    res.status(500).send(renderMenuError('Something went wrong. Please try again in a moment.'));
  }
});

// eSewa payment callback handler (web redirect page)
app.get('/api/payments/verify-esewa', async (req, res) => {
  const { oid, amt, refId, status } = req.query;
  
  // Verify payment first
  let isSuccess = false;
  try {
    const paymentController = require('./controllers/paymentController');
    const Payment = require('./models/Payment');
    const Order = require('./models/Order');
    
    if (!oid || !amt || !refId) {
      throw new Error('Missing payment parameters');
    }

    // Find payment by orderId (oid)
    const payment = await Payment.findOne({ orderId: oid }).populate('orderId');
    
    if (payment) {
      // Verify amount matches
      const expectedAmount = parseFloat(amt);
      if (Math.abs(payment.amount - expectedAmount) <= 0.01) {
        // Update payment status
        isSuccess = status === 'success' || refId !== '0';
        payment.status = isSuccess ? 'completed' : 'failed';
        payment.transactionId = refId !== '0' ? refId : null;
        await payment.save();

        // Update order status if payment successful
        if (isSuccess && payment.orderId) {
          payment.orderId.status = 'completed';
          await payment.orderId.save();
        }
      }
    }
  } catch (error) {
    console.error('Payment verification error:', error);
  }
  
  // Redirect to app with deep link
  const redirectUrl = `scanserve://payment/${isSuccess ? 'success' : 'failure'}?oid=${oid || ''}&amt=${amt || ''}&refId=${refId || ''}`;
  
  res.set('Content-Type', 'text/html; charset=utf-8');
  res.send(`
    <!DOCTYPE html>
    <html>
      <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Payment ${isSuccess ? 'Success' : 'Failed'}</title>
        <style>
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            display: flex;
            justify-content: center;
            align-items: center;
            min-height: 100vh;
            margin: 0;
            background: linear-gradient(135deg, ${isSuccess ? '#4CAF50' : '#F44336'} 0%, ${isSuccess ? '#66BB6A' : '#E57373'} 100%);
          }
          .container {
            text-align: center;
            color: white;
            padding: 2rem;
          }
          h1 { margin: 0 0 1rem; font-size: 2rem; }
          p { margin: 0.5rem 0; opacity: 0.9; }
          .spinner {
            border: 3px solid rgba(255,255,255,0.3);
            border-top: 3px solid white;
            border-radius: 50%;
            width: 40px;
            height: 40px;
            animation: spin 1s linear infinite;
            margin: 2rem auto;
          }
          @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
          }
        </style>
      </head>
      <body>
        <div class="container">
          <h1>Payment ${isSuccess ? 'Successful!' : 'Failed'}</h1>
          <p>Redirecting to app...</p>
          <div class="spinner"></div>
          <script>
            setTimeout(() => {
              window.location.href = '${redirectUrl}';
            }, 1500);
          </script>
        </div>
      </body>
    </html>
  `);
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ 
    message: 'Something went wrong!', 
    error: process.env.NODE_ENV === 'development' ? err.message : undefined 
  });
});

// Start Server
const PORT = process.env.PORT || 3000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 Server is running on port ${PORT}`);
});

module.exports = app;