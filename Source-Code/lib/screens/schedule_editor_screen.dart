import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/guard.dart';
import '../models/shift_schedule.dart';
import '../services/permission_service.dart';
import '../services/timestamp_formatter.dart';
import '../state/supervisor_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/access_denied_view.dart';
import '../widgets/status_badge.dart';

/// Supervisor-only screen for recurring shift schedules with overnight wrap
/// support and automatic overlap/duplicate round validation.
class ScheduleEditorScreen extends StatefulWidget {
  const ScheduleEditorScreen({
    super.key,
    required this.controller,
    required this.currentUser,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onSwitchRole,
  });

  final SupervisorController controller;
  final Guard currentUser;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onSwitchRole;

  @override
  State<ScheduleEditorScreen> createState() => _ScheduleEditorScreenState();
}

class _ScheduleEditorScreenState extends State<ScheduleEditorScreen> {
  String? _selectedSiteId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final authorized =
            PermissionService.canEditSchedules(widget.currentUser);
        final schedules = widget.controller.schedulesForSite(_selectedSiteId);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Shift Schedules', style: theme.textTheme.titleLarge),
                Text(
                  'Supervisor-only Â· Overlap & duplicate round checks',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                onPressed: widget.onSwitchRole,
                tooltip: 'Switch Demo Role (Guard / Supervisor)',
                icon: const Icon(Icons.switch_account_rounded),
              ),
              IconButton(
                onPressed: widget.onToggleTheme,
                tooltip: widget.isDarkMode
                    ? 'Switch to high-contrast light mode'
                    : 'Switch to low-light dark mode',
                icon: Icon(
                  widget.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          body: !authorized
              ? AccessDeniedView(
                  featureName: 'Schedule Editor',
                  currentUser: widget.currentUser,
                  requiredRole: GuardRole.supervisor,
                  onSwitchRole: widget.onSwitchRole,
                )
              : SafeArea(
                  child: ListView(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    children: [
                      FilledButton.icon(
                        onPressed: () => _openEditorSheet(context, null),
                        icon: const Icon(Icons.add_alarm_rounded),
                        label: const Text('ADD SHIFT SCHEDULE'),
                      ),
                      const SizedBox(height: AppTokens.spaceLg),
                      Wrap(
                        spacing: AppTokens.spaceSm,
                        runSpacing: AppTokens.spaceSm,
                        children: [
                          ChoiceChip(
                            label: const Text('All Sites'),
                            selected: _selectedSiteId == null,
                            onSelected: (_) =>
                                setState(() => _selectedSiteId = null),
                          ),
                          for (final site in widget.controller.sites)
                            ChoiceChip(
                              label: Text(site.name),
                              selected: _selectedSiteId == site.id,
                              onSelected: (_) =>
                                  setState(() => _selectedSiteId = site.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppTokens.spaceMd),
                      for (final schedule in schedules) ...[
                        _ScheduleCard(
                          schedule: schedule,
                          siteName: widget.controller.siteName(schedule.siteId),
                          guardLabel: widget.controller
                              .guardName(schedule.assignedGuardId),
                          onEdit: () => _openEditorSheet(context, schedule),
                          onToggleActive: () {
                            final err = widget.controller.toggleScheduleActive(
                              actor: widget.currentUser,
                              scheduleId: schedule.id,
                            );
                            if (err != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(err)),
                              );
                            }
                          },
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                      ],
                    ],
                  ),
                ),
        );
      },
    );
  }

