import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../theme/app_tokens.dart';

class ManualExceptionSubmission {
  const ManualExceptionSubmission({
    required this.checkpoint,
    required this.skipCheckpoint,
    required this.reason,
    required this.note,
    required this.supervisorReviewAcknowledged,
  });

  final Checkpoint checkpoint;
  final bool skipCheckpoint;
  final ManualExceptionReason reason;
  final String note;
  final bool supervisorReviewAcknowledged;
}

/// Safe manual exception workflow requiring explicit reason, explanation,
/// and Supervisor-review acknowledgement before recording an override or skip.
class ManualExceptionSheet extends StatefulWidget {
  const ManualExceptionSheet({
    super.key,
    required this.checkpoints,
    required this.initialCheckpoint,
    required this.validator,
  });

  final List<Checkpoint> checkpoints;
  final Checkpoint initialCheckpoint;
  final String? Function({
    required ManualExceptionReason? reason,
    required String note,
    required bool supervisorReviewAcknowledged,
  }) validator;

  @override
  State<ManualExceptionSheet> createState() => _ManualExceptionSheetState();
}

class _ManualExceptionSheetState extends State<ManualExceptionSheet> {
  late Checkpoint _selectedCheckpoint;
  bool _skipCheckpoint = false;
  ManualExceptionReason? _selectedReason;
  final TextEditingController _noteController = TextEditingController();
  bool _acknowledged = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _selectedCheckpoint = widget.initialCheckpoint;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _handleSubmit() {
    final validationError = widget.validator(
      reason: _selectedReason,
      note: _noteController.text,
      supervisorReviewAcknowledged: _acknowledged,
    );
    if (validationError != null) {
      setState(() => _errorText = validationError);
      return;
    }
    Navigator.of(context).pop(
      ManualExceptionSubmission(
        checkpoint: _selectedCheckpoint,
        skipCheckpoint: _skipCheckpoint,
        reason: _selectedReason!,
        note: _noteController.text.trim(),
        supervisorReviewAcknowledged: _acknowledged,
      ),
    );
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
              Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 26,
                    color: palette.warningFg,
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      'Safe Manual Exception',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Container(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                decoration: BoxDecoration(
                  color: palette.warningBg,
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                  border: Border.all(
                    color: palette.warningBorder,
                    width: AppTokens.borderWidth,
                  ),
                ),
                child: Text(
                  'Use only when QR or NFC scanning is unavailable or unsafe. '
                  'Logged permanently with your Guard ID and timestamp for Supervisor review.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.warningFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              DropdownButtonFormField<Checkpoint>(
                initialValue: _selectedCheckpoint,
                decoration: const InputDecoration(
                  labelText: 'Checkpoint',
                ),
                items: widget.checkpoints
                    .map(
                      (cp) => DropdownMenuItem(
                        value: cp,
                        child: Text(
                          '${cp.code} Â· ${cp.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedCheckpoint = value);
                  }
                },
              ),
              const SizedBox(height: AppTokens.spaceLg),
              Text(
                'EXCEPTION ACTION',
                style: theme.textTheme.labelMedium,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    icon: Icon(Icons.edit_note_rounded),
                    label: Text('Manual Verify'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    icon: Icon(Icons.skip_next_rounded),
                    label: Text('Skip (Unsafe)'),
                  ),
                ],
                selected: {_skipCheckpoint},
                onSelectionChanged: (selection) {
                  setState(() => _skipCheckpoint = selection.first);
                },
              ),
              const SizedBox(height: AppTokens.spaceLg),
              DropdownButtonFormField<ManualExceptionReason>(
                initialValue: _selectedReason,
                decoration: const InputDecoration(
                  labelText: 'Required Reason',
                  hintText: 'Choose why scanning failed',
                ),
                items: ManualExceptionReason.values
                    .map(
                      (reason) => DropdownMenuItem(
                        value: reason,
                        child: Text(reason.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _selectedReason = value;
                  _errorText = null;
                }),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Explanation Note (required)',
                  hintText: 'Describe tag condition, obstruction, or hazardâ€¦',
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              CheckboxListTile(
                value: _acknowledged,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(
                  'I confirm this follows site exception procedure and will be reviewed by a Supervisor.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onChanged: (value) => setState(() {
                  _acknowledged = value ?? false;
                  _errorText = null;
                }),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: AppTokens.spaceSm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  decoration: BoxDecoration(
                    color: palette.criticalBg,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    border: Border.all(
                      color: palette.criticalBorder,
                      width: AppTokens.borderWidth,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: palette.criticalFg,
                        size: 20,
                      ),
                      const SizedBox(width: AppTokens.spaceSm),
                      Expanded(
                        child: Text(
                          _errorText!,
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
                onPressed: _handleSubmit,
                icon: Icon(
                  _skipCheckpoint
                      ? Icons.flag_rounded
                      : Icons.check_circle_outline_rounded,
                ),
                label: Text(
                  _skipCheckpoint
                      ? 'LOG SKIPPED EXCEPTION'
                      : 'LOG MANUAL VERIFICATION',
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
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
