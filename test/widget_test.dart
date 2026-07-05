import 'package:flutter_test/flutter_test.dart';

// FIXED: Use 'safestep' (your project name) instead of 'just'
import 'package:safestep/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    // This now correctly finds SafeStepApp from your main.dart
    await tester.pumpWidget(const SafeStepApp());

    // Note: Since your SafeStep app doesn't have the default 
    // counter '0' or '1', the rest of the default test 
    // code below would fail. You can remove or comment it out.
  });
}