/// 서버 API와 화면 사이를 잇는 provider.
library;

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/api_client.dart';
import '../data/api/auth_service.dart';
import '../data/api/card_api.dart';
import '../data/api/me_api.dart';
import '../data/api/token_store.dart';
import '../data/models.dart';
import 'app_state.dart';

final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  // 액세스 토큰이 만료되면 창 없이 다시 받고, 안 되면 로그아웃 상태로 돌립니다.
  client.onUnauthorized = () => ref.read(authServiceProvider).refresh();
  // 새로 받지 못하면 저장된 낡은 토큰을 지우고 로그아웃 상태로 돌립니다.
  client.onSessionExpired = () {
    ref.read(tokenStoreProvider).clear();
    ref.read(sessionProvider.notifier).expired();
  };
  return client;
});

final tokenStoreProvider = Provider<TokenStore>((ref) => const TokenStore());

final Provider<AuthService> authServiceProvider = Provider<AuthService>(
  (ref) =>
      AuthService(ref.watch(apiClientProvider), ref.watch(tokenStoreProvider)),
);

final cardApiProvider = Provider<CardApi>(
  (ref) => CardApi(ref.watch(apiClientProvider)),
);

final meApiProvider = Provider<MeApi>(
  (ref) => MeApi(ref.watch(apiClientProvider)),
);

final categoriesProvider = FutureProvider<List<ApiCategory>>(
  (ref) => ref.watch(cardApiProvider).categories(),
);

/// 내 관심 분야 이름을 서버 카테고리 id로 바꿉니다. 맞는 게 없으면 빈 목록(전체).
final interestCategoryIdsProvider = FutureProvider<List<int>>((ref) async {
  final interests = ref.watch(interestsProvider);
  final categories = await ref.watch(categoriesProvider.future);
  return [
    for (final c in categories)
      if (interests.contains(c.name)) c.id,
  ];
});

/// 숏츠 피드. 최신순으로 한 번에 50장을 가져옵니다.
/// TODO: 서버의 nextCursor로 이어 받기.
final shortsFeedProvider = FutureProvider<List<TriviaCard>>(
  (ref) => ref.watch(cardApiProvider).feed(limit: 50),
);

/// 섞기에 쓰는 난수. 테스트에서는 씨앗을 준 [Random]으로 바꿉니다.
final randomProvider = Provider<Random>((ref) => Random());

/// 숏츠 탭에 들어올 때마다 1씩 올라가, 숏츠 순서를 다시 섞게 합니다.
class ShortsShuffle extends Notifier<int> {
  @override
  int build() => 0;

  void reshuffle() => state++;
}

final shortsShuffleProvider = NotifierProvider<ShortsShuffle, int>(
  ShortsShuffle.new,
);

/// 화면에 보여 줄 숏츠 순서: 받아 온 카드를 섞은 것.
/// 앱을 켤 때, 숏츠 탭에 다시 들어올 때, 당겨서 새로고침할 때 새로 섞이고
/// 화면이 다시 그려지는 것만으로는 바뀌지 않습니다.
/// TODO: 서버가 무작위 순서의 엔드포인트를 주면 클라이언트 섞기를 없앱니다.
final shortsDeckProvider = FutureProvider<List<TriviaCard>>((ref) async {
  final cards = await ref.watch(shortsFeedProvider.future);
  ref.watch(shortsShuffleProvider);
  return [...cards]..shuffle(ref.read(randomProvider));
});

/// 홈의 "새로 올라온".
final newCardsProvider = FutureProvider<List<TriviaCard>>(
  (ref) => ref.watch(cardApiProvider).feed(limit: 20),
);

/// 홈의 "내 관심 분야"와 추천 카드를 고르는 후보. 관심 분야가 없으면 전체에서 가져옵니다.
final interestCardsProvider = FutureProvider<List<TriviaCard>>((ref) async {
  final ids = await ref.watch(interestCategoryIdsProvider.future);
  return ref.watch(cardApiProvider).feed(categories: ids, limit: 50);
});

/// 홈에서 무작위로 고른 카드: 추천 3장과 "내 관심 분야" 4장(서로 겹치지 않게).
class HomePicks {
  const HomePicks({this.recommended = const [], this.interests = const []});

  final List<TriviaCard> recommended;
  final List<TriviaCard> interests;
}

/// 새로고침할 때마다 1씩 올라가 홈의 무작위 카드를 새로 고르게 합니다.
class HomeShuffle extends Notifier<int> {
  @override
  int build() => 0;

  void reshuffle() => state++;
}

final homeShuffleProvider = NotifierProvider<HomeShuffle, int>(HomeShuffle.new);

/// 관심 분야 후보(없으면 새로 올라온 카드)에서 추천 3장과 관심 분야 4장을 무작위로 고릅니다.
/// 앱을 켤 때와 새로고침할 때 새로 고르고, 후보가 3장보다 많으면 직전과 다른 카드를 먼저 고릅니다.
class HomePicksNotifier extends Notifier<HomePicks> {
  List<String> _previous = const [];
  List<String> _interestIds = const [];
  var _round = -1;

  @override
  HomePicks build() {
    final round = ref.watch(homeShuffleProvider);
    final matched = ref.watch(interestCardsProvider).value ?? const [];
    final fresh = ref.watch(newCardsProvider).value ?? const [];
    final source = matched.isEmpty ? fresh : matched;
    // 같은 새로고침 안에서 목록만 새로 도착했을 때는 고른 카드를 유지합니다.
    if (round == _round && _previous.isNotEmpty) {
      final byId = {for (final c in source) c.id: c};
      if (_previous.every(byId.containsKey) &&
          _interestIds.every(byId.containsKey)) {
        return HomePicks(
          recommended: [for (final id in _previous) byId[id]!],
          interests: [for (final id in _interestIds) byId[id]!],
        );
      }
    }
    _round = round;
    final pool = [...source]..shuffle(ref.read(randomProvider));
    // 직전에 보여 준 카드는 뒤로 보내 되도록 다른 카드가 나오게 합니다.
    final ordered = [
      ...pool.where((c) => !_previous.contains(c.id)),
      ...pool.where((c) => _previous.contains(c.id)),
    ];
    final recommended = ordered.take(3).toList();
    final rest = [
      ...pool.where((c) => !recommended.contains(c)),
      ...recommended,
    ];
    final interests = rest.take(4).toList();
    if (recommended.isNotEmpty) {
      _previous = [for (final c in recommended) c.id];
      _interestIds = [for (final c in interests) c.id];
    }
    return HomePicks(recommended: recommended, interests: interests);
  }
}

final homePicksProvider = NotifierProvider<HomePicksNotifier, HomePicks>(
  HomePicksNotifier.new,
);

final trendingProvider = FutureProvider<List<TriviaCard>>(
  (ref) => ref.watch(cardApiProvider).trending(),
);

/// [period]는 week, month, all.
final topLikedProvider = FutureProvider.family<List<TriviaCard>, String>(
  (ref, period) => ref.watch(cardApiProvider).topLiked(period),
);

final searchResultsProvider = FutureProvider.family<List<TriviaCard>, String>(
  (ref, term) => ref.watch(cardApiProvider).search(term),
);

final cardDetailProvider = FutureProvider.family<TriviaCard, String>(
  (ref, id) => ref.watch(cardApiProvider).detail(id),
);
