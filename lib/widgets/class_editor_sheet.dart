import 'package:material_ui/material_ui.dart';

import '../models/class_block.dart';
import '../store/schedule_store.dart';
import '../util/format.dart';
import 'failure_dialog.dart';

Future<bool?> showClassEditorSheet(
  BuildContext context, {
  required ScheduleStore store,
  required DateTime Function() clock,
  ClassBlock? existing,
  int? initialDay,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => ClassEditorSheet(
      store: store,
      clock: clock,
      existing: existing,
      initialDay: initialDay,
    ),
  );
}

Future<void> _undoDelete(
  ScheduleStore store,
  ScaffoldMessengerState messenger,
  ClassBlock removed,
) async {
  String? problem;
  SnackBarAction? action;
  try {
    final conflict = await store.restoreClass(removed);
    if (conflict != null) {
      problem = '${conflict.name} now takes the time of ${removed.name}.';
    }
  } on TimetableChangedException {
    problem = 'The week was replaced, so ${removed.name} stays removed.';
  } on ScheduleSaveException {
    problem = 'Could not restore ${removed.name}.';
    action = SnackBarAction(
      label: 'Try again',
      onPressed: () => _undoDelete(store, messenger, removed),
    );
  }
  if (problem == null || !messenger.mounted) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(problem), action: action));
}

const String _changedMessage =
    'This class changed or was removed. Check your week.';

class ClassEditorSheet extends StatefulWidget {
  const ClassEditorSheet({
    super.key,
    required this.store,
    required this.clock,
    this.existing,
    this.initialDay,
  });

  final ScheduleStore store;
  final DateTime Function() clock;
  final ClassBlock? existing;
  final int? initialDay;

  @override
  State<ClassEditorSheet> createState() => _ClassEditorSheetState();
}

class _ClassEditorSheetState extends State<ClassEditorSheet> {
  static const List<int> _durationPresets = [30, 45, 50, 60, 90];

  late final TextEditingController _nameController;
  late int _day;
  late int _startMinute;
  late int _durationMinutes;
  String? _nameError;
  String? _formError;
  bool _busy = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    final today = widget.clock().weekday;
    _day =
        existing?.day ??
        widget.initialDay ??
        (today >= DateTime.monday && today <= DateTime.friday
            ? today
            : DateTime.monday);
    _startMinute = existing?.startMinute ?? 8 * 60;
    _durationMinutes = existing?.durationMinutes ?? 50;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  ClassBlock _draft() {
    return ClassBlock(
      id: widget.existing?.id ?? newClassId(),
      name: _nameController.text.trim(),
      day: _day,
      startMinute: _startMinute,
      durationMinutes: _durationMinutes,
    );
  }

  void _clearErrors() {
    if (_nameError != null || _formError != null) {
      setState(() {
        _nameError = null;
        _formError = null;
      });
    }
  }

