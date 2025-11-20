const mongoose = require('mongoose');
const QRCode = require('qrcode');
const PDFDocument = require('pdfkit');
const MenuItem = require('../models/MenuItem');
const Hotel = require('../models/Hotel');
const { buildMenuUrl } = require('../utils/menuUrl');
const findHotel = async (identifier, projection = 'restaurantName contact menuSlug wifiNetworkName wifiPassword') => {
  if (!identifier) return null;
  const query = mongoose.Types.ObjectId.isValid(identifier)
    ? { _id: identifier }
    : { menuSlug: identifier };
  return Hotel.findOne(query).select(projection);
};

// Helpers
const ensureRestaurant = (req, res) => {
  if (req.userType !== 'hotel') {
    res.status(403).json({
      success: false,
      message: 'Only restaurants can perform this action'
    });
    return false;
  }
  return true;
};

exports.getMyMenu = async (req, res) => {
  if (!ensureRestaurant(req, res)) return;
  try {
    const menu = await MenuItem.find({ hotelId: req.userId }).sort({ createdAt: -1 });
    res.json({
      success: true,
      data: menu
    });
  } catch (err) {
    console.error('Get menu error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching menu items',
      error: err.message
    });
  }
};

exports.getMenuForHotel = async (req, res) => {
  try {
    const { hotelId } = req.params;
    if (!hotelId) {
      return res.status(400).json({
        success: false,
        message: 'Hotel ID is required'
      });
    }

    const hotel = await findHotel(hotelId);
    if (!hotel) {
      return res.status(404).json({
        success: false,
        message: 'Restaurant not found'
      });
    }

    const menu = await MenuItem.find({ hotelId: hotel._id }).sort({ createdAt: -1 });
    res.json({
      success: true,
      restaurant: {
        ...hotel.toObject(),
        menuUrl: buildMenuUrl(hotel)
      },
      data: menu
    });
  } catch (err) {
    console.error('Get public menu error:', err);
    res.status(500).json({
      success: false,
      message: 'Error fetching menu',
      error: err.message
    });
  }
};

exports.getMenuQr = async (req, res) => {
  try {
    const { hotelId } = req.params;
    if (!hotelId) {
      return res.status(400).json({
        success: false,
        message: 'Hotel ID is required'
      });
    }

    const hotel = await findHotel(hotelId);
    if (!hotel) {
      return res.status(404).json({
        success: false,
        message: 'Restaurant not found'
      });
    }

    const menuUrl = buildMenuUrl(hotel);
    const qrDataUrl = await QRCode.toDataURL(menuUrl, { width: 600, margin: 1 });
    const imageBuffer = Buffer.from(qrDataUrl.split(',')[1], 'base64');

    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader(
      'Content-Disposition',
      `attachment; filename=${hotel.menuSlug || hotel._id.toString()}-menu-qr.pdf`
    );

    const doc = new PDFDocument({ size: 'A4', margin: 50 });
    doc.pipe(res);

    doc.fontSize(26).text(hotel.restaurantName, { align: 'center' });
    doc.moveDown(0.5);
    doc.fontSize(14).fillColor('#666666').text('Scan to view our live menu', { align: 'center' });
    doc.moveDown(1.5);

    const qrSize = 260;
    const xPosition = (doc.page.width - qrSize) / 2;
    doc.image(imageBuffer, xPosition, doc.y, { width: qrSize, height: qrSize });
    doc.moveDown(2);

    doc.fontSize(12).fillColor('black');
    doc.text('Menu URL:', { align: 'center' });
    doc.fillColor('#1a73e8').text(menuUrl, {
      align: 'center',
      link: menuUrl,
      underline: true
    });
    doc.moveDown(1.5);
    doc.fillColor('black');

    if (hotel.wifiNetworkName) {
      doc.fontSize(14).text('Wi-Fi Details', { align: 'center' });
      doc.moveDown(0.5);
      doc.fontSize(12).text(`Network: ${hotel.wifiNetworkName}`, { align: 'center' });
      if (hotel.wifiPassword) {
        doc.text(`Password: ${hotel.wifiPassword}`, { align: 'center' });
      }
      doc.moveDown(1.5);
    }

    doc.fontSize(11).fillColor('#444444').text(
      'Tip: Place this QR code on each table so guests can scan and browse the menu instantly.',
      {
        align: 'center'
      }
    );

    doc.end();
  } catch (err) {
    console.error('Generate menu QR error:', err);
    if (!res.headersSent) {
      res.status(500).json({
        success: false,
        message: 'Error generating QR code',
        error: err.message
      });
    }
  }
};

