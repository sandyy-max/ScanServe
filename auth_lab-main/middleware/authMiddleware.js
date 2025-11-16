const jwt = require('jsonwebtoken');

exports.verifyToken = (req, res, next) => {
  try {
    // Get token from header
    const token = req.headers.authorization?.split(' ')[1]; // Bearer TOKEN

    if (!token) {
      return res.status(401).json({ 
        success: false,
        message: "No token provided, authorization denied" 
      });
    }

    // Verify token
    const decoded = jwt.verify(token, process.env.JWT_SECRET || '0d955298e62515144bda875d28cd51b4844ec317b875ac418be6b5f3322880fe');
    
    // Add user/hotel ID to request
    req.userId = decoded.id;
    req.userType = decoded.type;
    
    next();
  } catch (err) {
    console.error('Token verification error:', err);
    
    if (err.name === 'TokenExpiredError') {
      return res.status(401).json({ 
        success: false,
        message: "Token has expired" 
      });
    }
    
    return res.status(401).json({ 
      success: false,
      message: "Token is invalid" 
    });
  }
};