# ScanServe - Quick Setup Guide

## 🚀 Quick Start (3 Steps)

### 1. **Database (MongoDB)**
```bash
# Option A: Local MongoDB (if installed)
mongod --dbpath mongodb-data

# Option B: MongoDB Atlas
# Update auth_lab-main/.env with your Atlas connection string
```

### 2. **Backend (Node.js)**
```bash
cd auth_lab-main
npm install          # First time only
npm run dev          # Development mode (auto-restart)
# Server runs on http://localhost:3000
```

### 3. **Frontend (Flutter)**
```bash
flutter pub get      # First time only
flutter run          # Run on device/emulator
```

## 📝 Configuration

### Backend `.env` file (already created)
Location: `auth_lab-main/.env`
```
MONGODB_URI=mongodb://localhost:27017/auth_lab
PORT=3000
JWT_SECRET=your-secret-key-change-in-production
NODE_ENV=development
```

### Frontend API URL
Location: `lib/services/api_service.dart` (line 11)
- **Local/Web**: `http://127.0.0.1:3000/api` ✅ (current)
- **Android Emulator**: `http://10.0.2.2:3000/api`
- **Physical Device**: `http://YOUR_IP:3000/api` (find IP with `ipconfig`)

## ✅ Verify Setup

1. **Backend**: Open http://localhost:3000 - should see API welcome message
2. **Database**: Check backend console for "✅ Connected to MongoDB"
3. **Frontend**: App should connect to backend (check for network errors)

## 🐛 Troubleshooting

- **Backend won't start**: Check if MongoDB is running
- **Frontend can't connect**: Update `baseUrl` in `api_service.dart` for your device
- **Port 3000 in use**: Change `PORT` in `.env` file

