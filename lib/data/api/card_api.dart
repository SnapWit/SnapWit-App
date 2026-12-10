import '../card_registry.dart';
import '../models.dart';
import 'api_client.dart';

class ApiCategory {
  const ApiCategory(this.id, this.name);

  final int id;
  final String name;
}

/// 카드와 좋아요 API (`/categories`, `/cards...`, `/me/likes`).
class CardApi {
  CardApi(this._api);

  final ApiClient _api;
  Map<int, String>? _names;

  Future<List<ApiCategory>> categories() async {
    final json = await _api.get('/categories') as List;
    final list = [
      for (final c in json.cast<Map<String, dynamic>>())
        ApiCategory(c['id'] as int, '${c['name']}'),
    ];
    _names = {for (final c in list) c.id: c.name};
    return list;
  }

  Future<Map<int, String>> _categoryNames() async {
    if (_names == null) await categories();
    return _names ?? const {};
  }

  Future<List<TriviaCard>> _cards(Iterable<dynamic> items) async {
    final names = await _categoryNames();
    final cards = [
      for (final item in items)
        TriviaCard.fromJson(item as Map<String, dynamic>, names),
    ];
    rememberCards(cards);
    return cards;
  }

  /// 최신순 카드 한 쪽. [categories]를 주면 그 분야만 보여 줍니다.
  Future<List<TriviaCard>> feed({
    List<int> categories = const [],
    int limit = 20,
  }) async {
    final json = await _api.get(
      '/cards',
      query: {'categories': categories, 'limit': limit},
    ) as Map<String, dynamic>;
    return _cards(json['items'] as List);
  }

  Future<List<TriviaCard>> trending({int limit = 10}) async => _cards(
    await _api.get('/cards/trending', query: {'limit': limit}) as List,
  );

  /// [period]는 week, month, all.
  Future<List<TriviaCard>> topLiked(String period, {int limit = 10}) async =>
      _cards(
        await _api.get(
          '/cards/top-liked',
          query: {'period': period, 'limit': limit},
        ) as List,
      );

  Future<List<TriviaCard>> search(String q, {int limit = 30}) async => _cards(
    await _api.get('/cards/search', query: {'q': q, 'limit': limit}) as List,
  );

  Future<List<TriviaCard>> related(String id, {int limit = 10}) async => _cards(
    await _api.get('/cards/$id/related', query: {'limit': limit}) as List,
  );

  Future<TriviaCard> detail(String id) async {
    final json = await _api.get('/cards/$id') as Map<String, dynamic>;
    final names = await _categoryNames();
    final card = TriviaCard.fromJson(
      json['card'] as Map<String, dynamic>,
      names,
      body: json['body'] as String?,
      tags: json['tags'] as List?,
      sources: json['sources'] as List?,
      images: json['images'] as List?,
    );
    rememberCards([card]);
    return card;
  }

  /// 조회수를 1 올립니다. 실패해도 화면에는 영향이 없습니다.
  Future<void> markViewed(String id) async {
    try {
      await _api.post('/cards/$id/view', auth: false);
    } catch (_) {}
  }

  /// 대표 그림을 못 받았다고 알립니다. 서버에 닿았으면 true, 실패해도 화면에는 영향이 없습니다.
  Future<bool> reportImage(String id) async {
    try {
      await _api.post('/cards/$id/image-report', auth: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 본문 그림 [n]을 못 받았다고 알립니다. 서버에 닿았으면 true.
  Future<bool> reportInlineImage(String id, int n) async {
    try {
      await _api.post('/cards/$id/images/$n/report', auth: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> like(String id) => _api.put('/cards/$id/like');
  Future<void> unlike(String id) => _api.delete('/cards/$id/like');

  Future<List<TriviaCard>> myLikes() async =>
      _cards(await _api.get('/me/likes') as List);

  /// 로그인한 사용자의 본 정보에 한 건 남깁니다(일시정지 중이면 서버가 무시).
  Future<void> addHistory(String cardId) async {
    try {
      await _api.post('/me/history', body: {'cardId': cardId});
    } catch (_) {}
  }
}
