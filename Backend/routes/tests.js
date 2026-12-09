const express = require('express');
const Test = require('../models/Test');
const Attempt = require('../models/Attempt');
const User = require('../models/User');
const auth = require('../middleware/auth');

const router = express.Router();

// Screen 1: Home Dashboard
router.get('/dashboard', auth, async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select('name studentId avatarUrl');
    const allScheduledTests = await Test.find({ isPractice: false }).select('-questions.correctIndex -questions.explanation');
    const attempts = await Attempt.find({ userId: req.user.id });

    const completedAttempts = attempts.filter(a => a.status === 'completed');
    const avgScore = completedAttempts.length > 0
      ? Number((completedAttempts.reduce((sum, a) => sum + a.percentage, 0) / completedAttempts.length).toFixed(1))
      : 0;

    const formatCard = t => ({
      _id: t._id.toString(),
      title: t.title,
      subject: t.subject,
      durationMinutes: t.durationMinutes,
      totalMarks: t.totalMarks,
      questionCount: t.questions.length,
      status: t.status,
      startTime: t.startTime
    });

    return res.sendSuccess({
      student: user,
      overview: {
        totalTestsAvailable: allScheduledTests.length,
        testsAttempted: attempts.length,
        testsCompleted: completedAttempts.length,
        averageScore: avgScore
      },
      upcomingTests: allScheduledTests.filter(t => t.status === 'upcoming').map(formatCard),
      activeTests: allScheduledTests.filter(t => t.status === 'active').map(formatCard)
    });
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 2: Available Tests (Search, Filter, Sort)
router.get('/', auth, async (req, res) => {
  try {
    const { search, subject, status, sort } = req.query;
    const filter = { isPractice: false };

    if (subject && subject !== 'All') filter.subject = subject;
    if (status && status !== 'All' && status !== 'completed') {
      filter.status = status;
    }
    if (search) {
      filter.$or = [
        { title: { $regex: search, $options: 'i' } },
        { subject: { $regex: search, $options: 'i' } }
      ];
    }

    let sortOption = { createdAt: -1 };
    if (sort === 'duration') sortOption = { durationMinutes: 1 };
    if (sort === 'date') sortOption = { startTime: 1 };

    const tests = await Test.find(filter)
      .select('-questions.correctIndex -questions.explanation')
      .sort(sortOption);

    const userAttempts = await Attempt.find({
      userId: req.user.id,
      status: 'completed'
    }).sort({ submittedAt: -1 });
    const attemptMap = {};
    userAttempts.forEach(a => { attemptMap[a.testId.toString()] = a._id.toString(); });

    const formatted = tests
      .map(t => {
        const completedAttemptId = attemptMap[t._id.toString()] || null;
        return {
          _id: t._id.toString(),
          title: t.title,
          subject: t.subject,
          description: t.description,
          durationMinutes: t.durationMinutes,
          totalMarks: t.totalMarks,
          negativeMarks: t.negativeMarks,
          status: completedAttemptId ? 'completed' : t.status,
          startTime: t.startTime,
          questionCount: t.questions.length,
          completedAttemptId
        };
      })
      .filter(test => {
        if (!status || status === 'All') return true;
        if (status === 'completed') return test.completedAttemptId !== null;
        return test.status === status;
      });

    return res.sendSuccess(formatted);
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 9: Study Materials
router.get('/study-materials', auth, async (req, res) => {
  try {
    const { search } = req.query;
    const filter = { isPractice: false };
    if (search) {
      filter.$or = [
        { subject: { $regex: search, $options: 'i' } },
        { chapter: { $regex: search, $options: 'i' } },
        { topic: { $regex: search, $options: 'i' } }
      ];
    }

    const materials = await Test.find(filter).select('subject chapter topic studySummary');
    return res.sendSuccess(materials);
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 9: Custom Self-Practice MCQ Generator
router.post('/practice/generate', auth, async (req, res) => {
  try {
    const { subject, chapters = [], topics = [], count = 10, durationMinutes = 15 } = req.body;

    if (!subject && topics.length === 0) {
      return res.sendError('Please select at least one subject or topic.', 400);
    }

    const numQuestions = Math.min(Math.max(Number(count), 10), 15);

    const query = { isPractice: false };
    if (subject) query.subject = subject;
    if (chapters.length > 0) query.chapter = { $in: chapters };
    if (topics.length > 0) query.topic = { $in: topics };

    const matchingTests = await Test.find(query);
    let questionPool = matchingTests.flatMap(t => t.questions);

    // Fallback to all questions in that subject if topic pool is small
    if (questionPool.length < numQuestions && subject) {
      const subjectTests = await Test.find({ subject, isPractice: false });
      questionPool = subjectTests.flatMap(t => t.questions);
    }

    // Final fallback across all subjects so demo always works
    if (questionPool.length === 0) {
      const allTests = await Test.find({ isPractice: false });
      questionPool = allTests.flatMap(t => t.questions);
    }

    if (questionPool.length === 0) {
      return res.sendError('No MCQs available to generate test.', 404);
    }

    const selectedQuestions = questionPool
      .sort(() => Math.random() - 0.5)
      .slice(0, numQuestions);

    const practiceTest = await Test.create({
      title: `Practice: ${topics[0] || subject}`,
      subject: subject || 'Mixed',
      topic: topics.join(', ') || 'General',
      description: 'Custom self-practice MCQ assessment',
      durationMinutes: Number(durationMinutes),
      totalMarks: selectedQuestions.length,
      negativeMarks: 0,
      status: 'active',
      isPractice: true,
      createdBy: req.user.id,
      questions: selectedQuestions
    });

    return res.sendSuccess({
      testId: practiceTest._id.toString(),
      title: practiceTest.title,
      questionCount: selectedQuestions.length,
      durationMinutes: practiceTest.durationMinutes
    }, 'Practice test generated', 201);
  } catch (err) {
    return res.sendError('Failed to generate practice test. Please retry.', 500);
  }
});

// Screen 3: Test Instructions
router.get('/:id/instructions', auth, async (req, res) => {
  try {
    const test = await Test.findById(req.params.id);
    if (!test) return res.sendError('Test not found', 404);

    return res.sendSuccess({
      _id: test._id.toString(),
      title: test.title,
      subject: test.subject,
      description: test.description,
      durationMinutes: test.durationMinutes,
      totalMarks: test.totalMarks,
      negativeMarks: test.negativeMarks,
      startTime: test.startTime,
      endTime: test.endTime,
      questionCount: test.questions.length,
      marksPerQuestion: test.questions.length > 0
        ? Number((test.totalMarks / test.questions.length).toFixed(2))
        : 1
    });
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

module.exports = router;