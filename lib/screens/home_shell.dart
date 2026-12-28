import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/class_block.dart';
import '../store/schedule_store.dart';
import '../store/settings_store.dart';
import '../widgets/class_editor_sheet.dart';
import '../widgets/expressive_nav_bar.dart';
import 'now_page.dart';
import 'settings_page.dart';
import 'week_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.store,
    required this.settings,
    required this.clock,
  });

  final ScheduleStore store;
  final SettingsStore settings;
  final DateTime Function() clock;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final PageController _pageController = PageController();
  int _tab = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _tab) return;
    setState(() => _tab = index);
    // animateToPage asserts that its duration is above zero.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _openEditor({ClassBlock? existing}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showClassEditorSheet(
      context,
      store: widget.store,
      clock: widget.clock,
      existing: existing,
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SettingsPage(store: widget.store, settings: widget.settings),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (index) {
            if (index != _tab) setState(() => _tab = index);
          },
          children: [
            WeekPage(
              store: widget.store,
              clock: widget.clock,
              onOpenSettings: _openSettings,
              onAddClass: _openEditor,
              onEditClass: (block) => _openEditor(existing: block),
            ),
            NowPage(
              store: widget.store,
              clock: widget.clock,
              onOpenSettings: _openSettings,
              onAddClass: _openEditor,
              onEditClass: (block) => _openEditor(existing: block),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ExpressiveNavBar(
        selectedIndex: _tab,
        onSelected: _selectTab,
        destinations: [
          NavDestination(
            label: context.l10n.navWeek,
            icon: Icons.calendar_view_week_rounded,
            selectedIcon: Icons.calendar_view_week_rounded,
          ),
          NavDestination(
            label: context.l10n.navNow,
            icon: Icons.play_circle_rounded,
            selectedIcon: Icons.bolt_rounded,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.l10n.addClass),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
