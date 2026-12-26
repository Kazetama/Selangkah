import 'package:material_ui/material_ui.dart';

import '../components/activity_form_dialog.dart';
import '../components/step_form_dialog.dart';
import '../components/wishlist_form_dialog.dart';
import '../data/app_controller.dart';
import '../data/models/habit_category.dart';
import 'journey_page.dart';
import 'loading_page.dart';
import 'onboarding_page.dart';
import 'settings_page.dart';
import 'today_page.dart';
import 'wishlist_page.dart';

class HomePage extends StatefulWidget {
  final AppController controller;

  const HomePage({super.key, required this.controller});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.refreshCurrentDate();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      widget.controller.flushPendingSaves();
    }
  }

  static const _tabTitles = [
    'Selangkah',
    'Perjalanan',
    'Wishlist',
    'Pengaturan',
  ];

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading) {
          return const LoadingPage();
        }
        if (!controller.settings.hasCompletedOnboarding) {
          return OnboardingPage(
            onComplete: ({
              required nickname,
              firstWishlistTitle,
              firstWishlistCategory = HabitCategory.general,
              firstHabitTitle,
              required morningEnabled,
              required morningHour,
              required morningMinute,
              required eveningEnabled,
              required eveningHour,
              required eveningMinute,
            }) async {
              await controller.completeOnboarding(
                nickname: nickname,
                firstWishlistTitle: firstWishlistTitle,
                firstWishlistCategory: firstWishlistCategory,
                firstHabitTitle: firstHabitTitle,
                morningEnabled: morningEnabled,
                morningHour: morningHour,
                morningMinute: morningMinute,
                eveningEnabled: eveningEnabled,
                eveningHour: eveningHour,
                eveningMinute: eveningMinute,
              );
            },
          );
        }

        return Scaffold(
          appBar: AppBar(title: Text(_tabTitles[_currentTab])),
          // IndexedStack menjaga seluruh tab tetap hidup sehingga pindah tab instan
          // dan posisi scroll tiap halaman tetap terjaga.
          body: IndexedStack(
            index: _currentTab,
            children: [
              TodayPage(
                controller: controller,
                onOpenWishlistTab: () => setState(() => _currentTab = 2),
              ),
              JourneyPage(controller: controller),
              WishlistPage(controller: controller),
              SettingsPage(controller: controller),
            ],
          ),
          floatingActionButton: _buildFab(context, controller),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentTab,
            onDestinationSelected: (i) => setState(() => _currentTab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                selectedIcon: Icon(Icons.today),
                label: 'Hari Ini',
              ),
              NavigationDestination(
                icon: Icon(Icons.timeline_outlined),
                selectedIcon: Icon(Icons.timeline),
                label: 'Perjalanan',
              ),
              NavigationDestination(
                icon: Icon(Icons.flag_outlined),
                selectedIcon: Icon(Icons.flag),
                label: 'Wishlist',
              ),
              NavigationDestination(
                icon: Icon(Icons.settings_outlined),
                selectedIcon: Icon(Icons.settings),
                label: 'Pengaturan',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget? _buildFab(BuildContext context, AppController controller) {
    if (_currentTab == 0) {
      return FloatingActionButton.extended(
        onPressed: () => showStepFormDialog(
          context: context,
          wishlists: controller.wishlists,
          onSave: (s, {required isEdit}) =>
              controller.saveStep(s, isEdit: isEdit),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Kebiasaan'),
      );
    }
    if (_currentTab == 1) {
      return FloatingActionButton.extended(
        onPressed: () => showActivityFormDialog(
          context: context,
          dayNumber: controller.summary.currentDayNumber,
          wishlists: controller.wishlists,
          onSave: (title, {wishlistId}) => controller.addActivity(
            title: title,
            wishlistId: wishlistId,
          ),
        ),
        icon: const Icon(Icons.add_task),
        label: const Text('Catat Aktivitas'),
      );
    }
    if (_currentTab == 2) {
      return FloatingActionButton.extended(
        onPressed: () => showWishlistFormDialog(
          context: context,
          onSave: (w, {required isEdit}) =>
              controller.saveWishlist(w, isEdit: isEdit),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Wishlist'),
      );
    }
    return null;
  }
}
