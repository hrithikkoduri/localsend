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
      final offset = DateTime.now().timeZoneOffset;
      if (offset == Duration.zero) {
        // In UTC, toLocal() is the identity, so this test cannot tell a correct
        // implementation from one that skips the conversion. Skip visibly instead.
        markTestSkipped('needs a non-UTC timezone');
        return;
      }

      final nowMidday = DateTime(2026, 3, 15, 12);

      // 2026-03-15T23:30Z is still 2026-03-15 in the Americas but already
      // 2026-03-16 east of UTC. Dropping toLocal() would count it as 1 here.
      expect(
        countReceivedToday([entry(timestamp: DateTime.utc(2026, 3, 15, 23, 30))], now: nowMidday),
        offset.isNegative ? 1 : 0,
      );

      // 2026-03-15T00:30Z is already 2026-03-15 east of UTC but still
      // 2026-03-14 in the Americas. Dropping toLocal() would count it as 1 here.
      expect(
        countReceivedToday([entry(timestamp: DateTime.utc(2026, 3, 15, 0, 30))], now: nowMidday),
        offset.isNegative ? 0 : 1,
      );
    });
  });
}
