// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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

  testWidgets('shows the challenge card and phone-sized stats grid', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final api = Api(
      client: MockClient((_) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'overview': {
                'testsCompleted': 2,
                'totalTestsAvailable': 4,
                'testsAttempted': 3,
                'averageScore': 75,
              },
              'activeTests': [],
              'upcomingTests': [],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(
          api: api,
          token: 'test-token',
          user: const {'name': 'Test Student'},
          onExplore: () {},
          onOpenResults: () {},
          onOpenStudy: () {},
          onOpenTest: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TODAY’S CHALLENGE'), findsOneWidget);
    expect(find.text('STATS OVERVIEW'), findsOneWidget);
    expect(find.text('2 / 4'), findsOneWidget);
    final statsGrid = tester.widget<GridView>(find.byType(GridView));
    expect(
      (statsGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
          .crossAxisCount,
      2,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('asks the user to sign in after creating an account', (
    WidgetTester tester,
  ) async {
    final requestedPaths = <String>[];
    var authenticated = false;
    final api = Api(
      client: MockClient((request) async {
        requestedPaths.add(request.url.path);
        final isRegister = request.url.path == '/api/auth/register';
        return http.Response(
          jsonEncode({
            'success': true,
            'message': isRegister
                ? 'Registration successful'
                : 'Login successful',
            'data': {
              'token': 'test-token',
              'user': {'name': 'Test User'},
            },
          }),
          isRegister ? 201 : 200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AuthScreen(
          api: api,
          onAuthenticated: (token, user) async {
            authenticated = true;
          },
        ),
      ),
    );

    final registerToggle = find.text('New here? Create an account');
    await tester.ensureVisible(registerToggle);
    await tester.tap(registerToggle);
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    for (final entry in [
      (0, 'Test User'),
      (1, 'student-123'),
      (2, 'test@example.com'),
      (3, 'password123'),
    ]) {
      final field = fields.at(entry.$1);
      await tester.ensureVisible(field);
      await tester.enterText(field, entry.$2);
    }
    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(requestedPaths, ['/api/auth/register']);
    expect(authenticated, isFalse);
    expect(find.text('Account created'), findsOneWidget);
    expect(
      find.text(
        'Your account has been created. Please log in with the credentials you just created.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Continue to sign in'));
    await tester.pumpAndSettle();

    final emailField = find.byType(TextFormField).first;
    await tester.ensureVisible(emailField);
    await tester.enterText(emailField, 'test@example.com');
    final passwordField = find.byType(TextFormField).last;
    await tester.ensureVisible(passwordField);
    await tester.enterText(passwordField, 'password123');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(requestedPaths, ['/api/auth/register', '/api/auth/login']);
    expect(authenticated, isTrue);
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
