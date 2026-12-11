/// 앱 전체가 함께 쓰는 상태. 로그인한 사용자의 좋아요, 기록, 퀴즈, 문의, 관심 분야, 출처 설정은 서버에 있고,
/// 손님일 때만 이 기기 메모리에 둡니다(그룹은 아직 메모리).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/api_client.dart';
import '../data/card_registry.dart';
import '../data/api/me_api.dart' show SourcePref;
import '../data/models.dart';
import 'api_providers.dart';

/// 기록 보관 기간과 개수.
const historyKeepDays = 90;
const historyKeepCount = 500;

class Session {
  const Session({
    this.loggedIn = false,
    this.paused = false,
    this.darkMode = false,
  });

  final bool loggedIn;

  /// 기록 일시정지.
  final bool paused;
  final bool darkMode;

  bool get recording => loggedIn && !paused;

  Session copyWith({bool? loggedIn, bool? paused, bool? darkMode}) => Session(
    loggedIn: loggedIn ?? this.loggedIn,
    paused: paused ?? this.paused,
    darkMode: darkMode ?? this.darkMode,
  );
}

class SessionNotifier extends Notifier<Session> {
  @override
  Session build() => const Session();

  /// 로그인한 뒤 서버에 있는 내 데이터를 가져옵니다.
  void _loadMine() {
    unawaited(ref.read(libraryProvider.notifier).syncLikes());
    unawaited(_loadPaused());
    unawaited(ref.read(viewedProvider.notifier).load());
    unawaited(ref.read(solvedProvider.notifier).load());
    unawaited(ref.read(interestsProvider.notifier).load());
    unawaited(ref.read(sourcesProvider.notifier).load());
    unawaited(ref.read(inquiriesProvider.notifier).load());
    unawaited(ref.read(quizProvider.notifier).load());
  }

