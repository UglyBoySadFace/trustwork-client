import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/trustwork_tokens.dart';
import 'package:fluffychat/l10n/l10n.dart';
import 'package:fluffychat/pages/contact_info/view_model/contact_info_view_model.dart';
import 'package:fluffychat/pages/my_info/view_model/my_info_view_model.dart';
import 'package:fluffychat/utils/call_history/call_history_service.dart';
import 'package:fluffychat/utils/contact_request_room_title.dart';
import 'package:fluffychat/utils/data_sharing/shareable_field.dart';
import 'package:fluffychat/utils/date_time_extension.dart';
import 'package:fluffychat/utils/matrix_sdk_extensions/matrix_locals.dart';
import 'package:fluffychat/utils/remove_contact_flow.dart';
import 'package:fluffychat/utils/voip/start_voip_call.dart';
import 'package:fluffychat/widgets/avatar.dart';
import 'package:fluffychat/widgets/layouts/trustwork_background.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/trustwork/action_type_shortinfo_combo.dart';
import 'package:fluffychat/widgets/trustwork/call_button.dart';
import 'package:fluffychat/widgets/trustwork/chat_start.dart';
import 'package:fluffychat/widgets/trustwork/contact_list_row.dart';
import 'package:fluffychat/widgets/trustwork/contact_settings.dart';
import 'package:fluffychat/widgets/trustwork/top_fade.dart';
import 'package:fluffychat/widgets/trustwork/tw_badge.dart';
import 'package:fluffychat/widgets/trustwork/tw_icon.dart';
import 'package:fluffychat/widgets/trustwork/upper_navbar.dart';
import 'package:fluffychat/widgets/view_model_builder.dart';

enum ContactInfoMode {
  /// Dark-7 / -9 "Contact information", opened from a 1:1 chat header.
  contact,

  /// Dark-6 / -8 "Last call information", opened from a Calls row.
  lastCall,
}

/// The page of an accepted contact, reached through their direct room
/// [roomId]: header block (name, status, avatar flanked by Message and Call,
/// Trustwork ID, a more / less chip for the ADDRESS and AGE they share with
/// us), then either RECENTS ([ContactInfoMode.contact]) or the tapped call
/// ([ContactInfoMode.lastCall]).
///
/// Only routed to for accepted contacts (`ChatContactStatus.verified`):
/// pending and unknown rooms keep their old destinations, so no identity
/// leaks before accept.
class ContactInfoPage extends StatefulWidget {
  final String roomId;
  final ContactInfoMode mode;

  /// Last call information: the call to show; null = the room's latest.
  final String? callId;

  /// Overrides the view model. For tests and goldens.
  final ContactInfoViewModel Function()? createViewModel;

  const ContactInfoPage({
    required this.roomId,
    this.mode = ContactInfoMode.contact,
    this.callId,
    @visibleForTesting this.createViewModel,
    super.key,
  });

  static const double headerTopPadding = 25;
  static const double horizontalInset = 24;

  /// Call button diameter (Dark-7: 55pt).
  static const double actionSize = 55;

  /// The Chat_start glyph has padding: 66 draws a ~55pt bubble.
  static const double messageSize = 66;

  /// Shown when the RECENTS list is collapsed.
  static const int collapsedRecents = ContactInfoViewModel.collapsedRecents;

  /// "View All (XX)": XX capped at 99+.
  static String cappedCount(int count) => count > 99 ? '99+' : '$count';

