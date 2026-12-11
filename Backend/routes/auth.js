const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const crypto = require('node:crypto');
const User = require('../models/User');
const auth = require('../middleware/auth');

const router = express.Router();
const googleCertsUrl = 'https://www.googleapis.com/oauth2/v3/certs';
let googleSigningKeys;
let googleSigningKeysExpiresAt = 0;

async function getGoogleSigningKeys(forceRefresh = false) {
  if (!forceRefresh && googleSigningKeys && Date.now() < googleSigningKeysExpiresAt) {
    return googleSigningKeys;
  }

  const response = await fetch(googleCertsUrl, {
    signal: AbortSignal.timeout(5000)
  });
  if (!response.ok) throw new Error('Google signing keys could not be retrieved');

  const { keys } = await response.json();
  if (!Array.isArray(keys)) throw new Error('Google signing keys response is invalid');

  const cacheControl = response.headers.get('cache-control') || '';
  const maxAge = Number(cacheControl.match(/max-age=(\d+)/)?.[1] || 300);
  googleSigningKeys = keys;
  googleSigningKeysExpiresAt = Date.now() + maxAge * 1000;
  return googleSigningKeys;
}

async function verifyGoogleIdToken(idToken, clientId) {
  const segments = idToken.split('.');
  if (segments.length !== 3) return null;

  let header;
  let claims;
  try {
    header = JSON.parse(Buffer.from(segments[0], 'base64url').toString());
    claims = JSON.parse(Buffer.from(segments[1], 'base64url').toString());
  } catch {
    return null;
  }
  if (header.alg !== 'RS256' || typeof header.kid !== 'string') return null;

  let signingKey = (await getGoogleSigningKeys()).find(key => key.kid === header.kid);
  if (!signingKey) {
    signingKey = (await getGoogleSigningKeys(true)).find(key => key.kid === header.kid);
  }
  if (!signingKey) return null;

  const publicKey = crypto.createPublicKey({ key: signingKey, format: 'jwk' });
  const signatureIsValid = crypto.verify(
    'RSA-SHA256',
    Buffer.from(`${segments[0]}.${segments[1]}`),
    publicKey,
    Buffer.from(segments[2], 'base64url')
  );
  const now = Math.floor(Date.now() / 1000);
  const audienceMatches = Array.isArray(claims.aud)
    ? claims.aud.includes(clientId)
    : claims.aud === clientId;
  const issuerMatches = [
    'accounts.google.com',
    'https://accounts.google.com'
  ].includes(claims.iss);

  if (
    !signatureIsValid ||
    !audienceMatches ||
    (Array.isArray(claims.aud) &&
      claims.aud.length > 1 &&
      claims.azp !== clientId) ||
    !issuerMatches ||
    typeof claims.sub !== 'string' ||
    !claims.sub ||
    typeof claims.email !== 'string' ||
    claims.email_verified !== true ||
    !Number.isFinite(claims.exp) ||
    claims.exp <= now
  ) {
    return null;
  }
  return claims;
}

function createAuthResponse(user) {
  const token = jwt.sign({ id: user._id }, process.env.JWT_SECRET, { expiresIn: '7d' });
  return {
    token,
    user: {
      id: user._id.toString(),
      name: user.name,
      email: user.email,
      studentId: user.studentId,
      avatarUrl: user.avatarUrl,
      notificationsEnabled: user.notificationsEnabled
    }
  };
}

// Register
router.post('/register', async (req, res) => {
  try {
    const { name, password, studentId } = req.body;
    const email = typeof req.body.email === 'string'
      ? req.body.email.trim().toLowerCase()
      : '';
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
    const { password } = req.body;
    const email = typeof req.body.email === 'string'
      ? req.body.email.trim().toLowerCase()
      : '';
    const user = await User.findOne({ email });
    if (!user || !user.password) {
      return res.sendError('Invalid email or password', 400);
    }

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

// Google sign-in; the ID token is verified against Google's current signing keys.
router.post('/google', async (req, res) => {
  const clientId = process.env.GOOGLE_CLIENT_ID;
  if (!clientId) return res.sendError('Google sign-in is not configured', 503);

  const idToken = req.body.idToken;
  if (typeof idToken !== 'string' || idToken.length > 10000) {
    return res.sendError('A valid Google ID token is required', 400);
  }

  let claims;
  try {
    claims = await verifyGoogleIdToken(idToken, clientId);
  } catch (err) {
    console.error('Google ID token verification failed:', err);
    return res.sendError('Google sign-in is temporarily unavailable', 503);
  }
  if (!claims) return res.sendError('Google ID token is invalid or expired', 401);

  try {
    const email = claims.email.trim().toLowerCase();
    let user = await User.findOne({ email });
    if (user) {
      if (user.googleId && user.googleId !== claims.sub) {
        return res.sendError('A different Google account is linked to this email', 409);
      }
      if (!user.googleId) {
        user.googleId = claims.sub;
        if (!user.avatarUrl && typeof claims.picture === 'string') {
          user.avatarUrl = claims.picture;
        }
        await user.save();
      }
    } else {
      user = await User.create({
        name: typeof claims.name === 'string' && claims.name.trim()
          ? claims.name.trim()
          : email,
        email,
        googleId: claims.sub,
        studentId: `GOOGLE-${claims.sub}`,
        avatarUrl: typeof claims.picture === 'string' ? claims.picture : ''
      });
    }

    return res.sendSuccess(
      createAuthResponse(user),
      'Google sign-in successful'
    );
  } catch (err) {
    console.error('Google sign-in account setup failed:', err);
    return res.sendError('Unable to sign in with Google', 500);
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

    if (!user) return res.sendError('User not found', 404);
    if (!user.password) {
      return res.sendError('This account does not have a password set', 400);
    }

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