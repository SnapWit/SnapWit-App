import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/app.dart';
import 'state/app_state.dart';
import 'theme/app_font.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppFont.apply = (style) => GoogleFonts.notoSansKr(textStyle: style);
  final container = ProviderContainer();
  // 저장해 둔 로그인 정보가 있으면 첫 화면부터 로그인 상태로 시작합니다.
  await container.read(sessionProvider.notifier).restore();
  runApp(
    UncontrolledProviderScope(container: container, child: const SnapWitApp()),
  );
}
