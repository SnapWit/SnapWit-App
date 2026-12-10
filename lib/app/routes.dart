abstract final class Routes {
  static const home = '/';
  static const shorts = '/shorts';
  static const quiz = '/quiz';
  static const history = '/history';
  static const settings = '/settings';

  // 탭 막대가 보이는 하위 화면
  static const cardList = '/list';
  static const viewed = '/history/viewed';
  static const solved = '/history/solved';
  static const account = '/settings/account';
  static const sources = '/settings/sources';
  static const inquiries = '/settings/inquiries';
  static const licenses = '/settings/licenses';
  static const privacy = '/settings/privacy';

  // 탭 막대 위에 덮이는 화면
  static const search = '/search';
  static const interests = '/interests';
  static const sourceSettings = '/sources';

  /// 좋아요 고정 그룹.
  static const likedGroup = 'like';

  static String card(String id) => '/card/$id';
  static String group(String id) => '/history/group/$id';
  static String inquiry({String? cardId}) =>
      cardId == null ? '/inquiry' : '/inquiry?card=$cardId';
}
