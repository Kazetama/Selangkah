import 'package:material_ui/material_ui.dart';

import '../data/models/habit_category.dart';

class OnboardingPage extends StatefulWidget {
  final Future<void> Function({
    required String nickname,
    String? firstWishlistTitle,
    HabitCategory firstWishlistCategory,
    String? firstHabitTitle,
    required bool morningEnabled,
    required int morningHour,
    required int morningMinute,
    required bool eveningEnabled,
    required int eveningHour,
    required int eveningMinute,
  }) onComplete;

  const OnboardingPage({super.key, required this.onComplete});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _wishlistController = TextEditingController();
  final TextEditingController _habitController = TextEditingController();

  int _pageIndex = 0;
  HabitCategory _selectedCategory = HabitCategory.fitness;
  bool _morningEnabled = true;
  TimeOfDay _morningTime = const TimeOfDay(hour: 7, minute: 0);
  bool _eveningEnabled = true;
  TimeOfDay _eveningTime = const TimeOfDay(hour: 20, minute: 0);
  bool _submitting = false;

  static const _wishlistPresets = [
    (
      'Mulai rutin gym & badan bugar',
      HabitCategory.fitness,
      'Latihan gym 30 menit',
    ),
    (
      'Tidur & pola makan lebih sehat',
      HabitCategory.health,
      'Tidur sebelum 22:30',
    ),
    (
      'Belajar skill baru secara konsisten',
      HabitCategory.learning,
      'Belajar fokus 30 menit',
    ),
    (
      'Pikiran lebih tenang & fokus',
      HabitCategory.mindfulness,
      'Refleksi & syukur 5 menit',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _wishlistController.dispose();
    _habitController.dispose();
    super.dispose();
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _finish() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.onComplete(
        nickname: _nameController.text,
        firstWishlistTitle: _wishlistController.text,
        firstWishlistCategory: _selectedCategory,
        firstHabitTitle: _habitController.text,
        morningEnabled: _morningEnabled,
        morningHour: _morningTime.hour,
        morningMinute: _morningTime.minute,
        eveningEnabled: _eveningEnabled,
        eveningHour: _eveningTime.hour,
        eveningMinute: _eveningTime.minute,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _pageIndex = index),
                children: [
                  _buildPhilosophySlide(scheme),
                  _buildProfileAndWishlistSlide(scheme),
                  _buildReminderSlide(scheme),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) {
                      final active = _pageIndex == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 22 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color:
                              active ? scheme.primary : scheme.outlineVariant,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (_pageIndex > 0)
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => _goToPage(_pageIndex - 1),
                          child: const Text('Kembali'),
                        )
                      else
                        const SizedBox(width: 8),
                      const Spacer(),
                      if (_pageIndex < 2)
                        FilledButton(
                          onPressed: () => _goToPage(_pageIndex + 1),
                          child: const Text('Lanjut'),
                        )
                      else
                        FilledButton.icon(
                          onPressed: _submitting ? null : _finish,
                          icon: const Icon(Icons.rocket_launch_outlined),
                          label: const Text('Mulai Hari ke-1'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhilosophySlide(ColorScheme scheme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Image.asset(
                'assets/images/logo.png',
                width: 84,
                height: 84,
                semanticLabel: 'Logo Selangkah',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Selangkah',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Text(
              '"Perubahan besar tidak dimulai dari hal yang besar, melainkan dari satu langkah kecil setiap hari."',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Catat perjalananmu mulai dari Hari ke-1 hingga satu per satu wishlist impianmu tercapai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileAndWishlistSlide(ColorScheme scheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kenalan & Impian Pertamamu',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Kamu bisa melengkapi atau menambah wishlist & kebiasaan kapan saja nanti.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama Panggilan',
              hintText: 'Contoh: Andi',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _wishlistController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Wishlist Pertama (Opsional)',
              hintText: 'Misal: Mulai rutin gym tahun depan',
              prefixIcon: Icon(Icons.flag_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _wishlistPresets.map((preset) {
              return ActionChip(
                label: Text(preset.$1),
                onPressed: () {
                  setState(() {
                    _wishlistController.text = preset.$1;
                    _selectedCategory = preset.$2;
                    if (_habitController.text.trim().isEmpty) {
                      _habitController.text = preset.$3;
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _habitController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Langkah Kecil Pertama (Opsional)',
              hintText: 'Misal: Olahraga 20 menit',
              prefixIcon: Icon(Icons.check_circle_outline),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderSlide(ColorScheme scheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Pengingat Pagi & Malam',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Biar konsisten, Selangkah bisa menyapamu di pagi hari dan menanyakan "Gimana progresmu hari ini?" di malam hari.',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Pengingat Pagi'),
                  subtitle: const Text('Semangat mulai langkah kecil hari ini'),
                  value: _morningEnabled,
                  onChanged: (val) => setState(() => _morningEnabled = val),
                ),
                if (_morningEnabled)
                  ListTile(
                    leading: const SizedBox(width: 24),
                    title: const Text('Jam Pengingat Pagi'),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _morningTime,
                        );
                        if (picked != null && mounted) {
                          setState(() => _morningTime = picked);
                        }
                      },
                      child: Text(_formatTimeOfDay(_morningTime)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.nights_stay_outlined),
                  title: const Text('Check-in Malam'),
                  subtitle: const Text('"Gimana progresmu hari ini?"'),
                  value: _eveningEnabled,
                  onChanged: (val) => setState(() => _eveningEnabled = val),
                ),
                if (_eveningEnabled)
                  ListTile(
                    leading: const SizedBox(width: 24),
                    title: const Text('Jam Check-in Malam'),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _eveningTime,
                        );
                        if (picked != null && mounted) {
                          setState(() => _eveningTime = picked);
                        }
                      },
                      child: Text(_formatTimeOfDay(_eveningTime)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
