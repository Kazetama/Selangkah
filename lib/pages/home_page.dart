import 'package:flutter/material.dart';

import '../components/note_form_dialog.dart';
import '../components/step_form_dialog.dart';
import '../data/app_controller.dart';
import 'loading_page.dart';
import 'notes_page.dart';
import 'onboarding_page.dart';
import 'settings_page.dart';
import 'today_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AppController _controller = AppController();
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        if (_controller.loading) {
          return const LoadingPage();
        }
        if (!_controller.settings.hasCompletedOnboarding) {
          return OnboardingPage(onComplete: _controller.completeOnboarding);
        }

        final pages = [
          TodayPage(controller: _controller),
          NotesPage(controller: _controller),
          SettingsPage(controller: _controller),
        ];

        return Scaffold(
          appBar: AppBar(title: const Text('Selangkah')),
          body: pages[_currentTab],
          floatingActionButton: _currentTab == 2
              ? null
              : FloatingActionButton(
                  onPressed: () {
                    if (_currentTab == 0) {
                      showStepFormDialog(
                        context: context,
                        generateNotificationId:
                            _controller.generateNextNotificationId,
                        onSave: (s, {required isEdit}) =>
                            _controller.saveStep(s, isEdit: isEdit),
                      );
                    } else {
                      showNoteFormDialog(
                        context: context,
                        onSave: _controller.addNote,
                      );
                    }
                  },
                  child: const Icon(Icons.add),
                ),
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
                icon: Icon(Icons.book_outlined),
                selectedIcon: Icon(Icons.book),
                label: 'Catatan',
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
}
