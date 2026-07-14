// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:somira/app/app.dart';

void main() {
  testWidgets('Onboarding flow renders correctly', (WidgetTester tester) async {
    Get.testMode = true;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      Get.reset();
      Get.testMode = false;
    });

    await tester.pumpWidget(const OnboardingApp());
    await tester.pump();

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName == 'assets/images/logo.png',
      ),
      findsOneWidget,
    );

    await tester.pumpAndSettle();

    expect(find.text('Arrive into calm'), findsOneWidget);
    expect(find.text('Begin your reset'), findsOneWidget);
    expect(find.byType(AnimatedBuilder), findsAtLeastNWidgets(1));
  });
}
