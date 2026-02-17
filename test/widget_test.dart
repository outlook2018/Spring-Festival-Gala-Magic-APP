// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:calculator_app/main.dart';

void main() {
  testWidgets('Calculator adds numbers', (WidgetTester tester) async {
    await tester.pumpWidget(const CalculatorApp());

    final display = find.byKey(const Key('displayValue'));
    final expr = find.byKey(const Key('exprLine'));

    expect(display, findsOneWidget);
    expect((tester.widget(display) as Text).data, '0');

    Future<void> tap(String label) async {
      await tester.tap(find.byKey(Key('btn_$label')));
      await tester.pump();
    }

    await tap('1');
    await tap('1');
    await tap('1');
    await tap('1');
    await tap('+');
    await tap('2');
    await tap('2');
    await tap('2');
    await tap('2');
    await tap('=');

    expect((tester.widget(display) as Text).data, '3333');
    expect((tester.widget(expr) as Text).data, '1111 + 2222 = 3333');
  });
}
