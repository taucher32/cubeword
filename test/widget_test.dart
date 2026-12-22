import 'package:cubeword/data/word_dictionary.dart';
import 'package:cubeword/main.dart';
import 'package:cubeword/models/game_language.dart';
import 'package:cubeword/providers/game_provider.dart';
import 'package:cubeword/screens/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const _submit = Key('submit-word');
const _next = Key('next-round');

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

GameProvider _provider(WidgetTester tester) =>
    tester.element(find.byKey(const Key('score-text'))).read<GameProvider>();

Future<void> _solve(WidgetTester tester) async {
  final provider = _provider(tester);
  for (var col = 0; col < provider.targetLength; col++) {
    for (var turn = 0; turn < provider.targetRotationCountAt(col); turn++) {
      await tester.tap(find.byKey(Key('cell-0-$col')));
      await tester.pump();
    }
    await tester.tap(find.byKey(Key('cell-1-$col')));
    await tester.pump();
  }
}

void main() {
  setUpAll(WordDictionary.init);

  testWidgets('target is hidden and appears after correct guess',
      (tester) async {
    _setSize(tester, const Size(390, 844));
    await tester.pumpWidget(const MyApp());

    expect(find.bySemanticsLabel('Cubeword'), findsOneWidget);
    expect(find.byKey(const Key('start-game')), findsOneWidget);

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-game')));
    await tester.pumpAndSettle();

    expect(find.text('Hedef Kelime'), findsOneWidget);
    expect(find.text('?'), findsWidgets);
    expect(find.text('Tur 1'), findsOneWidget);

    final provider = _provider(tester);
    await _solve(tester);
    await tester.tap(find.byKey(_submit));
    await tester.pump();

    expect(find.text('?'), findsNothing);
    expect(find.textContaining('Doğru kelime: ${provider.targetWord}'),
        findsOneWidget);
  });

  testWidgets('main button follows the round: submit, next, skip',
      (tester) async {
    _setSize(tester, const Size(390, 844));
    await tester.pumpWidget(
        const MaterialApp(home: GameScreen(language: GameLanguage.tr)));
    await tester.pumpAndSettle();
    final provider = _provider(tester);

    // Eksik gönderim reddedilir ve satırı sallar
    await tester.tap(find.byKey(_submit));
    expect(provider.rejectTick, 1);

    await _solve(tester);
    await tester.tap(find.byKey(_submit));
    await tester.pump();
    expect(provider.lastPoints, provider.targetLength * 10);

    // Çift dokunuş kutlamayı atlayıp yeni tura geçirmemeli
    await tester.tap(find.byKey(_next));
    await tester.pump();
    expect(provider.level, 1);

    await tester.pumpAndSettle();
    await tester.tap(find.byKey(_next));
    await tester.pumpAndSettle();
    expect(provider.level, 2);
    expect(find.byKey(_submit), findsOneWidget);

    // Hak bitene kadar çevirmek hedefi kaçırır, tur kilitlenir
    for (var i = 0; i < 6 && !provider.isRoundStuck; i++) {
      await tester.tap(find.byKey(const Key('cell-0-0')));
      await tester.pump();
    }
    expect(provider.isRoundStuck, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Turu Pas Geç'), findsOneWidget);
    await tester.tap(find.byKey(_next));
    await tester.pumpAndSettle();
    expect(provider.level, 3);
  });

  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(800, 1200)
  ]) {
    for (final scale in const [1.0, 2.0]) {
      testWidgets('fits ${size.width}x${size.height} at text scale $scale',
          (tester) async {
        _setSize(tester, size);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

        // Taşma olursa flutter_test hatayı kendisi yakalayıp testi düşürür
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('start-game-en')));
        await tester.tap(find.byKey(const Key('start-game-en')));
        await tester.pumpAndSettle();
        final provider = _provider(tester);

        for (var round = 1; round <= 9; round++) {
          for (var col = 0; col < provider.targetLength; col++) {
            while (provider.grid[0][col]!.currentLetter !=
                provider.targetWord[col]) {
              provider.rotateCube(0, col);
            }
            provider.dropCube(col);
          }
          provider.submitWord();
          expect(provider.isTargetRevealed, isTrue);
          await tester.pump(const Duration(milliseconds: 900));
          provider.nextRound();
          await tester.pump(const Duration(milliseconds: 900));
        }
        await tester.ensureVisible(find.byKey(_submit));
        await tester.pump();
        expect(find.byKey(_submit).hitTestable(), findsOneWidget);
      });
    }
  }

  testWidgets('reduced motion shows the final state at once', (tester) async {
    _setSize(tester, const Size(390, 844));
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(390, 844), disableAnimations: true),
        child: GameScreen(language: GameLanguage.tr),
      ),
    ));
    await tester.pumpAndSettle();
    final provider = _provider(tester);
    await _solve(tester);
    await tester.tap(find.byKey(_submit));
    await tester.pump();
    expect(find.text('${provider.score}'), findsOneWidget);
  });
}
