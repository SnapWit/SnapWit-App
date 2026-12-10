/// 앱 전체가 함께 쓰는 상태. 로그인과 좋아요는 서버에 있고, 나머지는 서버가 붙기 전까지 메모리에만 둡니다.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../data/sample_data.dart';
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

  /// 앱을 켤 때 저장해 둔 토큰으로 로그인 상태를 되살립니다.
  Future<void> restore() async {
    if (await ref.read(authServiceProvider).restore()) {
      state = state.copyWith(loggedIn: true);
      unawaited(ref.read(libraryProvider.notifier).syncLikes());
    }
  }

  /// Google 로그인. 사용자가 창을 닫으면 false, 실패하면 예외를 던집니다.
  Future<bool> logIn() async {
    final ok = await ref.read(authServiceProvider).signIn();
    if (ok) {
      state = state.copyWith(loggedIn: true);
      unawaited(ref.read(libraryProvider.notifier).syncLikes());
    }
    return ok;
  }

  Future<void> logOut() async {
    state = state.copyWith(loggedIn: false);
    ref.read(libraryProvider.notifier).forgetLikes();
    await ref.read(authServiceProvider).signOut();
  }

  /// 토큰을 다시 받지 못했을 때.
  void expired() {
    state = state.copyWith(loggedIn: false);
    ref.read(libraryProvider.notifier).forgetLikes();
  }

  void setPaused(bool value) => state = state.copyWith(paused: value);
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

DateTime _daysAgo(int days, int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day - days, hour, minute);
}

/// 본 정보. 최신 것이 앞입니다.
class ViewedNotifier extends Notifier<List<ViewedEntry>> {
  @override
  // TODO: 서버 기록(GET /me/history)을 불러와 이어 붙입니다. 지금은 이번 실행에서 본 것만 있습니다.
  List<ViewedEntry> build() => [];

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

  void remove(ViewedEntry entry) => state = [...state.where((e) => e != entry)];

  void restore(ViewedEntry entry) =>
      state = [...state, entry]..sort((a, b) => b.at.compareTo(a.at));

  void clear() => state = [];
}

final viewedProvider = NotifierProvider<ViewedNotifier, List<ViewedEntry>>(
  ViewedNotifier.new,
);

class SolvedNotifier extends Notifier<List<SolvedEntry>> {
  var _nextId = 100;

  @override
  List<SolvedEntry> build() => [
    SolvedEntry(1, dailyQuestions[0], 'O', DateTime.now()),
    SolvedEntry(2, dailyQuestions[1], '당', DateTime.now()),
    SolvedEntry(3, dailyQuestions[2], 'O', _daysAgo(1, 20, 0)),
    SolvedEntry(4, dailyQuestions[3], 'X', _daysAgo(1, 20, 1)),
  ];

  void record(Question question, String answer) {
    if (!ref.read(sessionProvider).recording) return;
    final now = DateTime.now();
    final oldest = now.subtract(const Duration(days: historyKeepDays));
    state = [
      SolvedEntry(_nextId++, question, answer, now),
      ...state.where((e) => e.at.isAfter(oldest)),
    ].take(historyKeepCount).toList();
  }

  void remove(SolvedEntry entry) => state = [...state.where((e) => e != entry)];

  void restore(SolvedEntry entry) =>
      state = [...state, entry]..sort((a, b) => b.at.compareTo(a.at));

  void clear() => state = [];
}

final solvedProvider = NotifierProvider<SolvedNotifier, List<SolvedEntry>>(
  SolvedNotifier.new,
);

class InterestsNotifier extends Notifier<List<String>> {
  @override
  List<String> build() => ['동물', '음식', '예술', '역사'];

  void apply(List<String> fields) => state = [...fields];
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

class SourcesNotifier extends Notifier<Sources> {
  @override
  Sources build() => const Sources(portalSites, {
    'wikipedia.org': SourceZone.required,
    'encykorea.aks.ac.kr': SourceZone.recommended,
    'nasa.gov': SourceZone.recommended,
  });

  /// 직접 추가한 사이트와 필수·권유 선택을 모두 지웁니다.
  void clear() => state = const Sources(portalSites, {});

  void assign(String domain, SourceZone? zone) {
    final zones = {...state.zones};
    zone == null ? zones.remove(domain) : zones[domain] = zone;
    state = Sources(state.sites, zones);
  }

  /// 추가하지 못하면 이유를 돌려줍니다.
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

class InquiriesNotifier extends Notifier<List<Inquiry>> {
  @override
  List<Inquiry> build() => sampleInquiries;

  void send(String kind, String text, {String? cardId}) {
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
  }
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

/// 하루 퀴즈 진행. 5문제를 풀고, 광고를 보면 10문제를 더 풉니다.
class Quiz {
  const Quiz({this.answers = const [], this.bonus = false});

  final List<String> answers;
  final bool bonus;

  List<Question> get questions => [
    ...dailyQuestions,
    if (bonus) ...bonusQuestions,
  ];

  /// 지금 묶음(기본 5개 또는 추가 10개)의 시작 번호.
  int get roundStart => bonus ? dailyQuestions.length : 0;
  int get roundLength => questions.length - roundStart;
  bool get finished => answers.length >= questions.length;
  int get dailyDone => answers.length.clamp(0, dailyQuestions.length);

  bool correctAt(int index) => questions[index].accepts(answers[index]);
}

class QuizNotifier extends Notifier<Quiz> {
  @override
  Quiz build() => const Quiz();

  void answer(String value) {
    if (state.finished) return;
    ref
        .read(solvedProvider.notifier)
        .record(state.questions[state.answers.length], value);
    state = Quiz(answers: [...state.answers, value], bonus: state.bonus);
  }

  void unlockBonus() => state = Quiz(answers: state.answers, bonus: true);

  void reset() => state = const Quiz();
}

final quizProvider = NotifierProvider<QuizNotifier, Quiz>(QuizNotifier.new);
