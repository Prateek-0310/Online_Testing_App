const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const User = require('../models/User');
const auth = require('../middleware/auth');

const router = express.Router();

// Register
router.post('/register', async (req, res) => {
  try {
    const { name, email, password, studentId } = req.body;
    if (!name || !email || !password || !studentId) {
      return res.sendError('All fields are required', 400);
    }

    const existing = await User.findOne({ $or: [{ email }, { studentId }] });
    if (existing) {
      return res.sendError('Email or Student ID already exists', 400);
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = await User.create({
      name,
      email,
      password: hashedPassword,
      studentId
    });

    const token = jwt.sign({ id: user._id }, process.env.JWT_SECRET, { expiresIn: '7d' });
    return res.sendSuccess({
      token,
      user: {
        id: user._id.toString(),
        name: user.name,
        email: user.email,
        studentId: user.studentId,
        avatarUrl: user.avatarUrl,
        notificationsEnabled: user.notificationsEnabled
      }
    }, 'Registration successful', 201);
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Login
router.post('/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    const user = await User.findOne({ email });
    if (!user) return res.sendError('Invalid email or password', 400);

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) return res.sendError('Invalid email or password', 400);

    const token = jwt.sign({ id: user._id }, process.env.JWT_SECRET, { expiresIn: '7d' });
    return res.sendSuccess({
      token,
      user: {
        id: user._id.toString(),
        name: user.name,
        email: user.email,
        studentId: user.studentId,
        avatarUrl: user.avatarUrl,
        notificationsEnabled: user.notificationsEnabled
      }
    }, 'Login successful');
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 8: Get Profile
router.get('/profile', auth, async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select('-password');
    if (!user) return res.sendError('User not found', 404);
    return res.sendSuccess(user);
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 8: Edit Profile & Notification Settings
router.patch('/profile', auth, async (req, res) => {
  try {
    const { name, avatarUrl, notificationsEnabled } = req.body;
    const updated = await User.findByIdAndUpdate(
      req.user.id,
      {
        ...(name && { name }),
        ...(avatarUrl !== undefined && { avatarUrl }),
        ...(notificationsEnabled !== undefined && { notificationsEnabled })
      },
      { new: true }
    ).select('-password');

    return res.sendSuccess(updated, 'Profile updated');
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 8: Change Password
router.patch('/change-password', auth, async (req, res) => {
  try {
    const { currentPassword, newPassword } = req.body;
    const user = await User.findById(req.user.id);

    const isMatch = await bcrypt.compare(currentPassword, user.password);
    if (!isMatch) return res.sendError('Current password is incorrect', 400);

    user.password = await bcrypt.hash(newPassword, 10);
    await user.save();
    return res.sendSuccess(null, 'Password updated successfully');
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

module.exports = router;