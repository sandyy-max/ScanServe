const Hotel = require('../models/Hotel');
const jwt = require('jsonwebtoken');
const { buildMenuUrl } = require('../utils/menuUrl');

// Generate JWT Token
const generateToken = (hotelId) => {
  return jwt.sign(
    { id: hotelId, type: 'hotel' },
    process.env.JWT_SECRET || 'G8/a6sVfvSK0Sqfu16CDZForMYwoI2GEgrSwkm22Akq5/Jp2WgKvpPw+9tLHJZXMvLnMxAvtpfWVNrNftKQheQ==',
    { expiresIn: '7d' }
  );
};

const hotelPayload = (hotel) => ({
  id: hotel._id,
  restaurantName: hotel.restaurantName,
  contact: hotel.contact,
  panNumber: hotel.panNumber,
  isVerified: hotel.isVerified,
  menuSlug: hotel.menuSlug,
  menuUrl: buildMenuUrl(hotel),
  wifiNetworkName: hotel.wifiNetworkName || null,
  wifiPassword: hotel.wifiPassword || null
});

// Register Hotel
exports.register = async (req, res) => {
  try {
    const { restaurantName, contact, password, confirmPassword, panNumber, privacyPolicyAccepted } = req.body;
    const normalizedRestaurantName = restaurantName ? restaurantName.trim() : '';

    // Validate required fields
    if (!normalizedRestaurantName || !contact || !password || !confirmPassword || !panNumber) {
      return res.status(400).json({ 
        success: false,
        message: "Restaurant name, contact, password, confirm password, and PAN number are required" 
      });
    }

    // Validate password match
    if (password !== confirmPassword) {
      return res.status(400).json({ 
        success: false,
        message: "Passwords do not match" 
      });
    }

    // Validate privacy policy acceptance
    if (!privacyPolicyAccepted) {
      return res.status(400).json({ 
        success: false,
        message: "You must agree to the privacy policy" 
      });
    }

    // Check if hotel already exists with same PAN or contact
    const existingHotel = await Hotel.findOne({ 
      $or: [{ contact }, { panNumber: panNumber.toUpperCase() }] 
    });
    
    if (existingHotel) {
      if (existingHotel.contact === contact) {
        return res.status(400).json({ 
          success: false,
          message: "Contact number already registered" 
        });
      }
      if (existingHotel.panNumber === panNumber.toUpperCase()) {
        return res.status(400).json({ 
          success: false,
          message: "PAN number already registered" 
        });
      }
    }

    // Create new hotel
    const newHotel = new Hotel({
      restaurantName: normalizedRestaurantName,
      contact,
      panNumber: panNumber.toUpperCase(),
      password,
      privacyPolicyAccepted
    });

    await newHotel.save();

    // Generate token
    const token = generateToken(newHotel._id);

    res.status(201).json({
      success: true,
      message: "Restaurant registered successfully",
      token,
      hotel: hotelPayload(newHotel)
    });
  } catch (err) {
    console.error('Restaurant registration error:', err);
    res.status(500).json({ 
      success: false,
      message: "Error registering restaurant", 
      error: err.message 
    });
  }
};

// Login Hotel
exports.login = async (req, res) => {
  try {
    const { contact, password } = req.body;

    // Validate input
    if (!contact || !password) {
      return res.status(400).json({ 
        success: false,
        message: "Contact and password are required" 
      });
    }

    // Find hotel by contact
    const hotel = await Hotel.findOne({ contact });
    if (!hotel) {
      return res.status(400).json({ 
        success: false,
        message: "Invalid contact or password" 
      });
    }

    // Check password
    const isMatch = await hotel.comparePassword(password);
    if (!isMatch) {
      return res.status(400).json({ 
        success: false,
        message: "Invalid contact or password" 
      });
    }

    // Generate token
    const token = generateToken(hotel._id);

    res.json({
      success: true,
      message: "Login successful",
      token,
      hotel: hotelPayload(hotel)
    });
  } catch (err) {
    console.error('Restaurant login error:', err);
    res.status(500).json({ 
      success: false,
      message: "Error logging in", 
      error: err.message 
    });
  }
};

// Get Hotel Profile
exports.getProfile = async (req, res) => {
  try {
    const hotel = await Hotel.findById(req.userId).select('-password');
    
    if (!hotel) {
      return res.status(404).json({ 
        success: false,
        message: "Hotel not found" 
      });
    }

    res.json({
      success: true,
      hotel: {
        ...hotel.toObject(),
        menuUrl: buildMenuUrl(hotel)
      }
    });
  } catch (err) {
    console.error('Get hotel profile error:', err);
    res.status(500).json({ 
      success: false,
      message: "Error fetching profile", 
      error: err.message 
    });
  }
};

// Update Hotel Profile
exports.updateProfile = async (req, res) => {
  try {
    const { restaurantName, contact, panNumber, wifiNetworkName, wifiPassword } = req.body;
    
    const updateData = {};
    if (contact) {
      // Check if contact is already in use by another hotel
      const existingHotel = await Hotel.findOne({ 
        contact, 
        _id: { $ne: req.userId } 
      });
      if (existingHotel) {
        return res.status(400).json({ 
          success: false,
          message: "Contact number already in use" 
        });
      }
      updateData.contact = contact;
    }
    
    if (panNumber) {
      // PAN number should not be changed after registration
      return res.status(400).json({ 
        success: false,
        message: "PAN number cannot be changed" 
      });
    }

    if (restaurantName !== undefined) {
      if (!restaurantName || !restaurantName.trim()) {
        return res.status(400).json({
          success: false,
          message: "Restaurant name cannot be empty"
        });
      }
      updateData.restaurantName = restaurantName.trim();
    }

    if (wifiNetworkName !== undefined) {
      updateData.wifiNetworkName = wifiNetworkName?.trim() || undefined;
    }

    if (wifiPassword !== undefined) {
      updateData.wifiPassword = wifiPassword?.trim() || undefined;
    }

    const updatedHotel = await Hotel.findByIdAndUpdate(
      req.userId,
      updateData,
      { new: true, runValidators: true }
    ).select('-password');

    if (!updatedHotel) {
      return res.status(404).json({ 
        success: false,
        message: "Restaurant not found" 
      });
    }

    res.json({
      success: true,
      message: "Profile updated successfully",
      hotel: {
        ...updatedHotel.toObject(),
        menuUrl: buildMenuUrl(updatedHotel)
      }
    });
  } catch (err) {
    console.error('Update restaurant profile error:', err);
    res.status(500).json({ 
      success: false,
      message: "Error updating profile", 
      error: err.message 
    });
  }
};