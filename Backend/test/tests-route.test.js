const assert = require('node:assert/strict');
const http = require('node:http');
const test = require('node:test');
const express = require('express');
const jwt = require('jsonwebtoken');
const Attempt = require('../models/Attempt');
const TestModel = require('../models/Test');
const testsRoute = require('../routes/tests');

test("completed tests are filtered by the current user's completed attempts", async t => {
  const originalTestFind = TestModel.find;
  const originalAttemptFind = Attempt.find;
  const originalJwtSecret = process.env.JWT_SECRET;
  const userId = 'user-1';
  process.env.JWT_SECRET = 'route-test-secret';

  const fixtures = [
    { _id: 'active-completed', status: 'active' },
    { _id: 'active-pending', status: 'active' },
    { _id: 'schedule-ended', status: 'completed' }
  ].map(item => ({
    ...item,
    title: item._id,
    subject: 'Science',
    description: '',
    durationMinutes: 10,
    totalMarks: 10,
    negativeMarks: 0,
    startTime: new Date(),
    questions: [],
    isPractice: false
  }));
  const completedAttempts = [{
    _id: 'attempt-1',
    testId: { toString: () => 'active-completed' },
    submittedAt: new Date()
  }];

  TestModel.find = filter => ({
    select() {
      return this;
    },
    sort() {
      return Promise.resolve(
        fixtures.filter(item =>
          Object.entries(filter).every(([key, value]) => item[key] === value)
        )
      );
    }
  });
  Attempt.find = () => ({
    sort: () => Promise.resolve(completedAttempts)
  });

  const app = express();
  app.use((req, res, next) => {
    res.sendSuccess = data => res.json({ success: true, data });
    res.sendError = (message, statusCode) =>
      res.status(statusCode).json({ success: false, message });
    next();
  });
  app.use('/api/tests', testsRoute);
  const server = http.createServer(app);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  t.after(async () => {
    server.closeAllConnections();
    await new Promise(resolve => server.close(resolve));
    TestModel.find = originalTestFind;
    Attempt.find = originalAttemptFind;
    if (originalJwtSecret === undefined) {
      delete process.env.JWT_SECRET;
    } else {
      process.env.JWT_SECRET = originalJwtSecret;
    }
  });

  const token = jwt.sign({ id: userId }, process.env.JWT_SECRET);
  const baseUrl = `http://127.0.0.1:${server.address().port}/api/tests`;
  const getTests = async status => {
    const response = await fetch(
      `${baseUrl}?status=${status}`,
      { headers: { Authorization: `Bearer ${token}` } }
    );
    assert.equal(response.status, 200);
    return (await response.json()).data;
  };

  const completed = await getTests('completed');
  assert.deepEqual(completed.map(item => item._id), ['active-completed']);
  assert.equal(completed[0].status, 'completed');
  assert.equal(completed[0].completedAttemptId, 'attempt-1');

  const active = await getTests('active');
  assert.deepEqual(active.map(item => item._id), ['active-pending']);

  const all = await getTests('All');
  assert.equal(
    all.find(item => item._id === 'active-completed').status,
    'completed'
  );
});
