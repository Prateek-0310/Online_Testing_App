const mongoose = require('mongoose');

const questionSchema = new mongoose.Schema({
  questionText: { type: String, required: true },
  options: {
    type: [String],
    validate: [arr => arr.length === 4, 'Each question must have exactly 4 options']
  },
  correctIndex: { type: Number, required: true, min: 0, max: 3 },
  explanation: { type: String, default: 'No explanation provided.' },
  topic: { type: String, default: 'General' }
});

const testSchema = new mongoose.Schema({
  title: { type: String, required: true },
  subject: { type: String, required: true },
  chapter: { type: String, default: 'General' },
  topic: { type: String, default: 'General' },
  description: { type: String, default: '' },
  studySummary: { type: String, default: '' },
  durationMinutes: { type: Number, required: true },
  totalMarks: { type: Number, required: true },
  negativeMarks: { type: Number, default: 0 },
  status: {
    type: String,
    enum: ['upcoming', 'active', 'completed'],
    default: 'active'
  },
  isPractice: { type: Boolean, default: false },
  createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', default: null },
  startTime: { type: Date, default: Date.now },
  endTime: { type: Date, default: null },
  questions: [questionSchema]
}, { timestamps: true });

module.exports = mongoose.model('Test', testSchema);