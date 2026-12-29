import 'package:material_ui/material_ui.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';
import '../theme/app_tokens.dart';

class QuickIncidentSubmission {
  const QuickIncidentSubmission({
    required this.category,
    required this.severity,
    required this.description,
    this.checkpointId,
  });

  final IncidentCategory category;
  final IncidentSeverity severity;
  final String description;
  final String? checkpointId;
}

/// Fast incident-reporting shortcut sheet launched directly from the Guard
/// dashboard without losing patrol progress.
class QuickIncidentSheet extends StatefulWidget {
  const QuickIncidentSheet({
    super.key,
    required this.checkpoints,
    this.suggestedCheckpointId,
  });

  final List<Checkpoint> checkpoints;
  final String? suggestedCheckpointId;

  @override
  State<QuickIncidentSheet> createState() => _QuickIncidentSheetState();
}

class _QuickIncidentSheetState extends State<QuickIncidentSheet> {
  IncidentCategory _category = IncidentCategory.hazard;
  IncidentSeverity _severity = IncidentSeverity.medium;
  String? _checkpointId;
  final TextEditingController _descriptionController = TextEditingController();
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _checkpointId = widget.suggestedCheckpointId;
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _descriptionController.text.trim();
    if (text.length < 5) {
      setState(() {
        _errorText = 'Add a short description (at least 5 characters).';
      });
      return;
    }
    Navigator.of(context).pop(
      QuickIncidentSubmission(
        category: _category,
        severity: _severity,
        description: text,
        checkpointId: _checkpointId,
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
                    Icons.report_problem_rounded,
                    size: 26,
                    color: palette.criticalFg,
                  ),
                  const SizedBox(width: AppTokens.spaceSm),
                  Expanded(
                    child: Text(
                      'Report Incident',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<IncidentCategory>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: IncidentCategory.values
                    .map(
                      (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text('SEVERITY', style: theme.textTheme.labelMedium),
              const SizedBox(height: AppTokens.spaceSm),
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceSm,
                children: IncidentSeverity.values.map((level) {
                  final selected = _severity == level;
                  return ChoiceChip(
                    label: Text(level.label),
                    selected: selected,
                    onSelected: (_) => setState(() => _severity = level),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              DropdownButtonFormField<String?>(
                initialValue: _checkpointId,
                decoration: const InputDecoration(
                  labelText: 'Location / Checkpoint (optional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('General site area'),
                  ),
                  ...widget.checkpoints.map(
                    (cp) => DropdownMenuItem<String?>(
                      value: cp.id,
                      child: Text(
                        '${cp.code} Â· ${cp.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => _checkpointId = value),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              TextField(
                controller: _descriptionController,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'What happened?',
                  hintText: 'State location, hazard, and immediate action takenâ€¦',
                  errorText: _errorText,
                ),
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                'Photo attachment will be connected via image_picker in M4.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.send_rounded),
                label: const Text('SAVE INCIDENT REPORT'),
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
