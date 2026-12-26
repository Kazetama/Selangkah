import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:selangkah/data/app_controller.dart';
import 'package:selangkah/data/models/app_settings.dart';
import 'package:selangkah/data/services/notification_service.dart';
import 'package:selangkah/data/services/storage_service.dart';
import 'package:selangkah/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoOpNotificationService extends NotificationService {
  @override
  Future<void> init() async {}

  @override
  Future<NotificationSyncResult> syncDailyReminders(
    AppSettings settings,
  ) async =>
      const NotificationSyncResult(succeeded: true);

  @override
  Future<bool> showTestNotification({String? nickname}) async => true;
}

void main() {
  testWidgets('Alur lengkap Selangkah: Onboarding -> Hari Ini -> Perjalanan -> Wishlist -> Pengaturan', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController(
      storage: StorageService(prefs),
      notifications: _NoOpNotificationService(),
      nowProvider: () => DateTime(2026, 12, 26, 9, 0),
      logSaveDebounce: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.init();
    await controller.backgroundNotificationInit;

    await tester.pumpWidget(SelangkahApp(controller: controller));
    await tester.pumpAndSettle();

    // Slide 1 Onboarding
    expect(find.text('Selangkah'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Slide 2 Onboarding: isi nama, wishlist pertama, dan kebiasaan pertama
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama Panggilan'),
      'Dimas',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Wishlist Pertama (Opsional)'),
      'Mulai rutin gym tahun depan',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Langkah Kecil Pertama (Opsional)'),
      'Push up 20x',
    );
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();

    // Slide 3 Onboarding: Pengingat Pagi & Malam -> Mulai Hari ke-1
    expect(find.text('Pengingat Pagi & Malam'), findsOneWidget);
    await tester.tap(find.text('Mulai Hari ke-1'));
    await tester.pumpAndSettle();

    // Tab 1: Hari Ini
    expect(find.text('Halo, Dimas!'), findsOneWidget);
    expect(find.text('Hari ke-1'), findsOneWidget);
    expect(find.text('Gimana progresmu hari ini?'), findsOneWidget);

    // Scroll ke kartu kebiasaan pertama lalu centang
    await tester.scrollUntilVisible(
      find.text('Push up 20x'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Push up 20x'), findsOneWidget);

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('1 / 1 selesai'), findsOneWidget);

    // Pindah ke Tab 2: Perjalanan (Timeline Hari ke-1)
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Perjalanan'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Push up 20x'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Jejak Perjalanan Harian'), findsOneWidget);
    expect(find.text('Hari ke-1'), findsOneWidget);
    expect(find.text('Push up 20x'), findsOneWidget);

    // Pindah ke Tab 3: Wishlist
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Wishlist'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mulai rutin gym tahun depan'), findsOneWidget);

    // Pindah ke Tab 4: Pengaturan
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Pengaturan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pengingat Harian (Pagi & Malam)'), findsOneWidget);
    expect(find.text('Check-in Malam'), findsOneWidget);
  });
}
