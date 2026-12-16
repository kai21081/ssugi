import 'package:material_ui/material_ui.dart';

import '../features/home/presentation/home_screen.dart';

class KoreanPracticeApp extends StatelessWidget {
  const KoreanPracticeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '한글 연습장',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2E7D6B)),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