  Future<void> _pickTime() async {
    final initial = TimeOfDay(
      hour: _startMinute ~/ 60,
      minute: _startMinute % 60,
    );
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: 'Class start time',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(alwaysUse24HourFormat: uses24HourClock(context)),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startMinute = picked.hour * 60 + picked.minute;
      _formError = null;
    });
  }

  void _adjustDuration(int delta) {
    final next = (_durationMinutes + delta).clamp(
      ClassBlock.minDuration,
      ClassBlock.maxDuration,
    );
    if (next == _durationMinutes) return;
    setState(() {
      _durationMinutes = next;
      _formError = null;
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _nameError = 'Give this class a name.';
        _formError = null;
      });
      return;
    }
    if (name.length > ClassBlock.maxNameLength) {
      setState(() {
        _nameError =
            'Keep the name under ${ClassBlock.maxNameLength} characters.';
        _formError = null;
      });
      return;
    }
    final draft = _draft();
    if (draft.endMinute > ClassBlock.minutesPerDay) {
      setState(() {
        _nameError = null;
        _formError = 'This class ends after midnight. Pick an earlier start or shorter duration.';
      });
      return;
    }

    final navigator = Navigator.of(context);
    final range = formatTimeRangeMinutes(
      context,
      draft.startMinute,
      draft.durationMinutes,
    );
    setState(() => _busy = true);
    final ClassBlock? conflict;
    try {
      conflict = await widget.store.saveClass(draft, edited: widget.existing);
    } on TimetableChangedException {
      _showSaveError(navigator, _changedMessage);
      return;
    } on ScheduleSaveException {
      _showSaveError(navigator, 'Could not save the class. Try again.');
      return;
    }
    if (conflict != null) {
      _showSaveError(
        navigator,
        'Overlaps ${conflict.name} at $range. '
        'Change the time or day to avoid double booking.',
      );
      return;
    }
    _close();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (_busy || existing == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // The Undo button outlives this sheet, so it can't use its state.
    final store = widget.store;
    setState(() => _busy = true);
    try {
      await store.removeClass(existing);
    } on TimetableChangedException {
      _showSaveError(navigator, _changedMessage);
      return;
    } on ScheduleSaveException {
      _showSaveError(navigator, 'Could not delete the class. Try again.');
      return;
    }
    _close();
    if (!messenger.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${existing.name} removed'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => _undoDelete(store, messenger, existing),
          ),
        ),
      );
  }

  void _close() {
    // The user may have dismissed the sheet while it was saving.
    if (mounted && ModalRoute.of(context)!.isCurrent) {
      Navigator.of(context).pop(true);
    }
  }

  void _showSaveError(NavigatorState navigator, String message) {
    final showing = mounted && ModalRoute.of(context)!.isCurrent;
    if (!showing) showFailure(navigator, message);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _nameError = null;
      _formError = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final media = MediaQuery.of(context);
    final use24 = uses24HourClock(context);
    final durationLabel = _durationMinutes < 60
        ? '$_durationMinutes min'
        : '${_durationMinutes ~/ 60} h ${twoDigits(_durationMinutes % 60)} min';
    final endsAt = _startMinute + _durationMinutes;
    final endLabel = formatTimeValue(endsAt, use24Hour: use24);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.92),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: ShapeDecoration(
                      color: scheme.primaryContainer,
                      shape: MaterialShapeBorder(
                        shape: MaterialShapes.cookie9Sided,
                      ),
                    ),
                    child: Icon(
                      _isEditing
                          ? Icons.edit_calendar_rounded
                          : Icons.add_rounded,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit class' : 'Add class',
                      style: textTheme.headlineSmallEmphasized,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _nameController,
                autofocus: !_isEditing,
                readOnly: _busy,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: ClassBlock.maxNameLength,
                decoration: InputDecoration(
                  labelText: 'Class name',
                  hintText: 'e.g. Mathematics',
                  errorText: _nameError,
                  counterText: '',
                  prefixIcon: const Icon(Icons.auto_stories_rounded),
                ),
                onChanged: (_) => _clearErrors(),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 20),
              Text('Day', style: textTheme.titleSmallEmphasized),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < weekdayShortNames.length; i++)
                    ChoiceChip(
                      label: Text(weekdayShortNames[i]),
                      selected: _day == i + 1,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _day = i + 1;
                              _formError = null;
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text('Start time', style: textTheme.titleSmallEmphasized),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _pickTime,
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(
                        formatTimeValue(_startMinute, use24Hour: use24),
                        style: textTheme.titleMediumEmphasized,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: ShapeDecoration(
                      color: scheme.secondaryContainer,
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.flag_rounded,
                          size: 18,
                          color: scheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Ends $endLabel',
                          style: textTheme.labelLargeEmphasized?.copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Duration',
                      style: textTheme.titleSmallEmphasized,
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: '5 minutes shorter',
                    onPressed:
                        !_busy && _durationMinutes > ClassBlock.minDuration
                        ? () => _adjustDuration(-5)
                        : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  SizedBox(
                    width: 112,
                    child: Text(
                      durationLabel,
                      textAlign: TextAlign.center,
                      style: textTheme.titleMediumEmphasized,
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: '5 minutes longer',
                    onPressed:
                        !_busy && _durationMinutes < ClassBlock.maxDuration
                        ? () => _adjustDuration(5)
                        : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _durationPresets)
                    ChoiceChip(
                      label: Text('$preset min'),
                      selected: _durationMinutes == preset,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() {
                              _durationMinutes = preset;
                              _formError = null;
                            }),
                    ),
                ],
              ),
              if (_formError != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: ShapeDecoration(
                    color: scheme.errorContainer,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: scheme.onErrorContainer,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formError!,
                          style: textTheme.bodyMedium?.copyWith(
                            color: scheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  if (_isEditing) ...[
                    IconButton.outlined(
                      tooltip: 'Delete class',
                      onPressed: _busy ? null : _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: scheme.error,
                      ),
                      style: IconButton.styleFrom(
                        side: BorderSide(
                          color: scheme.error.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(Icons.check_rounded),
                      label: Text(_isEditing ? 'Save changes' : 'Add class'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