  /// The contact's shared address, most detailed first ("Blechová 18,
  /// Prague 5"), or null when they shared none.
  static String? addressOf(SharedData data) {
    final full = data.streetFull;
    if (full != null && full.isNotEmpty) return full;
    final parts = [
      data.street,
      data.state,
    ].whereType<String>().where((p) => p.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(', ');
    final country = data.country;
    return country == null || country.isEmpty ? null : country;
  }

  /// The contact's shared age (exact, decade or adult / minor), or null.
  static String? ageOf(SharedData data, L10n l10n) {
    for (final field in const [
      ShareableField.fullAge,
      ShareableField.decadeOfAge,
      ShareableField.isAdult,
    ]) {
      final value = field.formatValue(data, l10n);
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  static String recentLabel(RecentActionType type, L10n l10n) => switch (type) {
    RecentActionType.directMessage => l10n.actionDirectMessage,
    RecentActionType.groupChat => l10n.actionGroupChat,
    RecentActionType.missedCall => l10n.callMissed,
    RecentActionType.outgoingCall => l10n.callOutgoing,
    RecentActionType.incomingCall => l10n.callIncoming,
  };

  static String callLabel(CallHistoryEntry call, L10n l10n) =>
      call.outcome == CallOutcome.missed
      ? l10n.callMissed
      : call.direction == CallHistoryDirection.outgoing
      ? l10n.callOutgoing
      : l10n.callIncoming;

  static String durationLabel(Duration d, L10n l10n) =>
      l10n.callDurationMinSec(d.inMinutes, d.inSeconds % 60);

  @override
  State<ContactInfoPage> createState() => _ContactInfoPageState();
}

class _ContactInfoPageState extends State<ContactInfoPage> {
  /// ADDRESS / AGE under the ID line: open on the contact page (Dark-7),
  /// closed on the last call page (Dark-8).
  late bool _infoExpanded = widget.mode == ContactInfoMode.contact;
  bool _recentsExpanded = false;

  bool get _fromCalls => widget.mode == ContactInfoMode.lastCall;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(_fromCalls ? '/calls' : '/rooms/${widget.roomId}');
    }
  }

  void _openChat() => context.go(
    _fromCalls
        ? '/rooms/${widget.roomId}?from=calls'
        : '/rooms/${widget.roomId}',
  );

  Future<void> _removeContact(String mxid) async {
    final removed = await confirmAndRemoveContact(context, mxid);
    if (removed && mounted) context.go('/rooms');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final room = matrix.client.getRoomById(widget.roomId);
    final mxid = room?.directChatMatrixID;
    final title = widget.mode == ContactInfoMode.contact
        ? l10n.contactInfoTitle
        : l10n.lastCallInfoTitle;
    final fg = UpperNavBar.foregroundFor(tokens, Theme.of(context).brightness);

    return TrustworkBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: UpperNavBar(
          variant: UpperNavBarVariant.sectionHeadPlain,
          title: title,
          onBack: _back,
          backgroundColor: TopFade.colorFor(tokens),
          menu: mxid == null
              ? null
              : PopupMenuButton<void>(
                  key: const Key('ContactInfoMenu'),
                  icon: TwIcon(TwIcons.dotsVertical, color: fg),
                  itemBuilder: (_) => [
                    PopupMenuItem<void>(
                      key: const Key('ContactInfoRemoveContact'),
                      onTap: () => unawaited(_removeContact(mxid)),
                      child: Row(
                        children: [
                          const Icon(Icons.person_remove_outlined),
                          const SizedBox(width: 12),
                          Text(l10n.removeContact),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        body: room == null || mxid == null
            ? const SizedBox.shrink()
            : ViewModelBuilder<ContactInfoViewModel>(
                create:
                    widget.createViewModel ??
                    () => ContactInfoViewModel(
                      client: matrix.client,
                      roomId: room.id,
                      contactMxid: mxid,
                      callId: widget.callId,
                      callHistory: CallHistoryService.forClient(matrix.client),
                      receivedData: matrix.dataSharingService?.receivedFrom,
                    ),
                builder: (context, viewModel, _) =>
                    _body(context, room, mxid, viewModel.value),
              ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    Room room,
    String mxid,
    ContactInfoState state,
  ) {
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final name = contactRequestRoomTitle(room, matrix.contactsCache, l10n);
    final shared = state.sharedData;
    final address = shared == null ? null : ContactInfoPage.addressOf(shared);
    final age = shared == null ? null : ContactInfoPage.ageOf(shared, l10n);
    final hasShared = address != null || age != null;
    final canCall = matrix.voipPlugin != null && !room.isArchived;
    final light = Theme.of(context).brightness == Brightness.light;

    return ListView(
      key: const Key('ContactInfoScrollView'),
      padding: const EdgeInsets.only(
        top: ContactInfoPage.headerTopPadding,
        bottom: 24,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ContactInfoPage.horizontalInset,
          ),
          child: ContactSettings(
            mxid: mxid,
            name: name,
            status: state.statusMessage,
            avatarUrl: room.avatar,
            client: room.client,
            leadingAction: ChatStart(
              key: const Key('ContactInfoMessage'),
              tone: light ? ChatStartTone.dark : ChatStartTone.white,
              size: ContactInfoPage.messageSize,
              onPressed: _openChat,
            ),
            trailingAction: CallButton(
              key: const Key('ContactInfoCall'),
              kind: CallButtonKind.start,
              diameter: ContactInfoPage.actionSize,
              tooltip: l10n.placeCall,
              onPressed: canCall
                  ? () => unawaited(startVoipCall(context, room))
                  : null,
            ),
            underlineChip: hasShared
                ? _UnderlineChip(
                    label: _infoExpanded
                        ? l10n.contactInfoLess
                        : l10n.contactInfoMore,
                    onTap: () => setState(() => _infoExpanded = !_infoExpanded),
                  )
                : null,
          ),
        ),
        if (hasShared && _infoExpanded)
          Center(
            child: SizedBox(
              width: ContactSettings.idBlockWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (address != null)
                    _SharedValueRow(
                      key: const Key('ContactInfoAddress'),
                      icon: TwIcons.address,
                      label: l10n.shareCategoryAddress,
                      value: address,
                    ),
                  if (age != null)
                    _SharedValueRow(
                      key: const Key('ContactInfoAge'),
                      icon: TwIcons.age,
                      label: l10n.shareCategoryAge,
                      value: age,
                    ),
                ],
              ),
            ),
          ),
        ...switch (widget.mode) {
          ContactInfoMode.contact => _recents(context, mxid, name, state),
          ContactInfoMode.lastCall => _lastCall(context, room, name, state),
        },
      ],
    );
  }

  List<Widget> _recents(
    BuildContext context,
    String mxid,
    String name,
    ContactInfoState state,
  ) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final recents = state.recents;
    final collapsible = recents.length > ContactInfoPage.collapsedRecents;
    final shown = _recentsExpanded || !collapsible
        ? recents
        : recents.take(ContactInfoPage.collapsedRecents);
    return [
      const SizedBox(height: 32),
      Center(
        child: _SeeWhatYouShareLink(
          name: name,
          location:
              '/rooms/${widget.roomId}/contact/sharing/'
              '${Uri.encodeComponent(mxid)}',
        ),
      ),
      const SizedBox(height: 51),
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ContactInfoPage.horizontalInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionHeader(text: l10n.recents.toUpperCase()),
            if (recents.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.noRecentsYet,
                  textAlign: TextAlign.center,
                  style: tokens.nameList.copyWith(color: tokens.neutralLight),
                ),
              ),
            for (final recent in shown) _RecentRow(recent: recent),
            if (collapsible)
              Center(
                child: TextButton(
                  key: const Key('ContactInfoRecentsToggle'),
                  onPressed: () =>
                      setState(() => _recentsExpanded = !_recentsExpanded),
                  child: Text(
                    _recentsExpanded
                        ? l10n.recentsShowLess
                        : l10n.recentsViewAll(
                            ContactInfoPage.cappedCount(recents.length),
                          ),
                    style: tokens.nameList.copyWith(color: tokens.infoIconBlue),
                  ),
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _lastCall(
    BuildContext context,
    Room room,
    String name,
    ContactInfoState state,
  ) {
    final tokens = TrustworkTokens.of(context);
    final l10n = L10n.of(context);
    final call = state.call;
    final duration = call?.duration;
    return [
      const SizedBox(height: 40),
      Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: ContactInfoPage.horizontalInset,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (call == null)
              Text(
                l10n.noCallsYet,
                textAlign: TextAlign.center,
                style: tokens.nameList.copyWith(color: tokens.neutralLight),
              )
            else ...[
              _SectionHeader(
                key: const Key('ContactInfoCallDate'),
                text: DateFormat.yMd(l10n.localeName).format(call.startedAt),
                alignment: TextAlign.start,
              ),
              ContactListRow(
                key: const Key('ContactInfoCallRow'),
                avatar: Avatar(
                  mxContent: room.avatar,
                  name: name,
                  size: AvatarSize.list.dimension,
                  client: room.client,
                ),
                name: ContactInfoPage.callLabel(call, l10n),
                preview: call.startedAt.localizedTimeOfDay(context),
                previewMaxLines: 1,
                dateLabel: duration == null
                    ? null
                    : ContactInfoPage.durationLabel(duration, l10n),
                showDivider: false,
              ),
            ],
          ],
        ),
      ),
    ];
  }
}

/// The more / less chip centred on the Trustwork ID underline (Dark-8 / -9).
class _UnderlineChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _UnderlineChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final shape = StadiumBorder(
      side: BorderSide(color: ContactSettings.underlineColorFor(tokens)),
    );
    return Material(
      color: TopFade.colorFor(tokens),
      shape: shape,
      child: InkWell(
        key: const Key('ContactInfoMoreLess'),
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: tokens.btnNamesTxt.copyWith(
                color: tokens.neutralLight,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ADDRESS / AGE value the contact shares with us: icon, blue caps label
/// over the value, underlined to its content width (Dark-7 `Sharing_info`).
class _SharedValueRow extends StatelessWidget {
  final TwIconData icon;
  final String label;
  final String value;

  const _SharedValueRow({
    required this.icon,
    required this.label,
    required this.value,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 0, 12, 6),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: ContactSettings.underlineColorFor(tokens),
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TwIcon(icon, color: tokens.neutralLight, size: 20),
            const SizedBox(width: 18),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label.toUpperCase(),
                    style: tokens.btnNamesTxt.copyWith(
                      color: tokens.infoIconBlue,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    value,
                    style: tokens.btnNamesTxt.copyWith(
                      color: tokens.onSurfaceStrong,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "See what you share with `name` >": opens what you share with this
/// contact (the individual sharing screen, `/me/sharing/:contactId`), nested
/// under the contact page so back returns here.
class _SeeWhatYouShareLink extends StatelessWidget {
  final String name;
  final String location;

  const _SeeWhatYouShareLink({required this.name, required this.location});

  static const double minWidth = 284;
  static const double maxWidth = 345;
  static const double height = 31;

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    final fg = tokens.onSurfaceStrong;
    final radius = BorderRadius.circular(tokens.radiusCard);
    return Material(
      color: tokens.infoWindow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tokens.infoCall.withValues(alpha: 0.5)),
      ),
      child: InkWell(
        key: const Key('ContactInfoSeeWhatYouShare'),
        borderRadius: radius,
        onTap: () => unawaited(context.push(location)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: minWidth,
            maxWidth: maxWidth,
            minHeight: height,
            maxHeight: height,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const TwBadge(size: 13),
                const SizedBox(width: 18),
                Flexible(
                  child: Text(
                    L10n.of(context).seeWhatYouShareWith(name),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.nameList.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                TwIcon(TwIcons.chevronRight, color: fg, size: 14),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  final TextAlign alignment;

  const _SectionHeader({
    required this.text,
    this.alignment = TextAlign.center,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = TrustworkTokens.of(context);
    return Container(
      padding: EdgeInsets.only(
        bottom: 4,
        left: alignment == TextAlign.start ? 8 : 0,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: tokens.neutralLight.withValues(alpha: 0.5)),
        ),
      ),
      child: Text(
        text,
        textAlign: alignment,
        style: tokens.btnNamesTxt.copyWith(
          color: tokens.onSurfaceStrong,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
        ),
      ),
    );
  }
}

/// One RECENTS row: the kind of interaction, a preview and when.
class _RecentRow extends StatelessWidget {
  final MyInfoRecent recent;

  const _RecentRow({required this.recent});

  @override
  Widget build(BuildContext context) {
    final l10n = L10n.of(context);
    final matrix = Matrix.of(context);
    final room = matrix.client.getRoomById(recent.roomId);
    final title = room == null
        ? null
        : contactRequestRoomTitle(room, matrix.contactsCache, l10n);
    final event = recent.event;
    final call = recent.call;
    final String preview;
    if (event != null) {
      preview = event.calcLocalizedBodyFallback(
        MatrixLocals(l10n),
        hideReply: true,
        hideEdit: true,
        plaintextBody: true,
        removeMarkdown: true,
      );
    } else if (call != null) {
      final time = call.startedAt.localizedTimeOfDay(context);
      final duration = call.duration;
      preview = duration == null
          ? time
          : l10n.callHistoryPreview(
              time,
              ContactInfoPage.durationLabel(duration, l10n),
            );
    } else {
      preview = title ?? '';
    }
    return ActionTypeShortinfoCombo(
      key: ValueKey(
        'ContactInfoRecent-${recent.roomId}-${recent.time.millisecondsSinceEpoch}',
      ),
      avatar: Avatar(
        mxContent: room?.avatar,
        name: title,
        size: AvatarSize.list.dimension,
        client: matrix.client,
      ),
      actionType: ContactInfoPage.recentLabel(recent.actionType, l10n),
      preview: preview,
      timeLabel: recent.time.localizedTimeShort(context),
      onTap: () => context.go('/rooms/${recent.roomId}'),
    );
  }
}
