import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/card/card_detail_screen.dart';
import '../features/history/group_screen.dart';
import '../features/history/history_screen.dart';
import '../features/history/solved_screen.dart';
import '../features/history/viewed_screen.dart';
import '../features/home/card_list_screen.dart';
import '../features/home/home_screen.dart';
import '../features/quiz/quiz_screen.dart';
import '../features/search/search_screen.dart';
import '../features/settings/account_screen.dart';
import '../features/settings/doc_screen.dart';
import '../features/settings/inquiry_list_screen.dart';
import '../features/settings/inquiry_screen.dart';
import '../features/settings/interests_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/sources_screen.dart';
import '../features/shorts/shorts_screen.dart';
import 'app_shell.dart';
import 'routes.dart';

export 'routes.dart';

typedef _Page = Widget Function(GoRouterState state);

final routerProvider = Provider<GoRouter>((ref) {
  final root = GlobalKey<NavigatorState>();

  GoRoute page(String path, _Page build, {List<RouteBase> routes = const []}) =>
      GoRoute(
        path: path,
        builder: (context, state) => build(state),
        routes: routes,
      );

  // 탭 막대 위에 덮는 화면.
  GoRoute over(String path, _Page build) => GoRoute(
    path: path,
    parentNavigatorKey: root,
    builder: (context, state) => build(state),
  );

  final router = GoRouter(
    navigatorKey: root,
    initialLocation: Routes.home,
    routes: [
      // 탭마다 별도의 내비게이션 스택을 유지합니다.
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [page(Routes.shorts, (_) => const ShortsScreen())],
          ),
          StatefulShellBranch(
            routes: [page(Routes.quiz, (_) => const QuizScreen())],
          ),
          StatefulShellBranch(
            routes: [
              page(Routes.home, (_) => const HomeScreen()),
              page(
                Routes.cardList,
                (s) => CardListScreen(
                  fresh: s.uri.queryParameters['kind'] == 'new',
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              page(
                Routes.history,
                (_) => const HistoryScreen(),
                routes: [
                  page('viewed', (_) => const ViewedScreen()),
                  page('solved', (_) => const SolvedScreen()),
                  page(
                    'group/:id',
                    (s) => GroupScreen(groupId: s.pathParameters['id']!),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              page(
                Routes.settings,
                (_) => const SettingsScreen(),
                routes: [
                  page('account', (_) => const AccountScreen()),
                  page('sources', (_) => const SourcesScreen()),
                  page('inquiries', (_) => const InquiryListScreen()),
                  page('licenses', (_) => const DocScreen(title: '출처 · 라이선스')),
                  page('privacy', (_) => const DocScreen(title: '개인정보처리방침')),
                ],
              ),
            ],
          ),
        ],
      ),
      over(
        '/card/:id',
        (s) => CardDetailScreen(cardId: s.pathParameters['id']!),
      ),
      over(Routes.search, (_) => const SearchScreen()),
      over(Routes.interests, (_) => const InterestsScreen()),
      over(Routes.sourceSettings, (_) => const SourcesScreen()),
      over('/inquiry', (s) {
        final card = s.uri.queryParameters['card'];
        return InquiryScreen(cardId: card);
      }),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
