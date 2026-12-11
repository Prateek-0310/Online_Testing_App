const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const http = require('node:http');
const test = require('node:test');
const express = require('express');
const User = require('../models/User');
const authRoutes = require('../routes/auth');

const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', {
  modulusLength: 2048
});
const publicJwk = { ...publicKey.export({ format: 'jwk' }), kid: 'test-key' };

function createIdToken(claimOverrides = {}) {
  const encode = value => Buffer.from(JSON.stringify(value)).toString('base64url');
  const header = encode({ alg: 'RS256', kid: 'test-key' });
  const claims = encode({
    iss: 'https://accounts.google.com',
    aud: 'test-google-client',
    sub: 'google-subject-1',
    email: 'student@example.com',
    email_verified: true,
    name: 'Test Student',
    exp: Math.floor(Date.now() / 1000) + 3600,
    ...claimOverrides
  });
  const signedData = `${header}.${claims}`;
  const signature = crypto.sign(
    'RSA-SHA256',
    Buffer.from(signedData),
    privateKey
  ).toString('base64url');
  return `${signedData}.${signature}`;
}

async function startAuthServer() {
  const app = express();
  app.use(express.json());
  app.use((req, res, next) => {
    res.sendSuccess = (data, message, statusCode = 200) =>
      res.status(statusCode).json({ success: true, message, data });
    res.sendError = (message, statusCode = 400) =>
      res.status(statusCode).json({ success: false, message, data: null });
    next();
  });
  app.use('/api/auth', authRoutes);
  const server = http.createServer(app);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  return {
    server,
    url: `http://127.0.0.1:${server.address().port}/api/auth/google`
  };
}

test('Google sign-in validates ID tokens and creates passwordless accounts', async t => {
  const originalFetch = global.fetch;
  const originalFindOne = User.findOne;
  const originalCreate = User.create;
  const originalGoogleClientId = process.env.GOOGLE_CLIENT_ID;
  const originalJwtSecret = process.env.JWT_SECRET;
  const linkedUser = {
    _id: 'student-existing',
    name: 'Existing Student',
    email: 'student@example.com',
    studentId: 'STU-1',
    password: 'existing-password-hash',
    googleId: undefined,
    avatarUrl: '',
    notificationsEnabled: true,
    save: async function () {}
  };
  const users = [linkedUser];
  process.env.GOOGLE_CLIENT_ID = 'test-google-client';
  process.env.JWT_SECRET = 'google-route-test-secret';
  global.fetch = async (input, options) => {
    if (String(input) === 'https://www.googleapis.com/oauth2/v3/certs') {
      return {
        ok: true,
        headers: { get: () => 'public, max-age=300' },
        json: async () => ({ keys: [publicJwk] })
      };
    }
    return originalFetch(input, options);
  };
  User.findOne = async ({ email }) => users.find(user => user.email === email) || null;
  User.create = async details => {
    const user = {
      ...details,
      _id: 'student-1',
      notificationsEnabled: true,
      save: async function () {}
    };
    users.push(user);
    return user;
  };

  const { server, url } = await startAuthServer();
  t.after(async () => {
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    global.fetch = originalFetch;
    User.findOne = originalFindOne;
    User.create = originalCreate;
    if (originalGoogleClientId === undefined) {
      delete process.env.GOOGLE_CLIENT_ID;
    } else {
      process.env.GOOGLE_CLIENT_ID = originalGoogleClientId;
    }
    if (originalJwtSecret === undefined) {
      delete process.env.JWT_SECRET;
    } else {
      process.env.JWT_SECRET = originalJwtSecret;
    }
  });

  const invalidResponse = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      idToken: createIdToken({ aud: 'another-client' })
    })
  });
  assert.equal(invalidResponse.status, 401);

  const unverifiedResponse = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      idToken: createIdToken({ email_verified: false })
    })
  });
  assert.equal(unverifiedResponse.status, 401);

  const linkedResponse = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ idToken: createIdToken() })
  });
  assert.equal(linkedResponse.status, 200);
  assert.equal(linkedUser.googleId, 'google-subject-1');

  const createdResponse = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      idToken: createIdToken({
        sub: 'google-subject-2',
        email: 'new-student@example.com',
        name: 'New Student'
      })
    })
  });
  assert.equal(createdResponse.status, 200);
  const result = await createdResponse.json();
  assert.equal(result.success, true);
  assert.equal(result.data.user.studentId, 'GOOGLE-google-subject-2');
  assert.equal(result.data.user.email, 'new-student@example.com');
  assert.equal(users[1].password, undefined);
  assert.equal(users[1].googleId, 'google-subject-2');
});
