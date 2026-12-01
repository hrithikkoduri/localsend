import 'package:localsend_app/model/persistence/receive_history_entry.dart';

/// Counts the files (not text messages) that were received on the local
/// calendar day of [now].
///
/// [ReceiveHistoryEntry.timestamp] is stored in UTC, so every timestamp is
/// converted to local time before the day is compared.
int countReceivedToday(Iterable<ReceiveHistoryEntry> entries, {DateTime? now}) {
  final today = (now ?? DateTime.now()).toLocal();
  return entries.where((entry) {
    if (entry.isMessage) {
      return false;
    }
    final local = entry.timestamp.toLocal();
    return local.year == today.year && local.month == today.month && local.day == today.day;
  }).length;
}
