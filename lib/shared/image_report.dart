import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/api/card_api.dart';
import '../state/api_providers.dart';

/// 그림 주소가 깨졌다는 서버 응답(없음 404, 사라짐 410, 접근 불가 403)인지.
/// 오프라인이나 시간 초과 같은 네트워크 오류는 그림이 깨진 게 아니므로 해당하지 않습니다.
bool isBrokenImageError(Object? error) =>
    error is HttpExceptionWithStatus &&
    const {403, 404, 410}.contains(error.statusCode);

/// 깨진 그림을 서버에 알립니다. 같은 그림은 앱을 켠 동안 한 번만, 알리는 데 성공했을 때만 기록하고
/// 실패하면 다음에 그림을 다시 그릴 때 또 시도합니다.
class ImageReporter {
  ImageReporter(this._api);

  final CardApi _api;
  final _sent = <String>{};
  final _sending = <String>{};

  /// 카드의 대표 그림을 못 받았을 때.
  void heroFailed(String cardId, Object? error) =>
      _report('hero/$cardId', error, () => _api.reportImage(cardId));

  /// 카드의 본문 그림 [n]을 못 받았을 때.
  void inlineFailed(String cardId, int n, Object? error) => _report(
    'inline/$cardId/$n',
    error,
    () => _api.reportInlineImage(cardId, n),
  );

  void _report(String key, Object? error, Future<bool> Function() send) {
    if (!isBrokenImageError(error)) return;
    if (_sent.contains(key) || !_sending.add(key)) return;
    send()
        .then((ok) {
          if (ok) _sent.add(key);
        })
        .whenComplete(() => _sending.remove(key));
  }
}

final imageReporterProvider = Provider<ImageReporter>(
  (ref) => ImageReporter(ref.watch(cardApiProvider)),
);
