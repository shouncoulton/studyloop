import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

class StudyLoopApp extends StatelessWidget {
  const StudyLoopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'StudyLoop',
      theme: buildTheme(),
      routerConfig: appRouter,
    );
  }
}
