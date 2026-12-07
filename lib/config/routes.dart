import 'dart:async';

import 'package:flutter/material.dart';

import 'package:api_client/api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix/matrix.dart';

import 'package:fluffychat/config/setting_keys.dart';
import 'package:fluffychat/config/themes.dart';
import 'package:fluffychat/pages/archive/archive.dart';
import 'package:fluffychat/pages/bootstrap/bootstrap_dialog.dart';
import 'package:fluffychat/pages/business_accounts/business_account_create_page.dart';
import 'package:fluffychat/pages/business_accounts/business_account_detail_page.dart';
import 'package:fluffychat/pages/business_accounts/business_account_edit_page.dart';
import 'package:fluffychat/pages/business_accounts/business_accounts_page.dart';
import 'package:fluffychat/pages/business_accounts/business_add_member_page.dart';
import 'package:fluffychat/pages/business_accounts/business_member_page.dart';
import 'package:fluffychat/pages/business_accounts/business_members_page.dart';
import 'package:fluffychat/pages/business_accounts/business_verified_page.dart';
import 'package:fluffychat/pages/business_accounts/business_verify_page.dart';
import 'package:fluffychat/pages/business_accounts/business_widgets.dart';
import 'package:fluffychat/pages/calls/calls_page.dart';
import 'package:fluffychat/pages/chat/chat.dart';
import 'package:fluffychat/pages/chat_access_settings/chat_access_settings_controller.dart';
import 'package:fluffychat/pages/chat_details/chat_details.dart';
import 'package:fluffychat/pages/chat_encryption_settings/chat_encryption_settings.dart';
import 'package:fluffychat/pages/chat_list/chat_list.dart';
import 'package:fluffychat/pages/chat_members/chat_members.dart';
import 'package:fluffychat/pages/chat_permissions_settings/chat_permissions_settings.dart';
import 'package:fluffychat/pages/chat_search/chat_search_page.dart';
import 'package:fluffychat/pages/contact_info/contact_info_page.dart';
import 'package:fluffychat/pages/contact_requests/contact_requests_page.dart';
import 'package:fluffychat/pages/device_settings/device_settings.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_form_page.dart';
import 'package:fluffychat/pages/extra_ids/extra_id_widgets.dart';
import 'package:fluffychat/pages/extra_ids/extra_ids_page.dart';
import 'package:fluffychat/pages/group_invite/group_invite_page.dart';
import 'package:fluffychat/pages/group_manage/group_manage_page.dart';
import 'package:fluffychat/pages/group_suggestions/group_suggestions_page.dart';
import 'package:fluffychat/pages/intro/intro_page.dart';
import 'package:fluffychat/pages/invitation_selection/invitation_selection.dart';
import 'package:fluffychat/pages/login/login.dart';
import 'package:fluffychat/pages/my_info/my_info_page.dart';
import 'package:fluffychat/pages/new_conversation/new_conversation_page.dart';
import 'package:fluffychat/pages/new_group/new_group.dart';
import 'package:fluffychat/pages/new_private_chat/new_private_chat.dart';
import 'package:fluffychat/pages/onboarding/account_exists/account_exists_page.dart';
import 'package:fluffychat/pages/onboarding/benefits/benefits_page.dart';
import 'package:fluffychat/pages/onboarding/email_new/email_new_page.dart';
import 'package:fluffychat/pages/onboarding/email_new_verify/email_new_verify_page.dart';
import 'package:fluffychat/pages/onboarding/email_reactivate/email_reactivate_page.dart';
import 'package:fluffychat/pages/onboarding/email_reactivate/email_reactivate_verify_page.dart';
import 'package:fluffychat/pages/onboarding/onboarding_flow_coordinator.dart';
import 'package:fluffychat/pages/onboarding/phone/phone_page.dart';
import 'package:fluffychat/pages/onboarding/phone_verify/phone_verify_page.dart';
import 'package:fluffychat/pages/onboarding/shared/resumable_step.dart';
import 'package:fluffychat/pages/onboarding/terms/terms_page.dart';
import 'package:fluffychat/pages/onboarding/welcome/welcome_page.dart';
import 'package:fluffychat/pages/settings/settings.dart';
import 'package:fluffychat/pages/settings_account/settings_account.dart';
import 'package:fluffychat/pages/settings_3pid/settings_3pid.dart';
import 'package:fluffychat/pages/settings_blocked_contacts/settings_blocked_contacts.dart';
import 'package:fluffychat/pages/settings_chat/settings_chat.dart';
import 'package:fluffychat/pages/settings_data_sharing/settings_data_sharing.dart';
import 'package:fluffychat/pages/settings_emotes/settings_emotes.dart';
import 'package:fluffychat/pages/settings_homeserver/settings_homeserver.dart';
import 'package:fluffychat/pages/settings_ignore_list/settings_ignore_list.dart';
import 'package:fluffychat/pages/settings_notifications/settings_notifications.dart';
import 'package:fluffychat/pages/settings_password/settings_password.dart';
import 'package:fluffychat/pages/settings_security/settings_security.dart';
import 'package:fluffychat/pages/settings_style/settings_style.dart';
import 'package:fluffychat/pages/sharing_contacts/sharing_contacts_page.dart';
import 'package:fluffychat/pages/sign_in/sign_in_page.dart';
import 'package:fluffychat/widgets/config_viewer.dart';
import 'package:fluffychat/widgets/layouts/empty_page.dart';
import 'package:fluffychat/widgets/layouts/trustwork_tab_shell.dart';
import 'package:fluffychat/widgets/layouts/two_column_layout.dart';
import 'package:fluffychat/widgets/log_view.dart';
import 'package:fluffychat/widgets/matrix.dart';
import 'package:fluffychat/widgets/share_scaffold_dialog.dart';
import 'package:fluffychat/widgets/trustwork/bottom_nav_new.dart';

