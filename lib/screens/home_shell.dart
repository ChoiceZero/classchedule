import 'package:material_ui/material_ui.dart';

import '../models/class_block.dart';
import '../store/schedule_store.dart';
import '../widgets/class_editor_sheet.dart';
import '../widgets/expressive_nav_bar.dart';
import 'now_page.dart';
import 'week_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store, required this.clock});

  final ScheduleStore store;
  final DateTime Function() clock;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const List<NavDestination> _destinations = [
    NavDestination(
      label: 'Week',
      icon: Icons.calendar_view_week_rounded,
      selectedIcon: Icons.calendar_view_week_rounded,
    ),
    NavDestination(
      label: 'Now',
      icon: Icons.play_circle_rounded,
      selectedIcon: Icons.bolt_rounded,
    ),
  ];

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
              onAddClass: _openEditor,
              onEditClass: (block) => _openEditor(existing: block),
            ),
            NowPage(
              store: widget.store,
              clock: widget.clock,
              onAddClass: _openEditor,
              onEditClass: (block) => _openEditor(existing: block),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ExpressiveNavBar(
        selectedIndex: _tab,
        onSelected: _selectTab,
        destinations: _destinations,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add class'),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
}
