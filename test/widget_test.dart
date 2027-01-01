import 'package:craftforge_bedrock/providers/app_state.dart';
import 'package:craftforge_bedrock/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LoginScreen shows real OAuth + @gmail.com OTP without Guest or API UI',
      (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(state: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CraftForge'), findsOneWidget);
    expect(find.text('Teruskan dengan Google'), findsOneWidget);
    expect(find.text('Teruskan dengan GitHub'), findsOneWidget);
    expect(find.text('Teruskan dengan Discord'), findsOneWidget);
    expect(find.text('Log Masuk dengan E-mel (@gmail.com)'), findsOneWidget);

    // Explicitly forbidden items must not appear
    expect(find.textContaining('Tetamu'), findsNothing);
    expect(find.textContaining('Guest'), findsNothing);
    expect(find.textContaining('API Key'), findsNothing);
    expect(find.textContaining('60fps'), findsNothing);
    expect(find.textContaining('60 FPS'), findsNothing);
  });
}
