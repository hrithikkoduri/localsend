import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/model/persistence/receive_history_entry.dart';
import 'package:localsend_app/model/send_mode.dart';
import 'package:localsend_app/model/state/network_state.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/pages/tabs/receive_tab.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';

import '../mocks.mocks.dart';

/// The generated `MockPersistenceService` is stale: it lacks stubs for several
/// getters (e.g. `getAlwaysOnTop`), and mockito returns null for those, which
/// breaks `SettingsService.init`. A subclass returns a plain state instead.
class _TestSettings extends SettingsService {
  final SettingsState _initial;

  _TestSettings(this._initial) : super(MockPersistenceService());

  @override
  SettingsState init() => _initial;
}

class _TestLocalIp extends LocalIpService {
  _TestLocalIp(super.settingsService);

  @override
  NetworkState init() => const NetworkState(localIps: [], initialized: false);

  @override
  BaseReduxAction<ReduxNotifier<NetworkState>, NetworkState, dynamic>? get initialAction => null;
}

SettingsState _settings({required bool saveToHistory}) {
  return SettingsState(
    showToken: '',
    alias: 'test-device',
    theme: ThemeMode.system,
    colorMode: ColorMode.system,
    customColor: const Color(0xFF6750A4),
    locale: null,
    port: 53317,
    networkWhitelist: null,
    networkBlacklist: null,
    multicastGroup: '224.0.0.167',
    destination: null,
    saveToGallery: false,
    saveToHistory: saveToHistory,
    quickSave: false,
    quickSaveFromFavorites: false,
    receivePin: null,
    autoFinish: false,
    minimizeToTray: false,
    https: false,
    sendMode: SendMode.single,
    saveWindowPlacement: false,
    alwaysOnTop: false,
    // `animationProvider` assigns `timeDilation` during build; leaving it at the
    // default 1.0 keeps the framework's invariant check happy.
    enableAnimations: true,
    deviceType: DeviceType.mobile,
    deviceModel: null,
    shareViaLinkAutoAccept: false,
    receiveViaLinkAutoAccept: false,
    createChecksums: false,
    verifyChecksums: false,
    discoveryTimeout: 500,
    advancedSettings: false,
  );
}

ReceiveHistoryEntry _entry({required int index, required bool isMessage}) {
  return ReceiveHistoryEntry(
    id: 'entry-$index',
    fileName: isMessage ? 'message $index' : 'file-$index.jpg',
    fileType: isMessage ? FileType.text : FileType.image,
    path: '/tmp/entry-$index',
    savedToGallery: false,
    isMessage: isMessage,
    fileSize: 1024,
    senderAlias: 'sender',
    timestamp: DateTime.now().toUtc(),
  );
}

void main() {
  late MockPersistenceService persistence;

  setUp(() {
    persistence = MockPersistenceService();
  });

  Future<void> pumpReceiveTab(WidgetTester tester, {required bool saveToHistory}) async {
    await tester.pumpWidget(
      RefenaScope(
        overrides: [
          persistenceProvider.overrideWithValue(persistence),
          settingsProvider.overrideWithNotifier((_) => _TestSettings(_settings(saveToHistory: saveToHistory))),
          localIpProvider.overrideWithNotifier((ref) => _TestLocalIp(ref.notifier(settingsProvider))),
        ],
        child: const MaterialApp(home: Scaffold(body: ReceiveTab())),
      ),
    );
    // RotatingWidget and InitialFadeTransition use sleepAsync, so settle by hand.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  // RotatingWidget loops forever; unmount and advance the clock so it stops.
  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('three files received today are reported as three', (tester) async {
    when(persistence.getReceiveHistory()).thenReturn([
      _entry(index: 1, isMessage: false),
      _entry(index: 2, isMessage: false),
      _entry(index: 3, isMessage: false),
      _entry(index: 4, isMessage: true),
    ]);

    await pumpReceiveTab(tester, saveToHistory: true);

    expect(tester.takeException(), isNull);
    expect(find.text('3 files received today'), findsOneWidget);

    await unmount(tester);
  });

  testWidgets('no received-today line when history saving is off', (tester) async {
    when(persistence.getReceiveHistory()).thenReturn([
      _entry(index: 1, isMessage: false),
      _entry(index: 2, isMessage: false),
      _entry(index: 3, isMessage: false),
    ]);

    await pumpReceiveTab(tester, saveToHistory: false);

    expect(tester.takeException(), isNull);
    expect(find.textContaining('received today'), findsNothing);

    await unmount(tester);
  });

  testWidgets('an empty history renders the zero string', (tester) async {
    when(persistence.getReceiveHistory()).thenReturn(const []);

    await pumpReceiveTab(tester, saveToHistory: true);

    expect(tester.takeException(), isNull);
    expect(find.text(t.receiveTab.receivedToday(count: 0)), findsOneWidget);

    await unmount(tester);
  });
}