exports.createMenuItem = async (req, res) => {
  if (!ensureRestaurant(req, res)) return;
  try {
    const { name, description, price, available, imageUrl } = req.body;
    if (!name || price === undefined) {
      return res.status(400).json({
        success: false,
        message: 'Dish name and price are required'
      });
    }

    const menuItem = new MenuItem({
      hotelId: req.userId,
      name: name.trim(),
      description: description?.trim(),
      price,
      available: available !== undefined ? available : true,
      imageUrl
    });

    await menuItem.save();

    res.status(201).json({
      success: true,
      message: 'Menu item created successfully',
      data: menuItem
    });
  } catch (err) {
    console.error('Create menu item error:', err);
    res.status(500).json({
      success: false,
      message: 'Error creating menu item',
      error: err.message
    });
  }
};

exports.updateMenuItem = async (req, res) => {
  if (!ensureRestaurant(req, res)) return;
  try {
    const { itemId } = req.params;
    const { name, description, price, available, imageUrl } = req.body;

    const menuItem = await MenuItem.findOne({ _id: itemId, hotelId: req.userId });
    if (!menuItem) {
      return res.status(404).json({
        success: false,
        message: 'Menu item not found'
      });
    }

    if (name !== undefined) menuItem.name = name.trim();
    if (description !== undefined) menuItem.description = description.trim();
    if (price !== undefined) menuItem.price = price;
    if (available !== undefined) menuItem.available = available;
    if (imageUrl !== undefined) menuItem.imageUrl = imageUrl;

    await menuItem.save();

    res.json({
      success: true,
      message: 'Menu item updated successfully',
      data: menuItem
    });
  } catch (err) {
    console.error('Update menu item error:', err);
    res.status(500).json({
      success: false,
      message: 'Error updating menu item',
      error: err.message
    });
  }
};

exports.toggleMenuAvailability = async (req, res) => {
  if (!ensureRestaurant(req, res)) return;
  try {
    const { itemId } = req.params;
    const { available } = req.body;

    if (available === undefined) {
      return res.status(400).json({
        success: false,
        message: 'Availability flag is required'
      });
    }

    const menuItem = await MenuItem.findOneAndUpdate(
      { _id: itemId, hotelId: req.userId },
      { available },
      { new: true }
    );

    if (!menuItem) {
      return res.status(404).json({
        success: false,
        message: 'Menu item not found'
      });
    }

    res.json({
      success: true,
      message: 'Availability updated',
      data: menuItem
    });
  } catch (err) {
    console.error('Toggle availability error:', err);
    res.status(500).json({
      success: false,
      message: 'Error updating availability',
      error: err.message
    });
  }
};

exports.deleteMenuItem = async (req, res) => {
  if (!ensureRestaurant(req, res)) return;
  try {
    const { itemId } = req.params;

    const menuItem = await MenuItem.findOneAndDelete({
      _id: itemId,
      hotelId: req.userId
    });

    if (!menuItem) {
      return res.status(404).json({
        success: false,
        message: 'Menu item not found'
      });
    }

    res.json({
      success: true,
      message: 'Menu item deleted'
    });
  } catch (err) {
    console.error('Delete menu item error:', err);
    res.status(500).json({
      success: false,
      message: 'Error deleting menu item',
      error: err.message
    });
  }
};

