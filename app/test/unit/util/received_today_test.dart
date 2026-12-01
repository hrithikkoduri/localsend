import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/util/received_today.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:test/test.dart';

void main() {
  final now = DateTime(2026, 3, 15, 10);

  ReceiveHistoryEntry entry({required DateTime timestamp, bool isMessage = false}) {
    return ReceiveHistoryEntry(
      id: timestamp.toIso8601String(),
      fileName: isMessage ? 'hello' : 'photo.jpg',
      fileType: FileType.image,
      path: '/tmp/photo.jpg',
      savedToGallery: false,
      isMessage: isMessage,
      fileSize: 1024,
      senderAlias: 'sender',
      timestamp: timestamp,
    );
  }

  group('countReceivedToday', () {
    test('empty list yields 0', () {
      expect(countReceivedToday(const [], now: now), 0);
    });

    test('counts entries of the current local day', () {
      final entries = [
        entry(timestamp: DateTime(2026, 3, 15, 0, 0, 1)),
        entry(timestamp: DateTime(2026, 3, 15, 23, 59, 59)),
      ];
      expect(countReceivedToday(entries, now: now), 2);
    });

    test('excludes yesterday and tomorrow', () {
      final entries = [
        entry(timestamp: DateTime(2026, 3, 14, 23, 59, 59)),
        entry(timestamp: DateTime(2026, 3, 15, 12)),
        entry(timestamp: DateTime(2026, 3, 16, 0, 0, 0)),
      ];
      expect(countReceivedToday(entries, now: now), 1);
    });

    test('excludes text messages', () {
      final entries = [
        entry(timestamp: DateTime(2026, 3, 15, 9)),
        entry(timestamp: DateTime(2026, 3, 15, 10), isMessage: true),
      ];
      expect(countReceivedToday(entries, now: now), 1);
    });

    test('a UTC timestamp is counted by its local day, not its UTC day', () {
      final utc = DateTime.utc(2026, 3, 15, 23, 30);
      final local = utc.toLocal();

      // The local calendar day of that instant always counts it.
      expect(countReceivedToday([entry(timestamp: utc)], now: DateTime(local.year, local.month, local.day, 12)), 1);

      // A different local calendar day does not count it, even if it matches the UTC day.
      final utcDay = DateTime(utc.year, utc.month, utc.day, 12);
      final utcDayIsLocalDay = utcDay.year == local.year && utcDay.month == local.month && utcDay.day == local.day;
      expect(countReceivedToday([entry(timestamp: utc)], now: utcDay), utcDayIsLocalDay ? 1 : 0);
    });
  });
}
