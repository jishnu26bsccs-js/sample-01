import 'package:material_ui/material_ui.dart';

import '../models/enums.dart';
import '../services/nfc_service.dart';
import '../services/qr_scanner_service.dart';
import '../state/patrol_operations_controller.dart';
import '../theme/app_tokens.dart';
import '../widgets/accessible_action_button.dart';
import '../widgets/scan_feedback_banner.dart';
import '../widgets/status_badge.dart';

/// Dedicated QR & NFC checkpoint scanning screen with camera/NFC permission &
/// hardware checks, static-QR security notice, QR fallback, duplicate/inactive
/// rejection, and UTC + local timestamp / clock-anomaly feedback.
class ScanCheckpointScreen extends StatefulWidget {
  const ScanCheckpointScreen({
    super.key,
    required this.controller,
  });

  final PatrolOperationsController controller;

  @override
  State<ScanCheckpointScreen> createState() => _ScanCheckpointScreenState();
}

class _ScanCheckpointScreenState extends State<ScanCheckpointScreen> {
  final QrScannerService _qrService = const QrScannerService();
  final NfcService _nfcService = const NfcService();
  final TextEditingController _codeController = TextEditingController();

  CameraPermissionState _cameraState = CameraPermissionState.unavailable;
  NfcAvailability _nfcAvailability = NfcAvailability.unsupportedHardware;
  bool _simulateClockAnomaly = false;

  @override
  void initState() {
    super.initState();
    _probeHardware();
  }

  Future<void> _probeHardware() async {
    final cam = await _qrService.checkCameraAvailability();
    final nfc = await _nfcService.checkAvailability();
    if (!mounted) return;
    setState(() {
      _cameraState = cam;
      _nfcAvailability = nfc;
    });
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submitScan(String rawValue, ScanMethod method) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) return;

    final round = widget.controller.activeGuardRound;
    final simulatedTime = _simulateClockAnomaly
        ? DateTime.now().subtract(const Duration(hours: 2))
        : DateTime.now();

    widget.controller.submitScan(
      rawIdentifier: trimmed,
      method: method,
      round: round,
      simulatedDeviceTime: simulatedTime,
    );
    _codeController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final palette = context.statusColors;
        final round = widget.controller.activeGuardRound;
        final siteCps = widget.controller.checkpointsForSite(round.siteId);
        final lastOutcome = widget.controller.lastScanOutcome;

        return Scaffold(
          appBar: AppBar(
            title: Text('Scan Checkpoint Â· ${round.code}'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              children: [
                if (lastOutcome != null) ...[
                  ScanFeedbackBanner(outcome: lastOutcome),
                  const SizedBox(height: AppTokens.spaceLg),
                ],
                // QR Camera Scanner Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.qr_code_scanner_rounded, size: 26),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: Text(
                                'QR Checkpoint Scan',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(
                              label: _cameraState.label,
                              tone: _cameraState == CameraPermissionState.granted
                                  ? StatusTone.scanned
                                  : StatusTone.warning,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Text(
                          _qrService.permissionGuidance(_cameraState),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        Container(
                          padding: const EdgeInsets.all(AppTokens.spaceMd),
                          decoration: BoxDecoration(
                            color: palette.warningBg,
                            borderRadius:
                                BorderRadius.circular(AppTokens.radiusSm),
                            border: Border.all(
                              color: palette.warningBorder,
                              width: AppTokens.borderWidth,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.security_rounded,
                                color: palette.warningFg,
                                size: 20,
                              ),
                              const SizedBox(width: AppTokens.spaceSm),
                              Expanded(
                                child: Text(
                                  QrScannerService.staticQrDisclaimer,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: palette.warningFg,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        TextField(
                          controller: _codeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Authorized Checkpoint Code / QR Payload',
                            hintText: 'e.g. QR:SITE-NORTH:CP-N-03',
                          ),
                          onSubmitted: (val) => _submitScan(val, ScanMethod.qr),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        FilledButton.icon(
                          onPressed: () =>
                              _submitScan(_codeController.text, ScanMethod.qr),
                          icon: const Icon(Icons.qr_code_2_rounded),
                          label: const Text('VALIDATE & RECORD QR SCAN'),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Wrap(
                          spacing: AppTokens.spaceSm,
                          runSpacing: AppTokens.spaceSm,
                          children: [
                            for (final cp in siteCps.take(4))
                              ActionChip(
                                avatar: const Icon(Icons.qr_code_2, size: 16),
                                label: Text(cp.code),
                                onPressed: () => _submitScan(
                                  cp.qrPayload ?? cp.code,
                                  ScanMethod.qr,
                                ),
                              ),
                            ActionChip(
                              avatar: const Icon(Icons.block, size: 16),
                              label: const Text('Test Unknown'),
                              onPressed: () => _submitScan(
                                'QR:UNAUTHORIZED-999',
                                ScanMethod.qr,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                // NFC Optional Reader Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.nfc_rounded, size: 26),
                            const SizedBox(width: AppTokens.spaceSm),
                            Expanded(
                              child: Text(
                                'Optional NFC Tag Scan',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(
                              label: _nfcAvailability.label,
                              tone: _nfcAvailability == NfcAvailability.ready
                                  ? StatusTone.scanned
                                  : StatusTone.neutral,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        Text(
                          _nfcService.statusGuidance(_nfcAvailability),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          NfcService.authorizedTagNotice,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceMd),
                        AccessibleActionButton(
                          label: 'Test Authorized NFC Tag (Demo)',
                          subtitle: siteCps.isNotEmpty
                              ? siteCps.first.nfcTagUid ?? 'No tag registered'
                              : 'No checkpoints',
                          icon: Icons.contactless_rounded,
                          onPressed: siteCps.length >= 3
                              ? () => _submitScan(
                                    siteCps[2].nfcTagUid ?? siteCps[2].code,
                                    ScanMethod.nfc,
                                  )
                              : null,
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        AccessibleActionButton(
                          label: 'Use QR Fallback',
                          subtitle: 'Stay on QR code input if NFC is unavailable',
                          icon: Icons.qr_code_scanner_rounded,
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'QR fallback active â€” enter or scan an authorized QR code above.',
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceLg),
                // Demo Clock-Anomaly Inspector
                SwitchListTile(
                  value: _simulateClockAnomaly,
                  title: const Text('Demo: Simulate Backward Clock Change'),
                  subtitle: const Text(
                    'Verifies suspicious timestamps are flagged for review rather than silently edited.',
                  ),
                  onChanged: (val) =>
                      setState(() => _simulateClockAnomaly = val),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