abstract class AppRoutes {
  static FutureOr<String?> loggedInRedirect(
    BuildContext context,
    GoRouterState state,
  ) => Matrix.of(context).widget.clients.any((client) => client.isLogged())
      ? '/rooms'
      : null;

  static FutureOr<String?> loggedOutRedirect(
    BuildContext context,
    GoRouterState state,
  ) => Matrix.of(context).widget.clients.any((client) => client.isLogged())
      ? null
      : '/';

  AppRoutes();

  static final List<RouteBase> routes = [
    GoRoute(
      path: '/',
      redirect: (context, state) {
        final isLoggedIn = Matrix.of(
          context,
        ).widget.clients.any((c) => c.isLogged());
        if (isLoggedIn) return '/rooms';
        // The process may have been killed while the user read the code in
        // their mail app. Both a cold start and the startup auth check
        // (Matrix.initState -> go('/')) land here, so resume the code step
        // instead of starting over.
        final resumeRoute = OnboardingFlowCoordinator.instance.restore();
        if (resumeRoute != null) return resumeRoute;
        return AppSettings.hasSeenOnboarding.value
            ? '/onboarding/phone'
            : '/onboarding/benefits';
      },
    ),
    GoRoute(
      path: '/home',
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const IntroPage()),
      redirect: loggedInRedirect,
      routes: [
        GoRoute(
          path: 'sign_in',
          pageBuilder: (context, state) =>
              defaultPageBuilder(context, state, SignInPage(signUp: false)),
          redirect: loggedInRedirect,
        ),
        GoRoute(
          path: 'sign_up',
          pageBuilder: (context, state) =>
              defaultPageBuilder(context, state, SignInPage(signUp: true)),
          redirect: loggedInRedirect,
        ),
        GoRoute(
          path: 'login',
          pageBuilder: (context, state) => defaultPageBuilder(
            context,
            state,
            Login(client: state.extra as Client),
          ),
          redirect: loggedInRedirect,
        ),
      ],
    ),
    GoRoute(
      path: '/onboarding/benefits',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const BenefitsPage()),
    ),
    GoRoute(
      path: '/onboarding/terms',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const TermsPage()),
    ),
    GoRoute(
      path: '/onboarding/phone',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const PhonePage()),
    ),
    GoRoute(
      path: '/onboarding/phone-verify',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const PhoneVerifyPage()),
    ),
    GoRoute(
      path: '/onboarding/account-exists',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const AccountExistsPage()),
    ),
    GoRoute(
      path: '/onboarding/email-reactivate',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const EmailReactivatePage()),
    ),
    GoRoute(
      path: '/onboarding/email-reactivate/verify',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) => defaultPageBuilder(
        context,
        state,
        const ResumableStep(child: EmailReactivateVerifyPage()),
      ),
    ),
    GoRoute(
      path: '/onboarding/email-new',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const EmailNewPage()),
    ),
    GoRoute(
      path: '/onboarding/email-new/verify',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) => defaultPageBuilder(
        context,
        state,
        const ResumableStep(child: EmailNewVerifyPage()),
      ),
    ),
    GoRoute(
      path: '/onboarding/welcome',
      redirect: loggedInRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const WelcomePage()),
    ),
    GoRoute(
      path: '/logs',
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const LogViewer()),
    ),
    GoRoute(
      path: '/configs',
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const ConfigViewer()),
    ),
    GoRoute(
      path: '/backup',
      redirect: loggedOutRedirect,
      pageBuilder: (context, state) => defaultPageBuilder(
        context,
        state,
        BootstrapDialog(wipe: state.uri.queryParameters['wipe'] == 'true'),
      ),
    ),
    // Business accounts open OVER the current tab (`context.push`), like
    // Settings: reachable from the chat-list menu, My Info and Account.
    GoRoute(
      path: businessAccountsPath,
      redirect: loggedOutRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const BusinessAccountsPage()),
      routes: [
        GoRoute(
          path: 'new',
          redirect: loggedOutRedirect,
          pageBuilder: (context, state) => defaultPageBuilder(
            context,
            state,
            const BusinessAccountCreatePage(),
          ),
        ),
        GoRoute(
          path: ':accountId',
          // Runs before the nested routes too, so their `int.parse` below
          // only ever sees a valid id: a malformed deep link lands on the
          // list instead of throwing while the page is built.
          redirect: (context, state) =>
              int.tryParse(state.pathParameters['accountId'] ?? '') == null
              ? businessAccountsPath
              : loggedOutRedirect(context, state),
          pageBuilder: (context, state) => defaultPageBuilder(
            context,
            state,
            BusinessAccountDetailPage(
              accountId: int.parse(state.pathParameters['accountId']!),
            ),
          ),
          routes: [
            GoRoute(
              path: 'verify',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                BusinessVerifyPage(
                  accountId: int.parse(state.pathParameters['accountId']!),
                  initial: state.extra is BusinessAccount
                      ? state.extra as BusinessAccount
                      : null,
                ),
              ),
            ),
            GoRoute(
              path: 'verified',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                BusinessVerifiedPage(
                  accountId: int.parse(state.pathParameters['accountId']!),
                  initial: state.extra is BusinessAccount
                      ? state.extra as BusinessAccount
                      : null,
                ),
              ),
            ),
            GoRoute(
              path: 'edit',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                BusinessAccountEditPage(
                  accountId: int.parse(state.pathParameters['accountId']!),
                ),
              ),
            ),
            GoRoute(
              path: 'people',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                BusinessMembersPage(
                  accountId: int.parse(state.pathParameters['accountId']!),
                ),
              ),
              routes: [
                GoRoute(
                  path: 'add',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    BusinessAddMemberPage(
                      accountId: int.parse(state.pathParameters['accountId']!),
                    ),
                  ),
                ),
                GoRoute(
                  path: 'member/:mxid',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    BusinessMemberPage(
                      accountId: int.parse(state.pathParameters['accountId']!),
                      matrixUserId: state.pathParameters['mxid']!,
                      initial: state.extra is BusinessMember
                          ? state.extra as BusinessMember
                          : null,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    // Extra IDs open OVER the My Info tab (`context.push`), like business
    // accounts. Each pops `true` back to the list when something changed.
    GoRoute(
      path: extraIdsPath,
      redirect: loggedOutRedirect,
      pageBuilder: (context, state) =>
          defaultPageBuilder(context, state, const ExtraIdsPage()),
      routes: [
        GoRoute(
          path: 'new',
          redirect: loggedOutRedirect,
          pageBuilder: (context, state) =>
              defaultPageBuilder(context, state, const ExtraIdFormPage()),
        ),
        GoRoute(
          path: ':extraId',
          redirect: (context, state) =>
              int.tryParse(state.pathParameters['extraId'] ?? '') == null
              ? extraIdsPath
              : loggedOutRedirect(context, state),
          pageBuilder: (context, state) => defaultPageBuilder(
            context,
            state,
            ExtraIdFormPage(
              extraId: int.parse(state.pathParameters['extraId']!),
              initial: state.extra is ExtraId ? state.extra as ExtraId : null,
            ),
          ),
        ),
      ],
    ),
    // Settings opens OVER the current tab (`context.push('/settings')`), so
    // back returns to the tab it was opened from. Kept outside the
    // StatefulShellRoute on purpose: under the Chats branch it switched tabs.
    ShellRoute(
      pageBuilder: (context, state, child) => defaultPageBuilder(
        context,
        state,
        FluffyThemes.isColumnMode(context)
            ? TwoColumnLayout(
                mainView: Settings(key: state.pageKey),
                sideView: child,
                hasNavigationRail: false,
              )
            : child,
      ),
      routes: [
        GoRoute(
          path: '/settings',
          pageBuilder: (context, state) => defaultPageBuilder(
            context,
            state,
            FluffyThemes.isColumnMode(context)
                ? const EmptyPage()
                : const Settings(),
          ),
          routes: [
            GoRoute(
              path: 'notifications',
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                const SettingsNotifications(),
              ),
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'account',
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const SettingsAccount()),
              redirect: loggedOutRedirect,
              routes: [
                // The My Info page opened from Account: same screen as the
                // tab, but stacked inside Settings so back returns here.
                GoRoute(
                  path: 'my-info',
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    const MyInfoPage(
                      sharingPath: '/settings/account/my-info/sharing',
                      showBack: true,
                    ),
                  ),
                  redirect: loggedOutRedirect,
                  routes: [
                    GoRoute(
                      path: 'sharing',
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        const SharingContactsPage(),
                      ),
                      redirect: loggedOutRedirect,
                      routes: [
                        GoRoute(
                          path: ':contactId',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            SettingsDataSharing(
                              contactId: state.pathParameters['contactId'],
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            GoRoute(
              path: 'style',
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const SettingsStyle()),
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'devices',
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const DevicesSettings()),
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'chat',
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const SettingsChat()),
              routes: [
                GoRoute(
                  path: 'emotes',
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    EmotesSettings(roomId: state.pathParameters['roomid']),
                  ),
                ),
              ],
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'data-sharing',
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                const SettingsDataSharing(),
              ),
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'blocked-contacts',
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                const SettingsBlockedContacts(),
              ),
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'addaccount',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const IntroPage()),
              routes: [
                GoRoute(
                  path: 'sign_in',
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    SignInPage(signUp: false),
                  ),
                  redirect: loggedOutRedirect,
                ),
                GoRoute(
                  path: 'sign_up',
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    SignInPage(signUp: true),
                  ),
                  redirect: loggedOutRedirect,
                ),
                GoRoute(
                  path: 'login',
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    Login(client: state.extra as Client),
                  ),
                  redirect: loggedOutRedirect,
                ),
              ],
            ),
            GoRoute(
              path: 'homeserver',
              pageBuilder: (context, state) {
                return defaultPageBuilder(
                  context,
                  state,
                  const SettingsHomeserver(),
                );
              },
              redirect: loggedOutRedirect,
            ),
            GoRoute(
              path: 'security',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) =>
                  defaultPageBuilder(context, state, const SettingsSecurity()),
              routes: [
                GoRoute(
                  path: 'password',
                  pageBuilder: (context, state) {
                    return defaultPageBuilder(
                      context,
                      state,
                      const SettingsPassword(),
                    );
                  },
                  redirect: loggedOutRedirect,
                ),
                GoRoute(
                  path: 'ignorelist',
                  pageBuilder: (context, state) {
                    return defaultPageBuilder(
                      context,
                      state,
                      SettingsIgnoreList(
                        initialUserId: state.extra?.toString(),
                      ),
                    );
                  },
                  redirect: loggedOutRedirect,
                ),
                GoRoute(
                  path: '3pid',
                  pageBuilder: (context, state) =>
                      defaultPageBuilder(context, state, const Settings3Pid()),
                  redirect: loggedOutRedirect,
                ),
              ],
            ),
          ],
          redirect: loggedOutRedirect,
        ),
      ],
    ),
    // Calls / Chats / My Info tabs. Each branch keeps its own navigator, so
    // every existing `/rooms/...` path stays inside the Chats branch.
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, navigationShell) => noTransitionPageBuilder(
        context,
        state,
        TrustworkTabShell(navigationShell: navigationShell),
      ),
      branches: [
        StatefulShellBranch(
          initialLocation: '/rooms',
          routes: [
            ShellRoute(
              // Never use a transition on the shell route. Changing the PageBuilder
              // here based on a MediaQuery causes the child to briefly be rendered
              // twice with the same GlobalKey, blowing up the rendering.
              pageBuilder: (context, state, child) => noTransitionPageBuilder(
                context,
                state,
                FluffyThemes.isColumnMode(context)
                    ? TwoColumnLayout(
                        mainView: ChatList(
                          activeChat: state.pathParameters['roomid'],
                          activeSpace: state.uri.queryParameters['spaceId'],
                          displayNavigationRail: true,
                        ),
                        sideView: child,
                      )
                    : child,
              ),
              routes: [
                GoRoute(
                  path: '/rooms',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    FluffyThemes.isColumnMode(context)
                        ? const EmptyPage()
                        : ChatList(
                            activeChat: state.pathParameters['roomid'],
                            activeSpace: state.uri.queryParameters['spaceId'],
                          ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'archive',
                      pageBuilder: (context, state) =>
                          defaultPageBuilder(context, state, const Archive()),
                      routes: [
                        GoRoute(
                          path: ':roomid',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            ChatPage(
                              roomId: state.pathParameters['roomid']!,
                              eventId: state.uri.queryParameters['event'],
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                      ],
                      redirect: loggedOutRedirect,
                    ),
                    GoRoute(
                      path: 'newprivatechat',
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        const NewPrivateChat(),
                      ),
                      redirect: loggedOutRedirect,
                      routes: [
                        GoRoute(
                          path: 'number',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            const NewConversationPage(
                              mode: NewConversationMode.chat,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'contacts/requests',
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        const ContactRequestsPage(),
                      ),
                      redirect: loggedOutRedirect,
                    ),
                    GoRoute(
                      path: 'newgroup',
                      pageBuilder: (context, state) =>
                          defaultPageBuilder(context, state, const NewGroup()),
                      redirect: loggedOutRedirect,
                    ),
                    GoRoute(
                      path: 'group-invite/:groupId',
                      redirect: loggedOutRedirect,
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        GroupInvitePage(
                          groupId: int.parse(state.pathParameters['groupId']!),
                        ),
                      ),
                    ),
                    GoRoute(
                      path: 'newspace',
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        const NewGroup(createGroupType: CreateGroupType.space),
                      ),
                      redirect: loggedOutRedirect,
                    ),
                    GoRoute(
                      path: ':roomid',
                      pageBuilder: (context, state) {
                        final body = state.uri.queryParameters['body'];
                        var shareItems = state.extra is List<ShareItem>
                            ? state.extra as List<ShareItem>
                            : null;
                        if (body != null && body.isNotEmpty) {
                          shareItems ??= [];
                          shareItems.add(TextShareItem(body));
                        }
                        return defaultPageBuilder(
                          context,
                          state,
                          ChatPage(
                            roomId: state.pathParameters['roomid']!,
                            shareItems: shareItems,
                            eventId: state.uri.queryParameters['event'],
                            backToCalls:
                                state.uri.queryParameters['from'] == 'calls',
                          ),
                        );
                      },
                      redirect: loggedOutRedirect,
                      routes: [
                        GoRoute(
                          path: 'search',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            ChatSearchPage(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                        GoRoute(
                          path: 'encryption',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            const ChatEncryptionSettings(),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                        GoRoute(
                          path: 'invite',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            InvitationSelection(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                        GoRoute(
                          path: 'group-manage',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            GroupManagePage(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                        GoRoute(
                          path: 'group-suggestions',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            GroupSuggestionsPage(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                        ),
                        GoRoute(
                          path: 'contact',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            ContactInfoPage(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          redirect: loggedOutRedirect,
                          routes: [
                            // What you share with this contact; nested so
                            // back returns to the contact page in the Chats
                            // tab (same screen as /me/sharing/:contactId).
                            GoRoute(
                              path: 'sharing/:contactId',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    SettingsDataSharing(
                                      contactId:
                                          state.pathParameters['contactId'],
                                    ),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                          ],
                        ),
                        GoRoute(
                          path: 'details',
                          pageBuilder: (context, state) => defaultPageBuilder(
                            context,
                            state,
                            ChatDetails(
                              roomId: state.pathParameters['roomid']!,
                            ),
                          ),
                          routes: [
                            GoRoute(
                              path: 'access',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    ChatAccessSettings(
                                      roomId: state.pathParameters['roomid']!,
                                    ),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                            GoRoute(
                              path: 'members',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    ChatMembersPage(
                                      roomId: state.pathParameters['roomid']!,
                                    ),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                            GoRoute(
                              path: 'permissions',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    const ChatPermissionsSettings(),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                            GoRoute(
                              path: 'invite',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    InvitationSelection(
                                      roomId: state.pathParameters['roomid']!,
                                    ),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                            GoRoute(
                              path: 'emotes',
                              pageBuilder: (context, state) =>
                                  defaultPageBuilder(
                                    context,
                                    state,
                                    EmotesSettings(
                                      roomId: state.pathParameters['roomid'],
                                    ),
                                  ),
                              redirect: loggedOutRedirect,
                            ),
                          ],
                          redirect: loggedOutRedirect,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          initialLocation: '/calls',
          routes: [
            GoRoute(
              path: '/calls',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                TrustworkTabShell.withColumnRail(
                  context,
                  BottomTab.calls,
                  const CallsPage(),
                ),
              ),
              routes: [
                // Before `:roomid`, which would match it too.
                GoRoute(
                  path: 'new',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    const NewConversationPage(mode: NewConversationMode.call),
                  ),
                ),
                GoRoute(
                  path: ':roomid',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    TrustworkTabShell.withColumnRail(
                      context,
                      BottomTab.calls,
                      ContactInfoPage(
                        roomId: state.pathParameters['roomid']!,
                        mode: ContactInfoMode.lastCall,
                        callId: state.uri.queryParameters['call'],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          initialLocation: '/me',
          routes: [
            GoRoute(
              path: '/me',
              redirect: loggedOutRedirect,
              pageBuilder: (context, state) => defaultPageBuilder(
                context,
                state,
                TrustworkTabShell.withColumnRail(
                  context,
                  BottomTab.myInfo,
                  const MyInfoPage(),
                ),
              ),
              routes: [
                GoRoute(
                  path: 'sharing',
                  redirect: loggedOutRedirect,
                  pageBuilder: (context, state) => defaultPageBuilder(
                    context,
                    state,
                    const SharingContactsPage(),
                  ),
                  routes: [
                    GoRoute(
                      path: ':contactId',
                      redirect: loggedOutRedirect,
                      pageBuilder: (context, state) => defaultPageBuilder(
                        context,
                        state,
                        SettingsDataSharing(
                          contactId: state.pathParameters['contactId'],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ];

  static Page noTransitionPageBuilder(
    BuildContext context,
    GoRouterState state,
    Widget child,
  ) => NoTransitionPage(
    key: state.pageKey,
    restorationId: state.pageKey.value,
    child: child,
  );

  static Page defaultPageBuilder(
    BuildContext context,
    GoRouterState state,
    Widget child,
  ) => FluffyThemes.isColumnMode(context)
      ? noTransitionPageBuilder(context, state, child)
      : MaterialPage(
          key: state.pageKey,
          restorationId: state.pageKey.value,
          child: child,
        );
}
