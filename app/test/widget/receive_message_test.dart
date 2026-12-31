import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/model/state/server/server_state.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/provider/network/server/controller/receive_controller.dart';
import 'package:localsend_app/provider/network/server/server_utils.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/device_info_result.dart';
import 'package:localsend_isolates/rust/api/model.dart' show FileDto, ProtocolType;
import 'package:localsend_isolates/rust/api/server.dart' show RegisterDtoV2;
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

import '../mocks.mocks.dart';

class _SyncState extends Fake implements SyncState {}

class _Settings extends Fake implements SettingsState {
  @override
  ColorMode get colorMode => ColorMode.system;

  @override
  DeviceType? get deviceType => null;

  @override
  String? get deviceModel => null;

  @override
  String? get destination => '/tmp';

  @override
  bool get saveToGallery => false;

  @override
  bool get quickSave => false;

  @override
  bool get quickSaveFromFavorites => false;
}

class _TestSettingsService extends SettingsService {
  _TestSettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

void main() {
  for (final fingerprint in ['sender', null]) {
    testWidgets('A text is answered while it is still displayed (fingerprint: $fingerprint)', (tester) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => '/tmp',
      );
      final persistence = MockPersistenceService();
      when(persistence.getFavorites()).thenReturn([]);
      when(persistence.getReceiveHistory()).thenReturn([]);
      when(persistence.isSaveToHistory()).thenReturn(false);

      int decisions = 0;
      final container = RefenaContainer(
        overrides: [
          persistenceProvider.overrideWithValue(persistence),
          settingsProvider.overrideWithNotifier((_) => _TestSettingsService(persistence)),
          deviceRawInfoProvider.overrideWithValue(
            DeviceInfoResult(deviceType: DeviceType.mobile, deviceModel: 'Test', androidSdkInt: 36),
          ),
          parentIsolateProvider.overrideWithReducer(
            notifier: (_) => IsolateController(initialState: ParentIsolateState.initial(_SyncState())),
            reducer: {
              IsolateHttpServerPrepareUploadDecisionAction: (state) {
                decisions++;
                return state;
              },
            },
          ),
        ],
      );
      await tester.pumpWidget(
        RefenaScope.withContainer(
          container: container,
          child: MaterialApp(navigatorKey: Routerino.navigatorKey, home: const Text('home')),
        ),
      );

      ServerState? state = const ServerState(alias: 'Me', port: 53317, https: true, session: null, web: null);
      final controller = ReceiveController(
        ServerUtils(
          refFunc: () => container,
          getState: () => state!,
          getStateOrNull: () => state,
          setState: (builder) => state = builder(state),
        ),
      );

      await tester.runAsync(
        () => controller.onPrepareUpload(
          HttpServerPrepareUploadEvent(
            sessionId: 'session',
            ip: '192.168.1.2',
            info: const RegisterDtoV2(
              alias: 'PC',
              version: '2.1',
              fingerprint: 'claimed',
              port: 53317,
              protocol: ProtocolType.https,
              download: false,
            ),
            senderFingerprint: fingerprint,
            files: {
              'a': FileDto(id: 'a', fileName: 'a.txt', size: BigInt.from(5), fileType: 'text/plain', preview: 'Hello'),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(decisions, 1);
      expect(state!.session, isNull);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('PC'), findsOneWidget);
      expect(find.text(t.general.accept), findsOneWidget);
      expect(find.text(t.general.reply), fingerprint == null ? findsNothing : findsOneWidget);
    });
  }
}
