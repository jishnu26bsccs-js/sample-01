import 'package:flutter/foundation.dart';

import '../models/enums.dart';

/// Platform-safe QR scanning service contract and security notice.
///
/// IMPORTANT: Static QR codes can be photographed, printed, or copied and
/// therefore are **not** proof of physical presence on their own.
class QrScannerService {
  const QrScannerService();

  static const String staticQrDisclaimer =
      'Static QR codes can be photographed or copied and do NOT guarantee '
      'physical presence. Pair with NFC tags, random inspections, or Supervisor '
      'review for higher assurance.';

  Future<CameraPermissionState> checkCameraAvailability() async {
    // Web previews may lack a webcam or camera grant; Android uses CameraX
    // via `mobile_scanner` inside the live camera widget.
    if (kIsWeb) {
      return CameraPermissionState.unavailable;
    }
    return CameraPermissionState.granted;
  }

  String permissionGuidance(CameraPermissionState state) {
    return switch (state) {
      CameraPermissionState.granted =>
        'Camera ready. Point at an authorized checkpoint QR label.',
      CameraPermissionState.denied =>
        'Camera permission was denied. Allow camera access or use authorized NFC / Manual Exception.',
      CameraPermissionState.permanentlyDenied =>
        'Camera permission is blocked in device settings. Open app settings to re-enable.',
      CameraPermissionState.unavailable =>
        'Live camera scanner is unavailable on this browser/device. Use authorized test code input below.',
    };
  }
}
