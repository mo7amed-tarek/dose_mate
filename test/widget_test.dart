import 'dart:io';

import 'package:dose_mate/app.dart';
import 'package:dose_mate/core/di/injection_container.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = Directory.systemTemp.createTempSync('dose_mate_test_');
    Hive.init(tempDir.path);
    await initDependencies();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('Smoke test onboarding page', (WidgetTester tester) async {
    await tester.pumpWidget(const DoseMateApp(initialRoute: '/onboarding'));
    await tester.pumpAndSettle();

    expect(find.text('لا تنس دواءك مرة أخرى'), findsOneWidget);
  });
}