  Future<void> _openEditorSheet(
    BuildContext context,
    ShiftSchedule? existing,
  ) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ScheduleEditorSheet(
        controller: widget.controller,
        actor: widget.currentUser,
        existing: existing,
        initialSiteId:
            existing?.siteId ?? _selectedSiteId ?? widget.controller.sites.first.id,
      ),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Shift schedule saved (no overlaps detected).'
                : 'Schedule ${existing.code} updated.',
          ),
        ),
      );
    }
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.siteName,
    required this.guardLabel,
    required this.onEdit,
    required this.onToggleActive,
  });

  final ShiftSchedule schedule;
  final String siteName;
  final String guardLabel;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final windowLabel = TimestampFormatter.formatMinuteWindow(
      schedule.startMinutes,
      schedule.endMinutes,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(schedule.name, style: theme.textTheme.titleMedium),
                      Text(
                        '${schedule.code} Â· $siteName',
                        style: AppTheme.tabular(
                          theme.textTheme.bodyMedium!.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Guard: $guardLabel',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: schedule.isActive ? 'Active' : 'Paused',
                  tone: schedule.isActive
                      ? StatusTone.scanned
                      : StatusTone.neutral,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Wrap(
              spacing: AppTokens.spaceSm,
              runSpacing: AppTokens.spaceSm,
              children: [
                StatusBadge(
                  label: schedule.isOvernight
                      ? '$windowLabel (Overnight)'
                      : windowLabel,
                  tone: StatusTone.info,
                  icon: Icons.schedule_rounded,
                  compact: true,
                ),
                StatusBadge(
                  label: schedule.daysSummary,
                  tone: StatusTone.neutral,
                  icon: Icons.repeat_rounded,
                  compact: true,
                ),
                StatusBadge(
                  label: 'Every ${schedule.roundIntervalMinutes} min',
                  tone: StatusTone.warning,
                  icon: Icons.timer_outlined,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit'),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onToggleActive,
                    icon: Icon(
                      schedule.isActive
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                    ),
                    label: Text(schedule.isActive ? 'Pause' : 'Resume'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleEditorSheet extends StatefulWidget {
  const _ScheduleEditorSheet({
    required this.controller,
    required this.actor,
    required this.initialSiteId,
    this.existing,
  });

  final SupervisorController controller;
  final Guard actor;
  final String initialSiteId;
  final ShiftSchedule? existing;

  @override
  State<_ScheduleEditorSheet> createState() => _ScheduleEditorSheetState();
}

class _ScheduleEditorSheetState extends State<_ScheduleEditorSheet> {
  static const _intervals = [30, 45, 60, 90, 120, 180];

  late String _siteId;
  late String _guardId;
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late int _startMinutes;
  late int _endMinutes;
  late Set<int> _days;
  late int _intervalMinutes;
  List<String> _errors = const [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _siteId = widget.initialSiteId;
    _guardId = e?.assignedGuardId ?? widget.controller.activeGuardsOnly.first.id;
    _codeController = TextEditingController(text: e?.code ?? '');
    _nameController = TextEditingController(text: e?.name ?? '');
    _startMinutes = e?.startMinutes ?? 8 * 60;
    _endMinutes = e?.endMinutes ?? 16 * 60;
    _days = (e?.daysOfWeek ?? const [1, 2, 3, 4, 5]).toSet();
    _intervalMinutes = e?.roundIntervalMinutes ?? 60;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startMinutes : _endMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    setState(() {
      final mins = picked.hour * 60 + picked.minute;
      if (isStart) {
        _startMinutes = mins;
      } else {
        _endMinutes = mins;
      }
      _errors = const [];
    });
  }

  void _save() {
    final errs = widget.controller.saveShiftSchedule(
      actor: widget.actor,
      editingScheduleId: widget.existing?.id,
      code: _codeController.text,
      name: _nameController.text,
      siteId: _siteId,
      assignedGuardId: _guardId,
      startMinutes: _startMinutes,
      endMinutes: _endMinutes,
      daysOfWeek: _days.toList()..sort(),
      roundIntervalMinutes: _intervalMinutes,
    );
    if (errs.isNotEmpty) {
      setState(() => _errors = errs);
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.statusColors;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isOvernight = _endMinutes < _startMinutes;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppTokens.spaceLg,
          right: AppTokens.spaceLg,
          bottom: viewInsets.bottom + AppTokens.spaceLg,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.existing == null
                    ? 'New Recurring Shift Schedule'
                    : 'Edit Shift Schedule',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Code',
                        hintText: 'SCH-N-02',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Shift Name',
                        hintText: 'Evening Yard Shift',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<String>(
                initialValue: _siteId,
                decoration: const InputDecoration(labelText: 'Site'),
                items: widget.controller.sites
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.name} (${s.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _siteId = value;
                      _errors = const [];
                    });
                  }
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<String>(
                initialValue: _guardId,
                decoration: const InputDecoration(labelText: 'Assigned Guard'),
                items: widget.controller.activeGuardsOnly
                    .map(
                      (g) => DropdownMenuItem(
                        value: g.id,
                        child: Text('${g.fullName} (${g.code})'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _guardId = value;
                      _errors = const [];
                    });
                  }
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        'Start ${TimestampFormatter.formatMinutesOfDay(_startMinutes)}',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: false),
                      icon: const Icon(Icons.stop_rounded),
                      label: Text(
                        'End ${TimestampFormatter.formatMinutesOfDay(_endMinutes)}',
                      ),
                    ),
                  ),
                ],
              ),
              if (isOvernight) ...[
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  'Overnight shift detected â€” overlap checks span midnight.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.warningFg,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              Text('RECURRING WEEKDAYS', style: theme.textTheme.labelMedium),
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: ShiftSchedule.weekdayLabels.entries.map((entry) {
                  final selected = _days.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (value) => setState(() {
                      if (value) {
                        _days.add(entry.key);
                      } else {
                        _days.remove(entry.key);
                      }
                      _errors = const [];
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<int>(
                initialValue: _intervalMinutes,
                decoration:
                    const InputDecoration(labelText: 'Round Interval (minutes)'),
                items: _intervals
                    .map(
                      (min) => DropdownMenuItem(
                        value: min,
                        child: Text('Every $min minutes'),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _intervalMinutes = value);
                },
              ),
              if (_errors.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceMd),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.criticalBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    border: Border.all(
                      color: palette.criticalBorder,
                      width: AppTokens.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final error in _errors)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            'â€¢ $error',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.criticalFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.spaceLg),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('SAVE SHIFT SCHEDULE'),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
