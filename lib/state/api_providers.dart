/// 서버 API와 화면 사이를 잇는 provider.
library;

import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/api_client.dart';
import '../data/api/auth_service.dart';
import '../data/api/card_api.dart';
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

/// 홈의 "내 관심 분야"와 추천 카드. 관심 분야가 없으면 전체에서 가져옵니다.
final interestCardsProvider = FutureProvider<List<TriviaCard>>((ref) async {
  final ids = await ref.watch(interestCategoryIdsProvider.future);
  return ref.watch(cardApiProvider).feed(categories: ids, limit: 20);
});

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
