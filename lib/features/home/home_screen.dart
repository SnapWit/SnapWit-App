import 'package:flutter/material.dart';

import '../../shared/app_logo.dart';
import '../../shared/placeholder_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(title: AppLogo());
}
