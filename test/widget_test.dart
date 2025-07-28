import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bokmap_services/main.dart'; // Make sure this path is correct

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build the app and trigger a frame with isLoggedIn set to true or false.
    await tester.pumpWidget(const MyApp(isLoggedIn: false));

    // NOTE: The below test assumes a counter app, but your app may not use a counter.
    // So if there's no '+' icon, this will fail.

    // Try to find the text '0'
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that the counter has incremented.
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
}
