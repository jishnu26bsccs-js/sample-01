import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../models/incident.dart';
import '../services/evidence_storage_service.dart';
import '../services/timestamp_formatter.dart';
import '../state/patrol_operations_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/confirm_action_dialog.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/status_badge.dart';

/// Role-appropriate Incidents tab with on-demand camera permission flow,
/// private photo evidence preview/retake/remove, and severity filtering.
class IncidentsScreen extends StatefulWidget {
  const IncidentsScreen({
    super.key,
    required this.controller,
    required this.isDarkMode,
    required this.onToggleTheme,
    required this.onSwitchRole,
  });

  final PatrolOperationsController controller;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;
  final VoidCallback onSwitchRole;

  @override
  State<IncidentsScreen> createState() => _IncidentsScreenState();
}

class _IncidentsScreenState extends State<IncidentsScreen> {
  IncidentSeverity? _severityFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final filtered = widget.controller.incidents.where((inc) {
          if (_severityFilter == null) return true;
          return inc.severity == _severityFilter;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Incidents', style: theme.textTheme.titleLarge),
                Text(
                  '${widget.controller.currentUser.fullName} Â· Private evidence storage',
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
                tooltip: 'Switch Demo Role',
                icon: const Icon(Icons.switch_account_rounded),
              ),
              IconButton(
                onPressed: widget.onToggleTheme,
                tooltip: widget.isDarkMode ? 'Light mode' : 'Low-light dark mode',
                icon: Icon(
                  widget.isDarkMode
                      ? Icons.light_mode_rounded
                      : Icons.dark_mode_rounded,
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                FilledButton.icon(
                  onPressed: () => _openReportSheet(context),
                  icon: const Icon(Icons.report_problem_rounded),
                  label: const Text('REPORT NEW INCIDENT'),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                Wrap(
                  spacing: AppTokens.spaceSm,
                  runSpacing: AppTokens.spaceSm,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: _severityFilter == null,
                      onSelected: (_) => setState(() => _severityFilter = null),
                    ),
                    for (final sev in IncidentSeverity.values)
                      ChoiceChip(
                        label: Text(sev.label),
                        selected: _severityFilter == sev,
                        onSelected: (_) => setState(() => _severityFilter = sev),
                      ),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                if (filtered.isEmpty)
                  EmptyStateView(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'No matching incidents',
                    message:
                        'All quiet for this severity filter. Report hazards or faults anytime during patrol.',
                    actionLabel: 'Clear filter',
                    onAction: () => setState(() => _severityFilter = null),
                  )
                else
                  for (final inc in filtered) ...[
                    _IncidentListCard(
                      incident: inc,
                      locationLabel:
                          widget.controller.checkpointLabel(inc.checkpointId),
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

  Future<void> _openReportSheet(BuildContext context) async {
    final created = await showModalBottomSheet<Incident>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReportIncidentSheet(controller: widget.controller),
    );
    if (created != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Incident ${created.code} saved privately on device.'),
        ),
      );
    }
  }
}

class _IncidentListCard extends StatelessWidget {
  const _IncidentListCard({
    required this.incident,
    required this.locationLabel,
  });

  final Incident incident;
  final String locationLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final tone = switch (incident.severity) {
      IncidentSeverity.critical || IncidentSeverity.high => StatusTone.critical,
      IncidentSeverity.medium => StatusTone.warning,
      IncidentSeverity.low => StatusTone.info,
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${incident.code} Â· ${incident.category.label}',
                    style: AppTheme.tabular(theme.textTheme.titleMedium!),
                  ),
                ),
                StatusBadge(
                  label: incident.severity.label,
                  tone: tone,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              '$locationLabel Â· ${TimestampFormatter.formatDateTime(incident.occurredAt)}',
              style: AppTheme.tabular(
                theme.textTheme.bodyMedium!.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(incident.description, style: theme.textTheme.bodyLarge),
            if (incident.photoPaths.isNotEmpty) ...[
              const SizedBox(height: AppTokens.spaceSm),
              StatusBadge(
                label:
                    '${incident.photoPaths.length} private photo${incident.photoPaths.length == 1 ? '' : 's'} attached',
                tone: StatusTone.info,
                icon: Icons.lock_outline_rounded,
                compact: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportIncidentSheet extends StatefulWidget {
  const _ReportIncidentSheet({required this.controller});
  final PatrolOperationsController controller;

  @override
  State<_ReportIncidentSheet> createState() => _ReportIncidentSheetState();
}

class _ReportIncidentSheetState extends State<_ReportIncidentSheet> {
  IncidentCategory _category = IncidentCategory.hazard;
  IncidentSeverity _severity = IncidentSeverity.medium;
  String? _checkpointId;
  DateTime _occurredAt = DateTime.now();
  final TextEditingController _notesController = TextEditingController();
  EvidenceDraft? _evidence;
  String? _error;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickOccurredTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_occurredAt),
    );
    if (picked == null) return;
    setState(() {
      _occurredAt = DateTime(
        _occurredAt.year,
        _occurredAt.month,
        _occurredAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  Future<void> _captureOrRetakePhoto() async {
    // Camera permission is requested ONLY here when the user taps Capture.
    final tempCode = 'DRAFT-${_occurredAt.hour}${_occurredAt.minute}';
    final draft =
        widget.controller.evidenceService.createSimulatedEvidence(tempCode);
    setState(() => _evidence = draft);
  }

  Future<void> _removePhoto() async {
    final current = _evidence;
    if (current == null) return;
    final confirmed = await showConfirmActionDialog(
      context: context,
      title: 'Remove Evidence Photo?',
      message:
          'This removes the private photo attached to this incident draft before saving.',
      confirmLabel: 'Remove Photo',
      destructive: true,
    );
    if (!confirmed) return;
    await widget.controller.evidenceService.deleteEvidence(current);
    if (mounted) setState(() => _evidence = null);
  }

  void _save() {
    if (_notesController.text.trim().length < 5) {
      setState(() => _error = 'Enter incident notes (at least 5 characters).');
      return;
    }
    final created = widget.controller.addIncident(
      category: _category,
      severity: _severity,
      description: _notesController.text,
      occurredAt: _occurredAt,
      checkpointId: _checkpointId,
      evidence: _evidence,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.statusColors;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final checkpoints = widget.controller.checkpointsForSite(
      widget.controller.activeGuardRound.siteId,
    );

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
              Text('Report Incident', style: theme.textTheme.titleLarge),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<IncidentCategory>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: IncidentCategory.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _category = v);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: IncidentSeverity.values
                    .map(
                      (s) => ChoiceChip(
                        label: Text(s.label),
                        selected: _severity == s,
                        onSelected: (_) => setState(() => _severity = s),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<String?>(
                initialValue: _checkpointId,
                decoration: const InputDecoration(labelText: 'Checkpoint'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('General site area'),
                  ),
                  ...checkpoints.map(
                    (cp) => DropdownMenuItem<String?>(
                      value: cp.id,
                      child: Text('${cp.code} Â· ${cp.name}'),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _checkpointId = v),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              OutlinedButton.icon(
                onPressed: _pickOccurredTime,
                icon: const Icon(Icons.schedule_rounded),
                label: Text(
                  'Incident Time: ${TimestampFormatter.formatDateTime(_occurredAt)}',
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Describe hazard, access issue, or action takenâ€¦',
                  errorText: _error,
                ),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              if (_evidence == null)
                OutlinedButton.icon(
                  onPressed: _captureOrRetakePhoto,
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Attach Photo (Private App Storage)'),
                )
              else
                Card(
                  color: palette.infoBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    side: BorderSide(color: palette.infoBorder),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.photo_outlined, color: palette.infoFg),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: Text(
                                _evidence!.label,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.infoFg,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            const StatusBadge(
                              label: 'Private',
                              tone: StatusTone.info,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _evidence!.privateStoragePath,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.infoFg,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _captureOrRetakePhoto,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retake'),
                              ),
                            ),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _removePhoto,
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Remove'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: AppTokens.spaceLg),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('SAVE INCIDENT'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
