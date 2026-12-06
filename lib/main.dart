import 'package:flutter/material.dart';

import 'app_info.dart';
import 'screens/shell.dart';
import 'services/store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.load();
  runApp(const AttendanceApp());
}

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Store.instance.ui,
      builder: (context, _, __) {
        final st = Store.instance;
        final ur = st.bv('ur');
        final t = st.iv('theme');
        return MaterialApp(
          title: kAppName,
          debugShowCheckedModeBanner: false,
          themeMode: t == 1 ? ThemeMode.light : (t == 2 ? ThemeMode.dark : ThemeMode.system),
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          builder: (context, child) => Directionality(
            textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
            child: KeyedSubtree(key: ValueKey<bool>(ur), child: child!),
          ),
          home: const Shell(),
        );
      },
    );
  }
}
