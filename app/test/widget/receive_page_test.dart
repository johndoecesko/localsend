import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/model/state/settings_state.dart';
import 'package:localsend_app/pages/receive_page.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_app/provider/selection/selected_receiving_files_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/dto/file_dto.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/model/session_status.dart';
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

import '../mocks.mocks.dart';

class _Settings extends Fake implements SettingsState {
  @override
  ColorMode get colorMode => ColorMode.system;
}

class _TestSettingsService extends SettingsService {
  _TestSettingsService(super.persistence);

  @override
  SettingsState init() => _Settings();
}

class _TestSelection extends SelectedReceivingFilesNotifier {
  final Map<String, String> files;

  _TestSelection(this.files);

  @override
  Map<String, String> init() => files;
}

const _file = FileDto(
  id: 'file-id',
  fileName: 'hello.txt',
  size: 25,
  fileType: FileType.text,
  hash: null,
  preview: null,
  metadata: null,
);

const _sender = Device(
  signalingId: null,
  ip: '192.168.1.2',
  version: '2.2',
  port: 53317,
  https: true,
  fingerprint: 'sender',
  alias: 'CLI Test',
  deviceModel: 'CLI',
  deviceType: DeviceType.headless,
  download: false,
  channels: [],
);

void main() {
  late int accepted;
  late int declined;

  setUp(() {
    accepted = 0;
    declined = 0;
  });

  Future<void> pumpReceivePage(WidgetTester tester, {bool fileSelected = true}) async {
    final persistence = MockPersistenceService();
    when(persistence.getFavorites()).thenReturn([]);

    await tester.pumpWidget(
      RefenaScope(
        overrides: [
          persistenceProvider.overrideWithValue(persistence),
          settingsProvider.overrideWithNotifier((_) => _TestSettingsService(persistence)),
          selectedReceivingFilesProvider.overrideWithNotifier((_) => _TestSelection(fileSelected ? {_file.id: _file.fileName} : {})),
        ],
        child: MaterialApp(
          home: ReceivePage(
            ViewProvider(
              (_) => ReceivePageVm(
                status: SessionStatus.waiting,
                sender: _sender,
                showSenderInfo: true,
                files: const [_file],
                message: null,
                onAccept: () => accepted++,
                onDecline: () => declined++,
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // A TV sends these as Android key events: the D-pad center (OK) key arrives as select.
  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key, platform: 'android');
    await tester.pumpAndSettle();
  }

  FocusNode buttonFocus(WidgetTester tester, String label) => Focus.of(tester.element(find.text(label)));

  for (final key in [LogicalKeyboardKey.select, LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter]) {
    testWidgets('${key.keyLabel} accepts while no button is focused', (tester) async {
      await pumpReceivePage(tester);
      expect(buttonFocus(tester, t.general.accept).hasPrimaryFocus, isFalse);
      expect(buttonFocus(tester, t.general.decline).hasPrimaryFocus, isFalse);

      await press(tester, key);
      expect(accepted, 1);
      expect(declined, 0);
    });
  }

  testWidgets('Escape declines', (tester) async {
    await pumpReceivePage(tester);
    await press(tester, LogicalKeyboardKey.escape);
    expect(declined, 1);
    expect(accepted, 0);
  });

  testWidgets('D-pad reaches the buttons and OK presses the focused one', (tester) async {
    await pumpReceivePage(tester);

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(buttonFocus(tester, t.general.decline).hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(buttonFocus(tester, t.general.accept).hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.select);
    expect(accepted, 1);
    expect(declined, 0);
  });

  testWidgets('OK on a focused Decline declines instead of accepting', (tester) async {
    await pumpReceivePage(tester);

    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(buttonFocus(tester, t.general.decline).hasPrimaryFocus, isTrue);

    await press(tester, LogicalKeyboardKey.select);
    expect(declined, 1);
    expect(accepted, 0);
  });

  testWidgets('without a selected file, OK does not accept', (tester) async {
    await pumpReceivePage(tester, fileSelected: false);

    await press(tester, LogicalKeyboardKey.select);
    expect(accepted, 0);
  });

  Future<List<String>> pumpMessagePage(WidgetTester tester, {bool canReply = true, bool fromHistory = false}) async {
    final persistence = MockPersistenceService();
    when(persistence.getFavorites()).thenReturn([]);
    final replies = <String>[];

    await tester.pumpWidget(
      RefenaScope(
        overrides: [
          persistenceProvider.overrideWithValue(persistence),
          settingsProvider.overrideWithNotifier((_) => _TestSettingsService(persistence)),
        ],
        child: MaterialApp(
          navigatorKey: Routerino.navigatorKey,
          home: const Text('home'),
        ),
      ),
    );
    Routerino.context
        .pushImmediately(
          () => ReceivePage(
            ViewProvider(
              (_) => ReceivePageVm(
                status: SessionStatus.waiting,
                sender: _sender,
                showSenderInfo: true,
                files: const [_file],
                message: 'Hello',
                onAccept: () => accepted++,
                onDecline: () {},
                onClose: () {},
                onReply: canReply ? replies.add : null,
                fromHistory: fromHistory,
              ),
            ),
          ),
        )
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsOneWidget);
    return replies;
  }

  testWidgets('Accept closes a message', (tester) async {
    await pumpMessagePage(tester);
    await tester.tap(find.text(t.general.accept));
    await tester.pumpAndSettle();
    expect(accepted, 1);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('Reply sends the typed text and closes the message', (tester) async {
    final replies = await pumpMessagePage(tester);
    await tester.tap(find.text(t.general.reply));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Hi back');
    await tester.tap(find.text(t.general.confirm));
    await tester.pumpAndSettle();
    expect(replies, ['Hi back']);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('Canceling or leaving the reply empty keeps the message open', (tester) async {
    final replies = await pumpMessagePage(tester);
    for (final button in [t.general.cancel, t.general.confirm]) {
      await tester.tap(find.text(t.general.reply));
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(replies, isEmpty);
      expect(find.text('Hello'), findsOneWidget);
    }
  });

  testWidgets('A sender without a server cannot be replied to', (tester) async {
    await pumpMessagePage(tester, canReply: false);
    expect(find.text(t.general.reply), findsNothing);
    expect(find.text(t.general.accept), findsOneWidget);
  });

  testWidgets('A message from the history can only be closed', (tester) async {
    await pumpMessagePage(tester, canReply: false, fromHistory: true);
    expect(find.text(t.general.accept), findsNothing);
    await tester.tap(find.text(t.general.close));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
