import 'package:flutter/foundation.dart';

import '../models/checkpoint.dart';
import '../models/enums.dart';

class NfcReadResult {
  const NfcReadResult({
    required this.availability,
    this.tagUid,
    required this.message,
  });

  final NfcAvailability availability;
  final String? tagUid;
  final String message;

  bool get hasTag => tagUid != null && tagUid!.isNotEmpty;
}

/// Optional NFC reader wrapper for registered authorized site or test tags on
/// compatible Android hardware. Always retains QR fallback.
class NfcService {
  const NfcService();

  static const String authorizedTagNotice =
      'Use only authorized site tags or approved test tags. NFC is unavailable '
      'in web browsers — QR scanning remains available as fallback.';

  Future<NfcAvailability> checkAvailability() async {
    if (kIsWeb) {
      return NfcAvailability.unsupportedHardware;
    }
    // On Android devices with `nfc_manager`, call NfcManager.instance.isAvailable()
    // once the Flutter SDK and Android build environment are installed.
    return NfcAvailability.disabled;
  }

  String statusGuidance(NfcAvailability availability) {
    return switch (availability) {
      NfcAvailability.ready =>
        'Hold the back of the device near an authorized checkpoint NFC tag.',
      NfcAvailability.disabled =>
        'NFC is turned off on this device. Enable NFC in Settings or use QR fallback.',
      NfcAvailability.unsupportedHardware =>
        'This device/browser does not support NFC hardware. Use QR scanning instead.',
      NfcAvailability.permissionDenied =>
        'NFC permission was denied. Retain QR fallback for this round.',
    };
  }

  bool isRegisteredTag({
    required String rawUid,
    required List<Checkpoint> checkpoints,
  }) {
    final norm = rawUid.trim().toLowerCase();
    return checkpoints.any(
      (cp) => cp.isActive && cp.nfcTagUid?.trim().toLowerCase() == norm,
    );
  }
}
