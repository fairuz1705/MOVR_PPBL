import 'package:flutter/material.dart';
import 'welcome_page.dart';
import 'services/language_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LanguageService.instance.initLanguage();
  runApp(const MovrApp());
}

class MovrApp extends StatelessWidget {
  const MovrApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LanguageService.instance.localeNotifier,
      builder: (context, locale, child) {
        return MaterialApp(
          title: 'MOVR',
          theme: ThemeData(
            primaryColor: const Color(0xFF63A2BB),
            scaffoldBackgroundColor: Colors.white,
          ),
          home: const WelcomePage(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
