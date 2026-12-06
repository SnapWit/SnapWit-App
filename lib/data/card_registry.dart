import 'models.dart';

/// 지금까지 서버에서 받은 카드. 목록 화면과 상세 화면이 id로 카드를 바로 찾아 쓸 수 있게 합니다.
final _known = <String, TriviaCard>{};

void rememberCards(Iterable<TriviaCard> cards) {
  for (final card in cards) {
    _known[card.id] = card;
  }
}

/// 아직 받지 못한 카드는 자리 표시 카드를 돌려줍니다.
TriviaCard cardById(String id) => _known[id] ?? TriviaCard.placeholder(id);

/// 받은 적 있는 카드만 돌려줍니다. 없으면 null.
TriviaCard? knownCard(String id) => _known[id];
