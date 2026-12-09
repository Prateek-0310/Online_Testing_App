// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:online_testing_app/main.dart';

void main() {
  testWidgets('shows the sign-in form when no session is saved', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TestingApp());
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('requires acknowledgement before starting a test', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TestInstructionsScreen(
          test: {
            'title': 'Sample assessment',
            'subject': 'Computer Science',
            'questionCount': 10,
            'durationMinutes': 20,
            'totalMarks': 20,
            'negativeMarks': 0.5,
          },
        ),
      ),
    );

    final startButton = find.widgetWithText(FilledButton, 'Start test');
    expect(tester.widget<FilledButton>(startButton).onPressed, isNull);

    await tester.ensureVisible(
      find.text('I have read and understood the instructions.'),
    );
    await tester.tap(find.text('I have read and understood the instructions.'));
    await tester.pump();

    expect(tester.widget<FilledButton>(startButton).onPressed, isNotNull);
  });

  testWidgets('shows the submission summary before final submit', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SubmitConfirmationScreen(
          totalQuestions: 12,
          answeredQuestions: 8,
          unansweredQuestions: 4,
          markedForReviewQuestions: 2,
        ),
      ),
    );

    expect(find.text('Total questions'), findsOneWidget);
    expect(find.text('Answered'), findsOneWidget);
    expect(find.text('Unanswered'), findsOneWidget);
    expect(find.text('Marked for review'), findsOneWidget);
    expect(
      find.textContaining('After submission, your answers cannot be changed.'),
      findsOneWidget,
    );
  });
}
