import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app/app.dart';
import 'theme/app_font.dart';

void main() {
  AppFont.apply = (style) => GoogleFonts.notoSansKr(textStyle: style);
  runApp(const ProviderScope(child: SnapWitApp()));
}
