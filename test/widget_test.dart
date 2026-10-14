import 'package:flutter_test/flutter_test.dart';

import 'package:qr_attendance_system/main.dart';

void main() {
  testWidgets('shows the role selection screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('TDM Attendance'), findsOneWidget);
    expect(find.text('Choose your role'), findsOneWidget);
    expect(find.text('Employee'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
  });
}
