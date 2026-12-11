require('dotenv').config();
const express = require('express');
const mongoose = require('mongoose');
const cors = require('cors');

const authRoutes = require('./routes/auth');
const testRoutes = require('./routes/tests');
const attemptRoutes = require('./routes/attempts');

const app = express();

app.use(cors({ origin: '*' }));
app.use(express.json());

// Standardized JSON response helpers for Flutter
app.use((req, res, next) => {
  res.sendSuccess = (data, message = 'Success', statusCode = 200) => {
    return res.status(statusCode).json({ success: true, message, data });
  };
  res.sendError = (message = 'Something went wrong', statusCode = 400) => {
    return res.status(statusCode).json({ success: false, message, data: null });
  };
  next();
});

app.use('/api/auth', authRoutes);
app.use('/api/tests', testRoutes);
app.use('/api/attempts', attemptRoutes);

app.get('/', (req, res) => {
  res.sendSuccess({ status: 'online' }, 'Online Testing API is running');
});

const PORT = process.env.PORT || 5000;
mongoose.connect(process.env.MONGO_URI)
  .then(() => {
    console.log('Connected to MongoDB');
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`Server running on http://0.0.0.0:${PORT}`);
    });
  })
  .catch(err => {
    console.error('MongoDB connection error:', err);
    process.exitCode = 1;
  });