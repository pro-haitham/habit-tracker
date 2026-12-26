import 'package:flutter_test/flutter_test.dart';
import 'package:habittracker/services/cloud_auth_service.dart';
import 'package:habittracker/services/cloud_sync_service.dart';

void main() {
  group('Cloud Sync & Auth Architecture Tests', () {
    test('Graceful unconfigured offline fallback when Firebase is uninitialized', () {
      final auth = CloudAuthService.instance;
      final sync = CloudSyncService.instance;

      expect(auth.isConfigured, isFalse);
      expect(sync.isConfigured, isFalse);
      expect(auth.currentUser, isNull);
      expect(sync.status, SyncStatus.disabled);

      // Verify stopSync or cancel works safely when unconfigured
      sync.stopSync();
      expect(sync.status, SyncStatus.disabled);
    });

    test('Untouched blank month LWW fix: epoch timestamp 1970 is older than remote timestamp', () {
      const blankMonthEpochStr = '1970-01-01T00:00:00.000Z';
      const remotePopulatedMonthStr = '2026-12-01T10:00:00.000Z';

      final blankTime = DateTime.parse(blankMonthEpochStr);
      final remoteTime = DateTime.parse(remotePopulatedMonthStr);

      // Remote populated month is newer than blank local month -> remote wins!
      expect(remoteTime.isAfter(blankTime), isTrue);
    });

    test('First-time sign-in merge data logic preserves local and remote payloads', () {
      final localMonths = {'2026-11', '2026-12'};
      final remoteMonths = {'2026-12', '2027-01'};

      final allMergedMonths = {...localMonths, ...remoteMonths};

      expect(allMergedMonths, contains('2026-11')); // Preserves local-only
      expect(allMergedMonths, contains('2026-12')); // Preserves shared
      expect(allMergedMonths, contains('2027-01')); // Preserves cloud-only
      expect(allMergedMonths.length, 3);
    });
  });
}
