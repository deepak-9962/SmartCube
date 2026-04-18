// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:focus_cube_app/main.dart';

void main() {
  testWidgets('App shows main navigation tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const FocusCubeApp());

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Block Apps'), findsOneWidget);
    expect(find.text('Stats'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
