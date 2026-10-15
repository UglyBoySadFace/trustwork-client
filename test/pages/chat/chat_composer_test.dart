import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/pages/chat/attach_tray.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat/chat_input_row.dart';
import 'package:fluffychat/pages/chat/send_location_dialog.dart';
import 'package:fluffychat/pages/chat/start_poll_bottom_sheet.dart';
import 'package:fluffychat/widgets/trustwork/basic_button.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import '../../design_goldens/chat_verified_goldens.dart';
import '../../utils/trustwork_test_helpers.dart';

ChatController _controller(WidgetTester tester) =>
    tester.state<ChatController>(find.byType(ChatPageWithRoom));

List<TwIconData> _icons(WidgetTester tester) =>
    tester.widgetList<TwIcon>(find.byType(TwIcon)).map((w) => w.icon).toList();

TwIcon _plus(WidgetTester tester) => tester
    .widgetList<TwIcon>(find.byType(TwIcon))
    .firstWhere((w) => w.icon == TwIcons.add);

List<String> _pills(WidgetTester tester) => tester
    .widgetList<BasicButton>(find.byType(BasicButton))
    .map((b) => b.label)
    .toList();

Future<void> _tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await settleChatPage(tester);
}

/// The CHAT_verified composer and attach tray (plan 20) in the real
/// [ChatPageWithRoom].
void main() {
  late Client client;

  setUpAll(() async {
    client = await prepareChatVerifiedClient();
  });

  setUp(() {
    mockSecureStorage();
    ChatInputRow.debugIsMobile = true;
  });
  tearDown(() => ChatInputRow.debugIsMobile = null);

  testWidgets('idle: + · field without hint · camera · microphone', (
    tester,
  ) async {
    await pumpChatVerifiedPage(tester, client);
    final tokens = TrustworkTokens.of(tester.element(find.byType(TextField)));

    final icons = _icons(tester);
    expect(
      icons,
      containsAll([TwIcons.add, TwIcons.camera, TwIcons.microphone]),
    );
    expect(icons, isNot(contains(TwIcons.sendArrow)));
    expect(_plus(tester).color, tokens.neutralLight);
    expect(find.byTooltip('Send'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).decoration!.hintText,
      isNull,
    );
    // The tray is closed.
    expect(find.byType(BasicButton), findsNothing);
    expect(tester.getSize(find.byType(AttachTray)).height, 0);

    await disposeChatPage(tester);
  });

  testWidgets('WhatsApp-sized: 48dp field, 16sp text, 48dp targets', (
    tester,
  ) async {
    await pumpChatVerifiedPage(tester, client);

    final field = find.ancestor(
      of: find.byType(TextField),
      matching: find.byType(DecoratedBox),
    );
    expect(tester.getSize(field.first).height, ChatInputRow.fieldMinHeight);
    expect(
      tester.widget<TextField>(find.byType(TextField)).style?.fontSize,
      16,
    );
    for (final tooltip in ['Attach', 'Camera', 'Emojis', 'Voice message']) {
      final size = tester.getSize(
        find
            .ancestor(
              of: find.byTooltip(tooltip),
              matching: find.byType(IconButton),
            )
            .first,
      );
      expect(size.width, greaterThanOrEqualTo(48), reason: tooltip);
      expect(size.height, greaterThanOrEqualTo(48), reason: tooltip);
    }
    final glyphs = tester
        .widgetList<TwIcon>(find.byType(TwIcon))
        .where((w) => [TwIcons.add, TwIcons.camera].contains(w.icon));
    expect(glyphs.map((w) => w.size).toSet(), {24});

    await disposeChatPage(tester);
  });

  testWidgets('+ toggles the tray, closing the keyboard and emoji picker', (
    tester,
  ) async {
    await pumpChatVerifiedPage(tester, client);
    final tokens = TrustworkTokens.of(tester.element(find.byType(TextField)));
    final controller = _controller(tester);

    await _tapAndSettle(tester, find.byTooltip('Emojis'));
    expect(controller.showEmojiPicker, isTrue);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(controller.showAttachTray, isTrue);
    expect(controller.showEmojiPicker, isFalse);
    expect(controller.inputFocus.hasFocus, isFalse);
    expect(_plus(tester).color, tokens.accept);
    expect(_pills(tester), [
      'Send a picture',
      'Share location',
      'Start a poll',
      'Send a video',
      'Send a file',
    ]);
    expect(tester.getSize(find.byType(AttachTray)).height, AttachTray.height);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(controller.showAttachTray, isFalse);
    expect(find.byType(BasicButton), findsNothing);
    expect(_plus(tester).color, tokens.neutralLight);

    await disposeChatPage(tester);
  });

  testWidgets('focusing the field or opening emojis closes the tray', (
    tester,
  ) async {
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(controller.showAttachTray, isTrue);
    await _tapAndSettle(tester, find.byType(TextField));
    expect(controller.inputFocus.hasFocus, isTrue);
    expect(controller.showAttachTray, isFalse);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    await _tapAndSettle(tester, find.byTooltip('Emojis'));
    expect(controller.showEmojiPicker, isTrue);
    expect(controller.showAttachTray, isFalse);

    await disposeChatPage(tester);
  });

  testWidgets('back closes the tray and stays in the chat', (tester) async {
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(controller.showAttachTray, isTrue);
    await tester.binding.handlePopRoute();
    await settleChatPage(tester);
    expect(controller.showAttachTray, isFalse);
    expect(find.byType(ChatPageWithRoom), findsOneWidget);

    await disposeChatPage(tester);
  });

  testWidgets('camera icon opens the photo / video choice', (tester) async {
    await pumpChatVerifiedPage(tester, client);

    await _tapAndSettle(tester, find.byTooltip('Camera'));
    expect(find.text('Take a photo'), findsOneWidget);
    expect(find.text('Record a video'), findsOneWidget);
    await tester.tapAt(const Offset(200, 400));
    await settleChatPage(tester);
    expect(find.text('Take a photo'), findsNothing);

    await disposeChatPage(tester);
  });

  testWidgets('poll pill closes the tray and opens the poll sheet', (
    tester,
  ) async {
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    await _tapAndSettle(tester, find.byTooltip('Start a poll'));
    expect(controller.showAttachTray, isFalse);
    expect(find.byType(StartPollBottomSheet), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settleChatPage(tester);

    await disposeChatPage(tester);
  });

  testWidgets('location pill closes the tray and opens the location dialog', (
    tester,
  ) async {
    // No location services on the test host: the dialog says so.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('flutter.baseflow.com/geolocator'),
      (call) async => false,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/geolocator'),
        null,
      ),
    );
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    await tester.tap(find.byTooltip('Share location'));
    await tester.pump();
    expect(controller.showAttachTray, isFalse);
    expect(find.byType(SendLocationDialog), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settleChatPage(tester);

    await disposeChatPage(tester);
  });

  testWidgets('a reply without text keeps the microphone', (tester) async {
    // ReplyDisplay grows from 0 to 56 around a 40px column, so its first
    // animation frames overflow (FluffyChat behaviour, unchanged here).
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('overflowed')) return;
      onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    controller.replyAction(replyTo: controller.timeline!.events.first);
    await settleChatPage(tester);
    expect(controller.replyEvent, isNotNull);
    final icons = _icons(tester);
    expect(icons, containsAll([TwIcons.add, TwIcons.microphone]));
    expect(icons, isNot(contains(TwIcons.sendArrow)));
    // The camera slot collapses, as before.
    final cameraSlot = find
        .ancestor(
          of: find.byWidgetPredicate(
            (w) => w is TwIcon && w.icon == TwIcons.camera,
          ),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    expect(tester.getSize(cameraSlot).width, 0);
    controller.cancelReplyEventAction();
    await settleChatPage(tester);

    await disposeChatPage(tester);
  });

  testWidgets('desktop: no camera, microphone or location pill', (
    tester,
  ) async {
    ChatInputRow.debugIsMobile = false;
    await pumpChatVerifiedPage(tester, client);

    final icons = _icons(tester);
    expect(icons, containsAll([TwIcons.add, TwIcons.sendArrow]));
    expect(icons, isNot(contains(TwIcons.camera)));
    expect(icons, isNot(contains(TwIcons.microphone)));
    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(_pills(tester), [
      'Send a picture',
      'Start a poll',
      'Send a video',
      'Send a file',
    ]);

    await disposeChatPage(tester);
  });

  testWidgets('text: + stays, send replaces camera and mic, send closes '
      'the tray', (tester) async {
    await pumpChatVerifiedPage(tester, client);
    final controller = _controller(tester);

    await tester.enterText(find.byType(TextField), 'Hello');
    await settleChatPage(tester);
    final icons = _icons(tester);
    expect(icons, containsAll([TwIcons.add, TwIcons.sendArrow]));
    expect(icons, isNot(contains(TwIcons.camera)));
    expect(icons, isNot(contains(TwIcons.microphone)));

    await _tapAndSettle(tester, find.byTooltip('Attach'));
    expect(controller.showAttachTray, isTrue);
    expect(find.byTooltip('Attach'), findsOneWidget);
    await _tapAndSettle(tester, find.byTooltip('Send'));
    expect(controller.sendController.text, isEmpty);
    expect(controller.showAttachTray, isFalse);
    expect(_icons(tester), contains(TwIcons.microphone));

    await disposeChatPage(tester);
  });
}
