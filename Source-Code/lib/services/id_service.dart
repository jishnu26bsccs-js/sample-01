import 'package:uuid/uuid.dart';

/// Generates offline-safe stable UUID v4 primary keys and immutable
/// human-readable business codes.
class IdService {
  const IdService();

  static const _uuid = Uuid();

  /// Returns a new immutable UUID v4 identifier.
  String generateId() => _uuid.v4();

  /// Returns an immutable readable code like `INC-20261224-001`.
  String generateCode(String prefix, int sequence, {DateTime? date}) {
    final dt = (date ?? DateTime.now()).toUtc();
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final seq = sequence.toString().padLeft(3, '0');
    return '$prefix-$yyyy$mm$dd-$seq';
  }
}
