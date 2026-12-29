enum GuardRole {
  guard('Guard'),
  supervisor('Supervisor');

  const GuardRole(this.label);
  final String label;
}

enum PatrolRoundStatus {
  assigned('Assigned'),
  inProgress('In Progress'),
  submitted('Submitted'),
  submittedMissed('Submitted – Missed'),
  reviewed('Reviewed'),
  cancelled('Cancelled'),
  closed('Closed');

  const PatrolRoundStatus(this.label);
  final String label;
}

enum ScanMethod {
  qr('QR Code'),
  nfc('NFC Tag'),
  manual('Manual Exception');

  const ScanMethod(this.label);
  final String label;
}

enum ScanStatus {
  scanned('Scanned'),
  skipped('Skipped'),
  invalidTag('Invalid Tag');

  const ScanStatus(this.label);
  final String label;
}

enum IncidentCategory {
  unlockedDoor('Unlocked Door'),
  hazard('Safety Hazard'),
  intrusion('Intrusion'),
  equipmentFault('Equipment Fault'),
  maintenance('Maintenance'),
  other('Other');

  const IncidentCategory(this.label);
  final String label;
}

enum IncidentSeverity {
  low('Low'),
  medium('Medium'),
  high('High'),
  critical('Critical');

  const IncidentSeverity(this.label);
  final String label;
}

enum IncidentStatus {
  open('Open'),
  acknowledged('Acknowledged'),
  resolved('Resolved'),
  closed('Closed');

  const IncidentStatus(this.label);
  final String label;
}

enum AlertType {
  missedCheckpoint('Missed Checkpoint'),
  overdueRound('Overdue Round'),
  criticalIncident('Critical Incident'),
  invalidScan('Invalid Scan'),
  assignment('Patrol Assignment');

  const AlertType(this.label);
  final String label;
}

enum AlertSeverity {
  info('Info'),
  warning('Warning'),
  critical('Critical');

  const AlertSeverity(this.label);
  final String label;
}

enum AlertStatus {
  unread('Unread'),
  acknowledged('Acknowledged'),
  resolved('Resolved'),
  dismissed('Dismissed');

  const AlertStatus(this.label);
  final String label;
}

enum ReviewDisposition {
  verified('Verified'),
  excused('Excused'),
  followUpRequired('Follow-Up Required'),
  reassigned('Reassigned');

  const ReviewDisposition(this.label);
  final String label;
}

enum ManualExceptionReason {
  damagedTag('Damaged Tag'),
  unreadableQr('Unreadable QR Code'),
  nfcFailure('NFC Read Failure'),
  areaObstructed('Area Obstructed'),
  safetyHazard('Active Safety Hazard'),
  other('Other Authorized Reason');

  const ManualExceptionReason(this.label);
  final String label;
}

enum ConnectivityStatus {
  offline('Offline'),
  syncPending('Sync Pending'),
  online('Online');

  const ConnectivityStatus(this.label);
  final String label;
}

enum DataFreshness {
  current('Current'),
  stale('Stale'),
  demo('Demo Data');

  const DataFreshness(this.label);
  final String label;
}

enum SyncState {
  localPending('Pending Sync'),
  synced('Synced'),
  syncFailed('Sync Failed'),
  flaggedForReview('Flagged for Review');

  const SyncState(this.label);
  final String label;
}

enum CheckpointClassification {
  pending('Pending'),
  onTime('On-Time'),
  late('Late'),
  missed('Missed'),
  approvedException('Approved Exception');

  const CheckpointClassification(this.label);
  final String label;
}

enum AlertDeliveryChannel {
  localReminder('Local Reminder'),
  remoteRealtime('Remote Real-Time');

  const AlertDeliveryChannel(this.label);
  final String label;
}

enum NfcAvailability {
  ready('NFC Ready'),
  disabled('NFC Disabled'),
  unsupportedHardware('NFC Unsupported'),
  permissionDenied('NFC Permission Denied');

  const NfcAvailability(this.label);
  final String label;
}

enum CameraPermissionState {
  granted('Camera Ready'),
  denied('Permission Denied'),
  permanentlyDenied('Blocked in Settings'),
  unavailable('Camera Unavailable');

  const CameraPermissionState(this.label);
  final String label;
}
