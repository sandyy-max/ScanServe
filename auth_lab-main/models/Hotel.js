const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const crypto = require('crypto');

const hotelSchema = new mongoose.Schema({
  restaurantName: {
    type: String,
    required: [true, 'Restaurant name is required'],
    trim: true,
    maxlength: [100, 'Restaurant name must be less than 100 characters']
  },
  contact: {
    type: String,
    required: [true, 'Contact is required'],
    trim: true,
    match: [/^[0-9]{10}$/, 'Please enter a valid 10-digit contact number']
  },
  panNumber: {
    type: String,
    required: [true, 'PAN number is required'],
    unique: true,
    uppercase: true,
    trim: true,
    match: [/^[A-Z]{5}[0-9]{4}[A-Z]{1}$/, 'Please enter a valid PAN number (e.g., ABCDE1234F)']
  },
  password: {
    type: String,
    required: [true, 'Password is required'],
    minlength: 6
  },
  privacyPolicyAccepted: {
    type: Boolean,
    default: false
  },
  isVerified: {
    type: Boolean,
    default: false
  },
  menuSlug: {
    type: String,
    unique: true,
    index: true
  },
  wifiNetworkName: {
    type: String,
    trim: true,
    maxlength: [64, 'Wi-Fi name must be under 64 characters']
  },
  wifiPassword: {
    type: String,
    trim: true,
    maxlength: [64, 'Wi-Fi password must be under 64 characters']
  },
  createdAt: {
    type: Date,
    default: Date.now
  },
  updatedAt: {
    type: Date,
    default: Date.now
  }
});

// Hash password before saving
hotelSchema.pre('save', async function(next) {
  if (!this.isModified('password')) {
    return next();
  }
  
  try {
    const salt = await bcrypt.genSalt(10);
    this.password = await bcrypt.hash(this.password, salt);
    next();
  } catch (error) {
    next(error);
  }
});

// Method to compare password
hotelSchema.methods.comparePassword = async function(candidatePassword) {
  return await bcrypt.compare(candidatePassword, this.password);
};

// Update timestamp on save
hotelSchema.pre('save', function(next) {
  this.updatedAt = Date.now();
  next();
});

const slugifyName = (name = '') => {
  const base = name
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .substring(0, 30) || 'menu';
  const suffix = crypto.randomBytes(3).toString('hex');
  return `${base}-${suffix}`;
};

hotelSchema.pre('save', async function(next) {
  if (this.menuSlug) {
    return next();
  }

  try {
    const HotelModel = mongoose.model('Hotel');
    let uniqueSlugFound = false;
    let slug;

    while (!uniqueSlugFound) {
      slug = slugifyName(this.restaurantName);
      const existingHotel = await HotelModel.exists({ menuSlug: slug });
      if (!existingHotel) {
        uniqueSlugFound = true;
      }
    }

    this.menuSlug = slug;
    next();
  } catch (error) {
    next(error);
  }
});

module.exports = mongoose.model('Hotel', hotelSchema);