  Future<void> _loadPaused() async {
    try {
      final paused = await ref.read(meApiProvider).historyPaused();
      if (!ref.mounted) return;
      state = state.copyWith(paused: paused);
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 로그아웃하거나 토큰이 풀리면 이 기기에서 내 서버 데이터를 지웁니다(서버에는 남아 있어요).
  void _forgetMine() {
    ref.read(libraryProvider.notifier).forgetLikes();
    ref.read(viewedProvider.notifier).forget();
    ref.read(solvedProvider.notifier).forget();
    ref.read(inquiriesProvider.notifier).forget();
    ref.read(quizProvider.notifier).forget();
  }

  /// 앱을 켤 때 저장해 둔 토큰으로 로그인 상태를 되살립니다.
  Future<void> restore() async {
    if (await ref.read(authServiceProvider).restore()) {
      state = state.copyWith(loggedIn: true);
      _loadMine();
    }
  }

  /// Google 로그인. 사용자가 창을 닫으면 false, 실패하면 예외를 던집니다.
  Future<bool> logIn() async {
    final ok = await ref.read(authServiceProvider).signIn();
    if (ok) {
      state = state.copyWith(loggedIn: true);
      _loadMine();
    }
    return ok;
  }

  Future<void> logOut() async {
    state = state.copyWith(loggedIn: false, paused: false);
    _forgetMine();
    await ref.read(authServiceProvider).signOut();
  }

  /// 탈퇴: 서버에서 내 데이터를 모두 지우고 로그아웃합니다. 실패하면 예외를 던집니다.
  Future<void> deleteAccount() async {
    await ref.read(meApiProvider).deleteAccount();
    await logOut();
  }

  /// 토큰을 다시 받지 못했을 때.
  void expired() {
    state = state.copyWith(loggedIn: false, paused: false);
    _forgetMine();
  }

  /// 기록 일시정지. 로그인했으면 서버에도 저장하고, 실패하면 되돌리고 false를 돌려줍니다.
  Future<bool> setPaused(bool value) async {
    final was = state.paused;
    state = state.copyWith(paused: value);
    if (!state.loggedIn) return true;
    try {
      await ref.read(meApiProvider).setHistoryPaused(value);
      return true;
    } catch (_) {
      state = state.copyWith(paused: was);
      return false;
    }
  }

  void setDarkMode(bool value) => state = state.copyWith(darkMode: value);
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(
  SessionNotifier.new,
);

class Library {
  const Library(this.liked, this.groups);

  final List<String> liked;
  final List<CardGroup> groups;

  bool bookmarked(String cardId) =>
      groups.any((g) => g.cardIds.contains(cardId));
}

class LibraryNotifier extends Notifier<Library> {
  @override
  // TODO: 그룹도 서버(/me/groups)로 옮깁니다. 지금은 이 기기 메모리에만 있습니다.
  Library build() => const Library([], []);

  /// 서버 목록을 받는 동안 이 기기에서 바꾼 좋아요.
  final _changedWhileSyncing = <String, bool>{};

  void _setLiked(String cardId, bool liked) {
    _changedWhileSyncing[cardId] = liked;
    final rest = [...state.liked.where((id) => id != cardId)];
    state = Library(liked ? [...rest, cardId] : rest, state.groups);
  }

  /// 화면에 먼저 반영하고 서버에 알립니다. 서버가 실패하면 되돌리고 false를 돌려줍니다.
  Future<bool> toggleLike(String cardId) async {
    final api = ref.read(cardApiProvider);
    final was = state.liked.contains(cardId);
    _setLiked(cardId, !was);
    try {
      await (was ? api.unlike(cardId) : api.like(cardId));
      return true;
    } catch (_) {
      _setLiked(cardId, was);
      return false;
    }
  }

  /// 로그인한 뒤 서버의 좋아요 목록을 가져옵니다.
  Future<void> syncLikes() async {
    _changedWhileSyncing.clear();
    try {
      final cards = await ref.read(cardApiProvider).myLikes();
      final liked = {for (final c in cards) c.id};
      _changedWhileSyncing.forEach(
        (id, on) => on ? liked.add(id) : liked.remove(id),
      );
      state = Library([...liked], state.groups);
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 로그아웃하면 이 기기에서 좋아요 표시를 지웁니다(서버에는 남아 있어요).
  void forgetLikes() => state = Library(const [], state.groups);

  void _groups(List<CardGroup> groups) => state = Library(state.liked, groups);

  /// 탈퇴할 때 좋아요와 그룹을 모두 지웁니다.
  void clear() => state = const Library([], []);

  int addGroup(String name) {
    final id = state.groups.fold(0, (m, g) => g.id > m ? g.id : m) + 1;
    _groups([...state.groups, CardGroup(id, name, const [])]);
    return id;
  }

  void renameGroup(int id, String name) => _groups([
    for (final g in state.groups) g.id == id ? g.copyWith(name: name) : g,
  ]);

  void deleteGroup(int id) =>
      _groups([...state.groups.where((g) => g.id != id)]);

  /// 카드가 담길 그룹을 [groupIds]로 맞춥니다.
  void setCardGroups(String cardId, Set<int> groupIds) => _groups([
    for (final g in state.groups)
      g.copyWith(
        cardIds: groupIds.contains(g.id)
            ? [...g.cardIds.where((c) => c != cardId), cardId]
            : [...g.cardIds.where((c) => c != cardId)],
      ),
  ]);

  void removeFromGroup(int groupId, String cardId) => _groups([
    for (final g in state.groups)
      g.id == groupId
          ? g.copyWith(cardIds: [...g.cardIds.where((c) => c != cardId)])
          : g,
  ]);
}

final libraryProvider = NotifierProvider<LibraryNotifier, Library>(
  LibraryNotifier.new,
);

/// 서버 오류를 사용자에게 보여 줄 한 줄로.
String _messageOf(Object e) => e is ApiException ? e.message : '서버에 연결하지 못했어요';

/// 본 정보. 최신 것이 앞입니다. 로그인했으면 서버 기록(90일, 500개)을 가져옵니다.
class ViewedNotifier extends Notifier<List<ViewedEntry>> {
  @override
  List<ViewedEntry> build() => [];

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  /// 서버의 본 정보를 가져옵니다. 이 기기에서 방금 본 것은 앞에 남깁니다.
  Future<void> load() async {
    try {
      final items = await ref.read(meApiProvider).history();
      if (!ref.mounted) return;
      final known = {for (final e in items) e.cardId};
      final local = [
        ...state.where((e) => e.serverId == null && !known.contains(e.cardId)),
      ];
      // 이 기기에서 방금 본 것이 앞이고(이미 최신순), 서버 기록이 그 뒤를 잇습니다.
      state = [
        ...local,
        for (final h in items)
          ViewedEntry(h.cardId, h.viewedAt, serverId: h.id),
      ];
      // 카드 제목을 보여 주려고 아직 받지 못한 카드를 가져옵니다.
      final missing = {
        for (final h in items.take(30))
          if (knownCard(h.cardId) == null) h.cardId,
      };
      await Future.wait([
        for (final id in missing)
          ref
              .read(cardApiProvider)
              .detail(id)
              .then<void>((_) {}, onError: (_) {}),
      ]);
      if (!ref.mounted) return;
      // 카드가 도착했음을 화면에 알립니다.
      state = [...state];
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  void record(String cardId) {
    if (!ref.read(sessionProvider).recording) return;
    unawaited(ref.read(cardApiProvider).addHistory(cardId));
    final now = DateTime.now();
    final oldest = now.subtract(const Duration(days: historyKeepDays));
    state = [
      ViewedEntry(cardId, now),
      ...state.where((e) => e.cardId != cardId && e.at.isAfter(oldest)),
    ].take(historyKeepCount).toList();
  }

  /// 기록 하나를 지웁니다. 서버에 있는 기록이면 서버에서도 지웁니다.
  void remove(ViewedEntry entry) {
    state = [...state.where((e) => e != entry)];
    if (!_loggedIn) return;
    unawaited(() async {
      try {
        final api = ref.read(meApiProvider);
        if (entry.serverId != null) {
          await api.deleteHistory(entry.serverId!);
        } else {
          // 방금 이 기기에서 본 것은 서버 id를 모르니, 목록에서 같은 카드를 찾아 지웁니다.
          for (final h in await api.history()) {
            if (h.cardId == entry.cardId) await api.deleteHistory(h.id);
          }
        }
      } catch (_) {
        // 다음에 목록을 가져올 때 되살아납니다.
      }
    }());
  }

  void restore(ViewedEntry entry) =>
      state = [...state, entry]..sort((a, b) => b.at.compareTo(a.at));

  /// 이 기기와 서버의 본 정보를 모두 지웁니다.
  void clear() {
    state = [];
    if (_loggedIn) {
      unawaited(ref.read(meApiProvider).deleteAllHistory().catchError((_) {}));
    }
  }

  /// 로그아웃할 때 이 기기에서만 지웁니다(서버에는 남아 있어요).
  void forget() => state = [];
}

final viewedProvider = NotifierProvider<ViewedNotifier, List<ViewedEntry>>(
  ViewedNotifier.new,
);

/// 푼 문제. 로그인했으면 서버 기록(90일, 500개)을 가져옵니다.
class SolvedNotifier extends Notifier<List<SolvedEntry>> {
  var _nextId = 100;

  @override
  List<SolvedEntry> build() => [];

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  /// 서버가 채점해 저장한 푼 문제(정답과 해설 포함)를 가져옵니다.
  Future<void> load() async {
    try {
      final items = await ref.read(meApiProvider).attempts();
      if (!ref.mounted) return;
      state = [
        for (final a in items)
          SolvedEntry(
            _nextId++,
            Question(
              id: a.quizId,
              title: a.shortTitle,
              text: a.question,
              answers: [?a.correctAnswer],
              explanation: a.explanation ?? '',
              cardId: a.cardId,
              isOx: a.myAnswer == 'O' || a.myAnswer == 'X',
            ),
            a.myAnswer,
            a.solvedAt,
            serverId: a.id,
            verdict: a.correct,
          ),
      ];
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 이 기기에서만 푼 연습 문제를 기록합니다(서버 퀴즈는 서버가 기록합니다).
  void record(Question question, String answer) {
    if (!ref.read(sessionProvider).recording) return;
    final now = DateTime.now();
    final oldest = now.subtract(const Duration(days: historyKeepDays));
    state = [
      SolvedEntry(_nextId++, question, answer, now),
      ...state.where((e) => e.at.isAfter(oldest)),
    ].take(historyKeepCount).toList();
  }

  void remove(SolvedEntry entry) {
    state = [...state.where((e) => e != entry)];
    if (_loggedIn && entry.serverId != null) {
      unawaited(
        ref
            .read(meApiProvider)
            .deleteAttempt(entry.serverId!)
            .catchError((_) {}),
      );
    }
  }

  void restore(SolvedEntry entry) =>
      state = [...state, entry]..sort((a, b) => b.at.compareTo(a.at));

  /// 이 기기와 서버의 푼 문제를 모두 지웁니다.
  void clear() {
    state = [];
    if (_loggedIn) {
      unawaited(ref.read(meApiProvider).deleteAllAttempts().catchError((_) {}));
    }
  }

  void forget() => state = [];
}

final solvedProvider = NotifierProvider<SolvedNotifier, List<SolvedEntry>>(
  SolvedNotifier.new,
);

/// 관심 분야(분야 이름). 로그인했으면 서버에 저장하고, 손님이면 이 기기에만 둡니다.
class InterestsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ['동물', '음식', '예술', '역사'];

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  Future<void> load() async {
    try {
      final ids = await ref.read(meApiProvider).interests();
      final categories = await ref.read(categoriesProvider.future);
      if (!ref.mounted) return;
      state = [
        for (final c in categories)
          if (ids.contains(c.id)) c.name,
      ];
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 마지막 [apply]가 실패한 까닭을 사용자에게 보여 줄 문구. 성공하면 null.
  String? lastError;

  /// 서버에 없는 분야 이름은 서버에 저장되지 않습니다. 저장하지 못하면 false이고
  /// 까닭은 [lastError]에 담깁니다.
  Future<bool> apply(List<String> fields) async {
    final before = state;
    lastError = null;
    state = [...fields];
    if (!_loggedIn) return true;
    try {
      final categories = await ref.read(categoriesProvider.future);
      final ids = [
        for (final c in categories)
          if (fields.contains(c.name)) c.id,
      ];
      if (ids.length != fields.toSet().length) {
        final known = {for (final c in categories) c.name};
        final missing = [
          for (final f in fields.toSet())
            if (!known.contains(f)) f,
        ];
        throw ApiException(0, '서버에 없는 분야가 있어요: ${missing.join(', ')}');
      }
      await ref.read(meApiProvider).setInterests(ids);
      return true;
    } catch (e) {
      state = before;
      lastError = _interestsErrorText(e);
      // 분야 목록을 못 받아 둔 채로 굳지 않게, 다음 시도에서 다시 받습니다.
      ref.invalidate(categoriesProvider);
      return false;
    }
  }

  static String _interestsErrorText(Object e) {
    if (e is! ApiException) return '관심 분야를 저장하지 못했어요';
    if (e.isNetwork) return '${e.message}. 서버 주소와 연결을 확인해 주세요';
    if (e.status == 401) return '로그인이 풀려서 저장하지 못했어요. 다시 로그인해 주세요';
    if (e.status == 400) return '서버가 관심 분야를 받지 않았어요: ${e.message}';
    if (e.status >= 500) return '서버에 문제가 있어 저장하지 못했어요 (${e.status})';
    return '관심 분야를 저장하지 못했어요 (${e.status})';
  }
}

final interestsProvider = NotifierProvider<InterestsNotifier, List<String>>(
  InterestsNotifier.new,
);

enum SourceZone { required, recommended }

class Sources {
  const Sources(this.sites, this.zones);

  final List<SourceSite> sites;

  /// 도메인별 구역. 없으면 목록에만 있는 사이트입니다.
  final Map<String, SourceZone> zones;

  List<SourceSite> inZone(SourceZone zone) => [
    ...sites.where((s) => zones[s.domain] == zone),
  ];
}

/// 출처 설정. 로그인했으면 서버의 출처 목록과 내 필수·권유 설정을 씁니다.
class SourcesNotifier extends Notifier<Sources> {
  @override
  // 사이트 목록은 서버가 정합니다. 받아 오기 전·실패했을 때 서버가 읽지 않는 곳이 보이지 않게
  // 앱에 고정된 목록은 두지 않습니다.
  Sources build() => const Sources([], {
    'wikipedia.org': SourceZone.required,
    'encykorea.aks.ac.kr': SourceZone.recommended,
    'nasa.gov': SourceZone.recommended,
  });

  /// 도메인 → 서버 출처 id.
  final _ids = <String, int>{};

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  Future<void> load() async {
    try {
      final api = ref.read(meApiProvider);
      // 출처 목록은 손님도 받을 수 있고, 내 필수·권유 설정은 로그인했을 때만 있습니다.
      final sites = await api.sources();
      final prefs = _loggedIn ? await api.sourcePrefs() : const <SourcePref>[];
      if (!ref.mounted) return;
      _ids
        ..clear()
        ..addAll({for (final s in sites) s.domain: s.id});
      final byId = {for (final s in sites) s.id: s.domain};
      state = Sources(
        [for (final s in sites) SourceSite(s.name, s.domain)],
        _loggedIn
            ? {
                for (final p in prefs)
                  if (byId[p.sourceId] != null)
                    byId[p.sourceId]!: p.required
                        ? SourceZone.required
                        : SourceZone.recommended,
              }
            : state.zones,
      );
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 직접 추가한 사이트와 필수·권유 선택을 모두 지웁니다.
  void clear() => state = const Sources([], {});

  /// 사이트를 구역에 담거나(null이면 뺍니다). 서버에 저장하지 못하면 되돌리고 false.
  Future<bool> assign(String domain, SourceZone? zone) async {
    final before = state;
    final zones = {...state.zones};
    zone == null ? zones.remove(domain) : zones[domain] = zone;
    state = Sources(state.sites, zones);
    final id = _ids[domain];
    if (!_loggedIn || id == null) return true;
    try {
      final api = ref.read(meApiProvider);
      if (zone == null) {
        await api.removeSourcePref(id);
      } else {
        await api.setSourcePref(id, required: zone == SourceZone.required);
      }
      return true;
    } catch (_) {
      state = before;
      return false;
    }
  }

  /// 추가하지 못하면 이유를 돌려줍니다. 로그인했으면 검수 대기로 서버에도 보냅니다.
  String? addSite(String input) {
    final domain = input
        .trim()
        .toLowerCase()
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/+$'), '');
    if (!RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+(/\S*)?$').hasMatch(domain)) {
      return '도메인 형식을 확인해 주세요';
    }
    if (state.sites.any((s) => s.domain == domain)) return '이미 목록에 있어요';
    state = Sources([
      ...state.sites,
      SourceSite(domain, domain, custom: true),
    ], state.zones);
    if (_loggedIn) {
      unawaited(
        ref.read(meApiProvider).requestSource(domain).catchError((_) {}),
      );
    }
    return null;
  }

  void deleteSite(String domain) {
    state = Sources([
      ...state.sites.where((s) => s.domain != domain),
    ], {...state.zones}..remove(domain));
  }
}

final sourcesProvider = NotifierProvider<SourcesNotifier, Sources>(
  SourcesNotifier.new,
);

/// 문의. 로그인했으면 서버에 보내고 내 문의와 답변을 가져옵니다. 손님이면 이 기기에만 둡니다.
class InquiriesNotifier extends Notifier<List<Inquiry>> {
  @override
  List<Inquiry> build() => [];

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  static InquiryStatus _status(String s) => switch (s) {
    '답변' => InquiryStatus.answered,
    '해결' => InquiryStatus.resolved,
    _ => InquiryStatus.received,
  };

  Future<void> load() async {
    try {
      final items = await ref.read(meApiProvider).inquiries();
      if (!ref.mounted) return;
      state = [
        for (var i = 0; i < items.length; i++)
          Inquiry(
            id: i + 1,
            kind: items[i].type,
            text: items[i].body,
            status: _status(items[i].status),
            reply: items[i].reply,
            cardId: items[i].cardId,
          ),
      ];
    } catch (_) {
      // 다음에 다시 가져옵니다.
    }
  }

  /// 보냈으면 null, 보내지 못했으면 이유를 돌려줍니다.
  Future<String?> send(
    String kind,
    String text, {
    String? cardId,
    String? email,
  }) async {
    if (_loggedIn) {
      try {
        await ref
            .read(meApiProvider)
            .sendInquiry(kind, text, cardId: cardId, replyEmail: email);
      } catch (e) {
        return _messageOf(e);
      }
      await load();
      return null;
    }
    state = [
      Inquiry(
        id: state.length + 1,
        kind: kind,
        text: text,
        status: InquiryStatus.received,
        cardId: cardId,
      ),
      ...state,
    ];
    return null;
  }

  void forget() => state = [];
}

final inquiriesProvider = NotifierProvider<InquiriesNotifier, List<Inquiry>>(
  InquiriesNotifier.new,
);

class RecentSearchNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ['금성', '문어', '에펠탑'];

  void add(String term) =>
      state = [term, ...state.where((t) => t != term)].take(10).toList();
  void remove(String term) => state = [...state.where((t) => t != term)];
  void clear() => state = [];
}

final recentSearchProvider =
    NotifierProvider<RecentSearchNotifier, List<String>>(
      RecentSearchNotifier.new,
    );

/// 하루 퀴즈 진행. 서버의 오늘 문제를 풀고 서버가 채점합니다(하루 5문제, 광고를 보면 10문제 더).
/// 손님도 풀고 채점을 받지만, 기록과 하루 횟수는 로그인한 사용자만 쌓입니다.
class Quiz {
  const Quiz({
    this.questions = const [],
    this.answers = const [],
    this.verdicts = const [],
    this.bonus = false,
    this.loaded = false,
    this.loading = false,
    this.failed = false,
  });

  /// 서버가 준 오늘의 남은 문제. 채점이 끝난 문제에는 정답과 해설이 채워집니다.
  final List<Question> questions;
  final List<String> answers;

  /// 서버가 채점한 결과(문제 순서대로).
  final List<bool> verdicts;
  final bool bonus;
  final bool loaded;
  final bool loading;
  final bool failed;

  int get roundStart => 0;
  int get roundLength => questions.length;
  bool get finished => answers.length >= questions.length;

  bool correctAt(int index) => verdicts[index];
}

class QuizNotifier extends Notifier<Quiz> {
  @override
  Quiz build() => const Quiz();

  bool get _loggedIn => ref.read(sessionProvider).loggedIn;

  /// 서버에서 오늘의 문제를 받습니다.
  Future<void> load() async {
    state = const Quiz(loading: true);
    try {
      final today = await ref.read(meApiProvider).quizToday();
      if (!ref.mounted) return;
      state = Quiz(
        loaded: true,
        bonus: today.rewardClaimed,
        questions: [
          for (final q in today.quizzes)
            Question(
              id: q.id,
              title: q.shortTitle,
              text: q.question,
              answers: const [],
              explanation: '',
              cardId: q.cardId,
              isOx: q.isOx,
            ),
        ],
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = const Quiz(failed: true);
    }
  }

  /// 답을 냅니다. 기록했으면 null, 못 했으면 이유를 돌려줍니다.
  Future<String?> answer(String value) async {
    if (state.finished) return null;
    final index = state.answers.length;
    final question = state.questions[index];
    try {
      final api = ref.read(meApiProvider);
      final r = _loggedIn
          ? await api.attempt(question.id!, value)
          : await api.check(question.id!, value);
      if (!ref.mounted) return null;
      final graded = [...state.questions]
        ..[index] = question.graded(
          r.correctAnswer,
          r.explanation,
          cardId: r.cardId,
        );
      state = Quiz(
        loaded: true,
        questions: graded,
        answers: [...state.answers, value],
        verdicts: [...state.verdicts, r.correct],
        bonus: state.bonus,
      );
      if (_loggedIn) unawaited(ref.read(solvedProvider.notifier).load());
      return null;
    } catch (e) {
      return _messageOf(e);
    }
  }

  /// 보상형 광고를 본 뒤 10문제를 더 엽니다. 열었으면 null, 못 열었으면 이유.
  Future<String?> unlockBonus() async {
    if (!_loggedIn) return '로그인하면 10문제를 더 풀 수 있어요';
    try {
      await ref.read(meApiProvider).claimReward();
    } catch (e) {
      return _messageOf(e);
    }
    await load();
    return null;
  }

  /// 로그아웃할 때 서버 문제를 버립니다. 다음에 퀴즈를 열면 다시 받습니다.
  void forget() => state = const Quiz();
}

final quizProvider = NotifierProvider<QuizNotifier, Quiz>(QuizNotifier.new);
