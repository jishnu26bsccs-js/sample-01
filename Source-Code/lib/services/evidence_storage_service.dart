import 'package:flutter/foundation.dart';

import 'id_service.dart';

class EvidenceDraft {
  const EvidenceDraft({
    required this.id,
    required this.label,
    required this.privateStoragePath,
    required this.capturedAtUtc,
    this.isSimulatedPreview = false,
  });

  final String id;
  final String label;
  final String privateStoragePath;
  final DateTime capturedAtUtc;
  final bool isSimulatedPreview;
}

/// Manages private incident photo evidence storage.
/// Requests camera permission **only when the user initiates capture**, and
/// keeps files inside private app storage rather than public gallery folders.
class EvidenceStorageService {
  const EvidenceStorageService({this.idService = const IdService()});

  final IdService idService;

  /// Generates a private app-scoped path for an incident photo.
  /// On Android production builds, pair with `getApplicationDocumentsDirectory()`
  /// from `path_provider` and `ImagePicker().pickImage(source: ImageSource.camera)`.
  String buildPrivateEvidencePath(String incidentCode) {
    final id = idService.generateId();
    if (kIsWeb) {
      return 'private://web-session/evidence/${incidentCode}_$id.jpg';
    }
    return 'app_docs/private_evidence/${incidentCode}_$id.jpg';
  }

  EvidenceDraft createSimulatedEvidence(String incidentCode) {
    final now = DateTime.now().toUtc();
    return EvidenceDraft(
      id: idService.generateId(),
      label: 'Evidence_$incidentCode.jpg',
      privateStoragePath: buildPrivateEvidencePath(incidentCode),
      capturedAtUtc: now,
      isSimulatedPreview: true,
    );
  }

  Future<void> deleteEvidence(EvidenceDraft draft) async {
    // On Android native builds, unlink the file at draft.privateStoragePath
    // inside private app documents storage. No public gallery copy is created.
    return;
  }
}
