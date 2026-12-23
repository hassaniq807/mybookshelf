import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:book_tracker/screens/login_screen.dart';
import 'package:book_tracker/screens/register_screen.dart';

void main() {
  testWidgets('LoginScreen displays MyBookShelf title and inputs', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.text('MyBookShelf'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('RegisterScreen displays registration fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    expect(find.text('Join MyBookShelf'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });
}
