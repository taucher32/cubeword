import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/game_language.dart';
import '../services/consent_service.dart';
import '../widgets/candy.dart';
import '../widgets/cube_pattern.dart';
import 'game_screen.dart';

class StartScreen extends StatefulWidget {
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen> {
  bool _isTitleSettled = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 120), () {
      if (mounted) {
        setState(() {
          _isTitleSettled = true;
        });
      }
    });
  }

  void _startGame(BuildContext context, GameLanguage language) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(language: language),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: CubePattern(
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Kısa ekranda süs küpleri kalkar; yine sığmazsa içerik kayar
                final showLoose = constraints.maxHeight >= 700;
                return SingleChildScrollView(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: 440,
                        minHeight: constraints.maxHeight,
                      ),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AnimatedTitle(isSettled: _isTitleSettled),
                          if (showLoose)
                            const _LooseCubes()
                          else
                            const SizedBox(height: 16),
                          _buildButtons(context),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tagline('Küpleri döndür, kelimeyi bul.', 22),
        const SizedBox(height: 10),
        SizedBox(
          height: 74,
          child: Candy(
            key: const Key('start-game'),
            colors: CandyColors.gold,
            radius: 25,
            depth: 7,
            onTap: () => _startGame(context, GameLanguage.tr),
            child: _buttonText('Başla', 30),
          ),
        ),
        const SizedBox(height: 24),
        _tagline('Rotate the cubes, find the word.', 20),
        const SizedBox(height: 10),
        SizedBox(
          height: 66,
          child: Candy(
            key: const Key('start-game-en'),
            colors: CandyColors.white,
            radius: 23,
            depth: 6,
            onTap: () => _startGame(context, GameLanguage.en),
            child: _buttonText('Start', 26),
          ),
        ),
        // Onay formu gerektiren bölgelerde (ör. AB) kullanıcı
        // tercihini buradan değiştirebilir.
        ValueListenableBuilder<bool>(
          valueListenable: ConsentService.privacyOptionsRequired,
          builder: (context, isRequired, _) {
            if (!isRequired) return const SizedBox.shrink();
            return const Padding(
              padding: EdgeInsets.only(top: 14),
              child: TextButton(
                key: Key('privacy-options'),
                onPressed: ConsentService.showPrivacyOptionsForm,
                child: Text(
                  'Gizlilik ayarları / Privacy settings',
                  textAlign: TextAlign.center,
                  style: TextStyle(decoration: TextDecoration.underline),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _tagline(String text, double size) => Text(
        text,
        textAlign: TextAlign.center,
        style: candyText(size, color: kInk),
      );

  Widget _buttonText(String text, double size) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: candyText(size, weight: 800)),
      );
}

class _AnimatedTitle extends StatelessWidget {
  const _AnimatedTitle({required this.isSettled});

  final bool isSettled;

  static const List<(String, CandyColors)> _letters = [
    ('C', CandyColors.blue),
    ('U', CandyColors.pink),
    ('B', CandyColors.gold),
    ('E', CandyColors.violet),
    ('W', CandyColors.gold),
    ('O', CandyColors.violet),
    ('R', CandyColors.blue),
    ('D', CandyColors.pink),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Cubeword',
      header: true,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
          decoration: BoxDecoration(
            color: kInk,
            borderRadius: BorderRadius.circular(34),
            boxShadow: const [
              BoxShadow(color: Color(0xFF0F0E30), offset: Offset(0, 8)),
            ],
          ),
          child: Column(
            children: [
              _row(context, 0),
              const SizedBox(height: 12),
              _row(context, 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int start) {
    return Row(
      children: [
        for (var i = start; i < start + 4; i++) ...[
          if (i > start) const SizedBox(width: 10),
          Expanded(
            child: AnimatedSlide(
              offset: isSettled ? Offset.zero : Offset(0, -5.0 - i * 0.16),
              duration: motion(context, 560 + i * 70),
              curve: Curves.bounceOut,
              child: AspectRatio(
                aspectRatio: 0.92,
                child: _LetterCube(
                  letter: _letters[i].$1,
                  colors: _letters[i].$2,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _LetterCube extends StatelessWidget {
  const _LetterCube({required this.letter, required this.colors});

  final String letter;
  final CandyColors colors;

  @override
  Widget build(BuildContext context) {
    return Candy(
      colors: colors,
      radius: 19,
      depth: 6,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: FittedBox(
          child: Text(
            letter,
            textScaler: TextScaler.noScaling,
            style: candyText(48, weight: 800),
          ),
        ),
      ),
    );
  }
}

/// Başlık ile düğmeler arasındaki dağınık süs küpleri.
class _LooseCubes extends StatelessWidget {
  const _LooseCubes();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 180,
        child: Stack(
          children: [
            _cube(const Alignment(-0.9, -0.5), 'K', CandyColors.violet, 80,
                -0.24),
            _cube(const Alignment(0.9, -0.8), 'O', CandyColors.blue, 92, 0.2),
            _cube(const Alignment(0.05, 0.9), 'A', CandyColors.pink, 70, 0.12),
          ],
        ),
      ),
    );
  }

  Widget _cube(Alignment alignment, String letter, CandyColors colors,
      double size, double angle) {
    return Align(
      alignment: alignment,
      child: Transform.rotate(
        angle: angle,
        child: SizedBox(
          width: size,
          height: size + 6,
          child: _LetterCube(letter: letter, colors: colors),
        ),
      ),
    );
  }
}
