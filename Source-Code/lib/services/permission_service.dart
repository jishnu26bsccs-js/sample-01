import '../models/enums.dart';
import '../models/guard.dart';

/// Explicit role-based permission checks enforced across both state actions
/// and UI screens.
///
/// NOTE: Prototype uses Demo Mode role switching; production deployments must
/// enforce these same permissions on an authenticated backend.
abstract final class PermissionService {
  static bool canViewSupervisorDashboard(Guard user) =>
      user.isActive && user.role == GuardRole.supervisor;

  static bool canEditCheckpoints(Guard user) =>
      user.isActive && user.role == GuardRole.supervisor;

  static bool canEditSchedules(Guard user) =>
      user.isActive && user.role == GuardRole.supervisor;

  static bool canAssignPatrols(Guard user) =>
      user.isActive && user.role == GuardRole.supervisor;

  static bool canReviewMissedCheckpoints(Guard user) =>
      user.isActive && user.role == GuardRole.supervisor;

  static bool canRecordGuardScan(Guard user) =>
      user.isActive && user.role == GuardRole.guard;

  static String denialMessage({
    required String action,
    required GuardRole requiredRole,
    required Guard user,
  }) {
    return '${user.fullName} (${user.role.label}) cannot $action. '
        'Switch to an authorized ${requiredRole.label} account.';
  }
}
