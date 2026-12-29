import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../models/guard.dart';
import '../services/permission_service.dart';
import '../services/timestamp_formatter.dart';
import '../state/supervisor_controller.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';
import '../widgets/access_denied_view.dart';
import '../widgets/status_badge.dart';

/// Supervisor-only screen to configure checkpoint names, sites, route order,
/// permitted time windows, and QR/NFC tag bindings with duplicate validation.
class CheckpointEditorScreen extends StatefulWidget {
  const CheckpointEditorScreen({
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
  State<CheckpointEditorScreen> createState() => _CheckpointEditorScreenState();
}

class _CheckpointEditorScreenState extends State<CheckpointEditorScreen> {
  String? _selectedSiteId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final authorized =
            PermissionService.canEditCheckpoints(widget.currentUser);

        final checkpoints =
            widget.controller.checkpointsForSite(_selectedSiteId);

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Checkpoint Editor', style: theme.textTheme.titleLarge),
                Text(
                  'Supervisor-only Â· Duplicate & window validation',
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
                  featureName: 'Checkpoint Editor',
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
                        icon: const Icon(Icons.add_location_alt_outlined),
                        label: const Text('ADD CHECKPOINT'),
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
                      for (final cp in checkpoints) ...[
                        _CheckpointConfigCard(
                          checkpoint: cp,
                          siteName: widget.controller.siteName(cp.siteId),
                          onEdit: () => _openEditorSheet(context, cp),
                          onToggleActive: () {
                            final err = widget.controller.toggleCheckpointActive(
                              actor: widget.currentUser,
                              checkpointId: cp.id,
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
    Checkpoint? existing,
  ) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CheckpointEditorSheet(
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
                ? 'Checkpoint saved (validated for duplicates).'
                : 'Checkpoint ${existing.code} updated.',
          ),
        ),
      );
    }
  }
}

class _CheckpointConfigCard extends StatelessWidget {
  const _CheckpointConfigCard({
    required this.checkpoint,
    required this.siteName,
    required this.onEdit,
    required this.onToggleActive,
  });

  final Checkpoint checkpoint;
  final String siteName;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final windowText = checkpoint.hasTimeWindow
        ? TimestampFormatter.formatMinuteWindow(
            checkpoint.windowStartMinutes!,
            checkpoint.windowEndMinutes!,
          )
        : 'Any time';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: Text(
                    '${checkpoint.sequenceOrder}',
                    style: AppTheme.tabular(theme.textTheme.labelLarge!),
                  ),
                ),
                const SizedBox(width: AppTokens.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(checkpoint.name, style: theme.textTheme.titleMedium),
                      Text(
                        '${checkpoint.code} Â· $siteName',
                        style: AppTheme.tabular(
                          theme.textTheme.bodyMedium!.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: checkpoint.isActive ? 'Active' : 'Inactive',
                  tone: checkpoint.isActive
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
                  label: checkpoint.isOvernightWindow
                      ? 'Window $windowText (Overnight)'
                      : 'Window $windowText',
                  tone: checkpoint.hasTimeWindow
                      ? StatusTone.info
                      : StatusTone.neutral,
                  icon: Icons.schedule_rounded,
                  compact: true,
                ),
                if (checkpoint.isMandatory)
                  const StatusBadge(
                    label: 'Mandatory',
                    tone: StatusTone.warning,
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
                      checkpoint.isActive
                          ? Icons.pause_circle_outline
                          : Icons.play_circle_outline,
                    ),
                    label: Text(checkpoint.isActive ? 'Disable' : 'Enable'),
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

class _CheckpointEditorSheet extends StatefulWidget {
  const _CheckpointEditorSheet({
    required this.controller,
    required this.actor,
    required this.initialSiteId,
    this.existing,
  });

  final SupervisorController controller;
  final Guard actor;
  final String initialSiteId;
  final Checkpoint? existing;

  @override
  State<_CheckpointEditorSheet> createState() => _CheckpointEditorSheetState();
}

class _CheckpointEditorSheetState extends State<_CheckpointEditorSheet> {
  late String _siteId;
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _orderController;
  late final TextEditingController _hintController;
  late final TextEditingController _qrController;
  late final TextEditingController _nfcController;

  bool _limitTimeWindow = false;
  int _windowStartMinutes = 8 * 60;
  int _windowEndMinutes = 20 * 60;
  bool _isMandatory = true;
  List<String> _errors = const [];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _siteId = widget.initialSiteId;
    _codeController = TextEditingController(text: e?.code ?? '');
    _nameController = TextEditingController(text: e?.name ?? '');
    _orderController = TextEditingController(
      text: '${e?.sequenceOrder ?? widget.controller.nextOrderForSite(_siteId)}',
    );
    _hintController = TextEditingController(text: e?.locationHint ?? '');
    _qrController = TextEditingController(text: e?.qrPayload ?? '');
    _nfcController = TextEditingController(text: e?.nfcTagUid ?? '');
    _limitTimeWindow = e?.hasTimeWindow ?? false;
    _windowStartMinutes = e?.windowStartMinutes ?? 8 * 60;
    _windowEndMinutes = e?.windowEndMinutes ?? 20 * 60;
    _isMandatory = e?.isMandatory ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _orderController.dispose();
    _hintController.dispose();
    _qrController.dispose();
    _nfcController.dispose();
    super.dispose();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final currentMinutes = isStart ? _windowStartMinutes : _windowEndMinutes;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: currentMinutes ~/ 60,
        minute: currentMinutes % 60,
      ),
    );
    if (picked == null) return;
    setState(() {
      final mins = picked.hour * 60 + picked.minute;
      if (isStart) {
        _windowStartMinutes = mins;
      } else {
        _windowEndMinutes = mins;
      }
      _errors = const [];
    });
  }

  void _save() {
    final order = int.tryParse(_orderController.text.trim());
    final errs = widget.controller.saveCheckpoint(
      actor: widget.actor,
      editingCheckpointId: widget.existing?.id,
      code: _codeController.text,
      name: _nameController.text,
      siteId: _siteId,
      locationHint: _hintController.text,
      sequenceOrder: order,
      windowStartMinutes: _limitTimeWindow ? _windowStartMinutes : null,
      windowEndMinutes: _limitTimeWindow ? _windowEndMinutes : null,
      qrPayload: _qrController.text,
      nfcTagUid: _nfcController.text,
      isMandatory: _isMandatory,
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
                widget.existing == null ? 'New Checkpoint' : 'Edit Checkpoint',
                style: theme.textTheme.titleLarge,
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
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Code',
                        hintText: 'CP-N-07',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.spaceMd),
                  Expanded(
                    child: TextField(
                      controller: _orderController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Order',
                        hintText: '7',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Checkpoint Name',
                  hintText: 'e.g. East Boiler Door',
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _hintController,
                decoration: const InputDecoration(
                  labelText: 'Location Hint (optional)',
                  hintText: 'Zone, floor, or nearby marker',
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              SwitchListTile(
                value: _limitTimeWindow,
                contentPadding: EdgeInsets.zero,
                title: const Text('Restrict Permitted Time Window'),
                subtitle: Text(
                  _limitTimeWindow
                      ? (_windowEndMinutes < _windowStartMinutes
                          ? 'Overnight window wraps past midnight.'
                          : 'Checks must occur inside this daily window.')
                      : 'Allowed at any time during patrol.',
                ),
                onChanged: (v) => setState(() => _limitTimeWindow = v),
              ),
              if (_limitTimeWindow) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(isStart: true),
                        icon: const Icon(Icons.schedule_rounded),
                        label: Text(
                          'Start ${TimestampFormatter.formatMinutesOfDay(_windowStartMinutes)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceMd),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(isStart: false),
                        icon: const Icon(Icons.schedule_rounded),
                        label: Text(
                          'End ${TimestampFormatter.formatMinutesOfDay(_windowEndMinutes)}',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _qrController,
                decoration: const InputDecoration(
                  labelText: 'QR Payload (optional)',
                  hintText: 'QR:SITE-NORTH:CP-N-07',
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _nfcController,
                decoration: const InputDecoration(
                  labelText: 'NFC Tag UID (optional)',
                  hintText: '04:A1:22:B3:07',
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SwitchListTile(
                value: _isMandatory,
                contentPadding: EdgeInsets.zero,
                title: const Text('Mandatory Checkpoint'),
                subtitle:
                    const Text('Missing or skipping flags Supervisor review.'),
                onChanged: (v) => setState(() => _isMandatory = v),
              ),
              if (_errors.isNotEmpty) ...[
                const SizedBox(height: AppTokens.spaceSm),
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
                label: const Text('SAVE CHECKPOINT'),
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
