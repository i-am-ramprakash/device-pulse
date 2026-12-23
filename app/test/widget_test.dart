import 'package:flutter_test/flutter_test.dart';
import 'package:device_pulse_app/main.dart';

void main() {
  testWidgets('renders DevicePulse login screen with demo roles', (tester) async {
    await tester.pumpWidget(const DevicePulseApp());

    expect(find.text('DevicePulse IoT'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Technician (Innsbruck)'), findsOneWidget);
  });
}
