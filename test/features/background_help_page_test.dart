import 'package:arthiq/features/settings/background_capture_help_page.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('guidance keeps the three topics separate and promises nothing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => const MaterialApp(home: BackgroundCaptureHelpPage()),
      ),
    );
    expect(find.text('1. Notification access'), findsOneWidget);
    expect(find.text('2. SMS permission'), findsOneWidget);
    expect(find.text('3. Battery restrictions (Samsung)'), findsOneWidget);
    expect(find.textContaining('Allow restricted settings'), findsOneWidget);
    expect(find.textContaining('cannot promise'), findsOneWidget);
    expect(find.textContaining('Optional'), findsWidgets);
  });
}
