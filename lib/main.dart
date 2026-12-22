import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/start_screen.dart';
import 'data/word_dictionary.dart';
import 'services/consent_service.dart';
import 'widgets/candy.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await WordDictionary.init();
  runApp(const MyApp());
  // Onay formu uygulama arayüzü açıldıktan sonra gösterilir; MobileAds da
  // yalnızca onay alındıktan sonra ConsentService içinde başlatılır.
  ConsentService.gatherConsent();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cubeword',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Baloo2',
        colorScheme: ColorScheme.fromSeed(seedColor: CandyColors.blue.face),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          titleTextStyle: candyText(24, weight: 800, color: kInk),
          contentTextStyle: candyText(17, weight: 600, color: kInk),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: kInk,
            textStyle: candyText(18),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: CandyColors.gold.face,
            foregroundColor: kInk,
            textStyle: candyText(18, weight: 800),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
      home: const StartScreen(),
    );
  }
}
