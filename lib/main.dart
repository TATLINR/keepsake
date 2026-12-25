import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'state/album_controller.dart';
import 'theme/album_themes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AlbumController();
  await controller.initialize();
  runApp(AniAlbumuApp(controller: controller));
}

class AniAlbumuApp extends StatelessWidget {
  const AniAlbumuApp({
    super.key,
    required this.controller,
  });

  final AlbumController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Keepsake',
      debugShowCheckedModeBanner: false,
      theme: AlbumThemes.buildAppTheme(),
      home: HomeScreen(controller: controller),
    );
  }
}
