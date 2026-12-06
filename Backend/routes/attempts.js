const express = require('express');
const Test = require('../models/Test');
const Attempt = require('../models/Attempt');
const auth = require('../middleware/auth');

const router = express.Router();

// Screen 3 -> Screen 4: Start or Resume Exam
router.post('/start/:testId', auth, async (req, res) => {
  try {
    const test = await Test.findById(req.params.testId);
    if (!test) return res.sendError('Test not found', 404);

    let attempt = await Attempt.findOne({
      userId: req.user.id,
      testId: test._id,
      status: 'in_progress',
      expiresAt: { $gt: new Date() }
    });

    if (!attempt) {
      const expiresAt = new Date(Date.now() + test.durationMinutes * 60 * 1000);
      const initialAnswers = test.questions.map((q, idx) => ({
        questionId: q._id,
        selectedIndex: null,
        status: idx === 0 ? 'unanswered' : 'not_visited'
      }));

      attempt = await Attempt.create({
        userId: req.user.id,
        testId: test._id,
        expiresAt,
        answers: initialAnswers
      });
    }

    const remainingSeconds = Math.max(
      0,
      Math.floor((new Date(attempt.expiresAt).getTime() - Date.now()) / 1000)
    );

    const safeQuestions = test.questions.map(q => ({
      _id: q._id.toString(),
      questionText: q.questionText,
      options: q.options,
      topic: q.topic
    }));

    return res.sendSuccess({
      attemptId: attempt._id.toString(),
      testId: test._id.toString(),
      testTitle: test.title,
      subject: test.subject,
      durationMinutes: test.durationMinutes,
      remainingSeconds,
      expiresAt: attempt.expiresAt.toISOString(),
      questions: safeQuestions,
      answers: attempt.answers
    });
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 4: Auto-save Single Question Response
router.patch('/:attemptId/answer', auth, async (req, res) => {
  try {
    const { questionId, selectedIndex, status } = req.body;
    const attempt = await Attempt.findOne({ _id: req.params.attemptId, userId: req.user.id });

    if (!attempt) return res.sendError('Attempt not found', 404);
    if (attempt.status === 'completed') {
      return res.sendError('Test is already submitted', 400);
    }

    const answerItem = attempt.answers.find(a => a.questionId.toString() === questionId);
    if (answerItem) {
      answerItem.selectedIndex = selectedIndex;
      answerItem.status = status;
    }

    await attempt.save();
    return res.sendSuccess({ answers: attempt.answers }, 'Answer saved');
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 5 -> Screen 6: Submit Test & Grade
router.post('/:attemptId/submit', auth, async (req, res) => {
  try {
    const attempt = await Attempt.findOne({ _id: req.params.attemptId, userId: req.user.id });
    if (!attempt) return res.sendError('Attempt not found', 404);

    if (attempt.status === 'completed') {
      return res.sendSuccess({ attemptId: attempt._id.toString() }, 'Already submitted');
    }

    const test = await Test.findById(attempt.testId);
    const marksPerQuestion = test.questions.length > 0
      ? test.totalMarks / test.questions.length
      : 1;

    let correctCount = 0;
    let incorrectCount = 0;
    let unansweredCount = 0;
    const weakTopicSet = new Set();

    test.questions.forEach(question => {
      const userAns = attempt.answers.find(
        a => a.questionId.toString() === question._id.toString()
      );

      if (!userAns || userAns.selectedIndex === null) {
        unansweredCount++;
        weakTopicSet.add(question.topic);
      } else if (userAns.selectedIndex === question.correctIndex) {
        correctCount++;
      } else {
        incorrectCount++;
        weakTopicSet.add(question.topic);
      }
    });

    const rawScore = (correctCount * marksPerQuestion) - (incorrectCount * test.negativeMarks);
    const finalScore = Math.max(0, Number(rawScore.toFixed(2)));
    const percentage = test.totalMarks > 0
      ? Number(((finalScore / test.totalMarks) * 100).toFixed(1))
      : 0;

    const attemptedTotal = correctCount + incorrectCount;
    const accuracy = attemptedTotal > 0
      ? Number(((correctCount / attemptedTotal) * 100).toFixed(1))
      : 0;

    attempt.status = 'completed';
    attempt.submittedAt = new Date();
    attempt.score = finalScore;
    attempt.percentage = percentage;
    attempt.accuracy = accuracy;
    attempt.correctCount = correctCount;
    attempt.incorrectCount = incorrectCount;
    attempt.unansweredCount = unansweredCount;
    attempt.weakTopics = Array.from(weakTopicSet);

    await attempt.save();

    return res.sendSuccess(
      { attemptId: attempt._id.toString() },
      'Test submitted successfully'
    );
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 6: Results & Detailed Question Review
router.get('/:attemptId/result', auth, async (req, res) => {
  try {
    const attempt = await Attempt.findOne({ _id: req.params.attemptId, userId: req.user.id })
      .populate('userId', 'name studentId');

    if (!attempt) return res.sendError('Result not found', 404);
    if (attempt.status !== 'completed') {
      return res.sendError('Test has not been submitted yet', 400);
    }

    const test = await Test.findById(attempt.testId);

    const questionReview = test.questions.map(q => {
      const userAns = attempt.answers.find(a => a.questionId.toString() === q._id.toString());
      return {
        questionId: q._id.toString(),
        questionText: q.questionText,
        options: q.options,
        selectedIndex: userAns ? userAns.selectedIndex : null,
        correctIndex: q.correctIndex,
        explanation: q.explanation,
        topic: q.topic,
        isCorrect: userAns !== undefined && userAns.selectedIndex === q.correctIndex
      };
    });

    return res.sendSuccess({
      attemptId: attempt._id.toString(),
      studentName: attempt.userId.name,
      testId: test._id.toString(),
      testTitle: test.title,
      subject: test.subject,
      isPractice: test.isPractice,
      totalMarks: test.totalMarks,
      score: attempt.score,
      percentage: attempt.percentage,
      accuracy: attempt.accuracy,
      correctCount: attempt.correctCount,
      incorrectCount: attempt.incorrectCount,
      unansweredCount: attempt.unansweredCount,
      weakTopics: attempt.weakTopics,
      questionReview
    });
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

// Screen 7: My Results & Test History
router.get('/history/all', auth, async (req, res) => {
  try {
    const { subject, sort } = req.query;
    const sortQuery = sort === 'highest' ? { percentage: -1 } : { submittedAt: -1 };

    const attempts = await Attempt.find({ userId: req.user.id, status: 'completed' })
      .populate('testId', 'title subject totalMarks isPractice')
      .sort(sortQuery);

    let formatted = attempts
      .filter(a => a.testId !== null)
      .map(a => ({
        attemptId: a._id.toString(),
        testId: a.testId._id.toString(),
        testName: a.testId.title,
        subject: a.testId.subject,
        isPractice: a.testId.isPractice,
        attemptDate: a.submittedAt,
        score: a.score,
        totalMarks: a.testId.totalMarks,
        percentage: a.percentage,
        status: a.status
      }));

    if (subject && subject !== 'All') {
      formatted = formatted.filter(item => item.subject.toLowerCase() === subject.toLowerCase());
    }

    return res.sendSuccess(formatted);
  } catch (err) {
    return res.sendError(err.message, 500);
  }
});

module.exports = router;