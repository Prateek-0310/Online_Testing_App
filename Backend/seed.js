require('dotenv').config();
const mongoose = require('mongoose');
const Test = require('./models/Test');

const sampleTests = [
  {
    title: 'Data Structures & Algorithms Mid-Term',
    subject: 'Computer Science',
    chapter: 'Arrays, Trees & Graphs',
    topic: 'Complexity & Traversals',
    description: 'Core evaluation covering time complexity, sorting, and tree/graph traversals.',
    studySummary: 'Binary Search runs in O(log n) on sorted arrays. BFS uses a Queue; DFS uses a Stack/recursion.',
    durationMinutes: 20,
    totalMarks: 20,
    negativeMarks: 0.5,
    status: 'active',
    isPractice: false,
    questions: [
      {
        questionText: 'What is the worst-case time complexity of Binary Search on a sorted array of n elements?',
        options: ['O(1)', 'O(log n)', 'O(n)', 'O(n log n)'],
        correctIndex: 1,
        explanation: 'Binary search halves the search space on every comparison, taking at most log2(n) steps.',
        topic: 'Time Complexity'
      },
      {
        questionText: 'Which data structure is used for Breadth-First Search (BFS) traversal of a graph?',
        options: ['Stack', 'Queue', 'Priority Queue', 'Hash Set'],
        correctIndex: 1,
        explanation: 'BFS visits neighbors level by level using a FIFO Queue.',
        topic: 'Graph Traversals'
      },
      {
        questionText: 'What is the maximum number of nodes at level L (root at level 0) of a binary tree?',
        options: ['2^L', '2^(L-1)', '2L', 'L^2'],
        correctIndex: 0,
        explanation: 'At root level 0 there is 2^0 = 1 node, at level 1 there are 2^1 = 2 nodes, and so on.',
        topic: 'Binary Trees'
      },
      {
        questionText: 'Which sorting algorithm has the best average-case time complexity among the following?',
        options: ['Bubble Sort', 'Insertion Sort', 'Merge Sort', 'Selection Sort'],
        correctIndex: 2,
        explanation: 'Merge Sort consistently runs in O(n log n) time across best, average, and worst cases.',
        topic: 'Sorting'
      },
      {
        questionText: 'Which traversal of a Binary Search Tree (BST) yields elements in sorted ascending order?',
        options: ['Preorder', 'Inorder', 'Postorder', 'Level Order'],
        correctIndex: 1,
        explanation: 'Inorder traversal visits Left -> Root -> Right, producing sorted values in a BST.',
        topic: 'Binary Trees'
      }
    ]
  },
  {
    title: 'Probability & Statistics Quiz 1',
    subject: 'Mathematics',
    chapter: 'Probability Distributions',
    topic: 'Bayes Theorem & Random Variables',
    description: 'Scheduled assessment on conditional probability and discrete distributions.',
    studySummary: 'P(A|B) = [P(B|A) * P(A)] / P(B). Total probability across a sample space always equals 1.',
    durationMinutes: 15,
    totalMarks: 15,
    negativeMarks: 0,
    status: 'active',
    isPractice: false,
    questions: [
      {
        questionText: 'If two fair coins are tossed simultaneously, what is the probability of getting at least one head?',
        options: ['1/4', '1/2', '3/4', '1'],
        correctIndex: 2,
        explanation: 'Sample space is {HH, HT, TH, TT}. Three of the four outcomes have at least one head.',
        topic: 'Conditional Probability'
      },
      {
        questionText: 'What is the sum of probabilities of all possible outcomes of a discrete random variable?',
        options: ['0', '0.5', '1', 'Infinity'],
        correctIndex: 2,
        explanation: 'By the axioms of probability, the total probability across the sample space equals 1.',
        topic: 'Random Variables'
      },
      {
        questionText: 'If events A and B are independent, what is P(A ∩ B)?',
        options: ['P(A) + P(B)', 'P(A) * P(B)', 'P(A) / P(B)', '0'],
        correctIndex: 1,
        explanation: 'For independent events, the joint probability is the product of their individual probabilities.',
        topic: 'Conditional Probability'
      },
      {
        questionText: 'What is the expected value of a single roll of a fair 6-sided die?',
        options: ['3', '3.5', '4', '6'],
        correctIndex: 1,
        explanation: 'E[X] = (1 + 2 + 3 + 4 + 5 + 6) / 6 = 21 / 6 = 3.5.',
        topic: 'Random Variables'
      },
      {
        questionText: 'In a standard normal distribution, what are the mean and standard deviation respectively?',
        options: ['1 and 0', '0 and 1', '0 and 0', '1 and 1'],
        correctIndex: 1,
        explanation: 'A standard normal distribution Z ~ N(0, 1) has mean 0 and variance/standard deviation 1.',
        topic: 'Distributions'
      }
    ]
  },
  {
    title: 'Database Management Systems Final',
    subject: 'Computer Science',
    chapter: 'Normalization & SQL',
    topic: 'ACID Properties & Joins',
    description: 'Upcoming comprehensive test on relational algebra and transactions.',
    studySummary: 'ACID stands for Atomicity, Consistency, Isolation, Durability. 3NF eliminates transitive dependencies.',
    durationMinutes: 45,
    totalMarks: 50,
    negativeMarks: 1,
    status: 'upcoming',
    isPractice: false,
    startTime: new Date(Date.now() + 2 * 24 * 60 * 60 * 1000),
    questions: [
      {
        questionText: 'Which ACID property guarantees that a transaction is treated as a single indivisible unit?',
        options: ['Atomicity', 'Consistency', 'Isolation', 'Durability'],
        correctIndex: 0,
        explanation: 'Atomicity ensures either all operations of a transaction succeed or none take effect.',
        topic: 'Transactions'
      },
      {
        questionText: 'Which normal form removes transitive dependencies on the primary key?',
        options: ['1NF', '2NF', '3NF', 'BCNF'],
        correctIndex: 2,
        explanation: 'Third Normal Form (3NF) requires that non-prime attributes depend only on candidate keys.',
        topic: 'Normalization'
      }
    ]
  }
];

async function seedDB() {
  try {
    await mongoose.connect(process.env.MONGO_URI);
    await Test.deleteMany({});
    await Test.insertMany(sampleTests);
    console.log('Database seeded with sample tests!');
    process.exit(0);
  } catch (err) {
    console.error('Seed error:', err);
    process.exit(1);
  }
}

seedDB();