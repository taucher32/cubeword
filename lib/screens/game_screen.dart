import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/cube.dart';
import '../models/game_language.dart';
import '../providers/game_provider.dart';
import '../services/ad_service.dart';
import '../widgets/candy.dart';
import '../widgets/confetti.dart';
import '../widgets/cube_pattern.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.language});

  final GameLanguage language;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final AdService _adService = AdService();
  bool _adReady = false;

  @override
  void initState() {
    super.initState();
    _adService.loadRewardedAd(onStateChanged: _onAdStateChanged);
  }

  void _onAdStateChanged(bool ready) {
    if (mounted) setState(() => _adReady = ready);
  }

  @override
  void dispose() {
    _adService.dispose();
    super.dispose();
  }

  // Yeşil, turuncu ve kırmızı kullanılmaz: kelime satırındaki doğru/yanlış
  // renkleriyle karışır.
  static const List<CandyColors> _cubePalette = [
    CandyColors.blue,
    CandyColors.violet,
    CandyColors.pink,
  ];

  static const double _cellGap = 6;
  static const double _cubeDepth = 5;

  // Ekran kenarı (12×2), tepsi iç boşluğu (12×2) ve sütun araları çıkarılıp
  // kalan genişlik 6 sütuna bölünür.
  double _cubeSize(double width) {
    const gaps = 48 + _cellGap * (GameProvider.cols - 1);
    return ((width - gaps) / GameProvider.cols).clamp(36.0, 58.0);
  }

  CandyColors _cubeColors(Cube cube, int col) {
    switch (cube.type) {
      case CubeType.hint:
        // İpucu küpü hedefe bedava atlar, hakkı bitse de sönük görünmez
        return CandyColors.sky;
      case CubeType.joker:
        return cube.canRotate ? CandyColors.gold : CandyColors.spent;
      case CubeType.normal:
        return cube.canRotate
            ? _cubePalette[col % _cubePalette.length]
            : CandyColors.spent;
    }
  }

  CandyColors _wordRowColors(String state) {
    switch (state) {
      case 'correct':
        return CandyColors.green;
      case 'present':
        return CandyColors.orange;
      default:
        return CandyColors.red;
    }
  }

  Color _difficultyColor(int tier) {
    switch (tier) {
      case 1:
        return const Color(0xFFFF9D2E);
      case 2:
        return const Color(0xFFFF9A9A);
      default:
        return const Color(0xFF8EE07A);
    }
  }

  Future<void> _showStatsDialog(BuildContext ctx, GameProvider provider) async {
    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        title: Text(provider.statsDialogTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _statRow(Icons.emoji_events, provider.labelTotalScore,
                '${provider.score}', Colors.amber.shade700),
            _statRow(Icons.military_tech, provider.labelHighScore,
                '${provider.highScore}', Colors.deepOrange),
            _statRow(Icons.flag, provider.labelRoundsPlayed,
                '${provider.level}', Colors.blue),
            _statRow(Icons.check_circle, provider.labelTargetWords,
                '${provider.targetWordsFound}', Colors.green),
            _statRow(Icons.local_fire_department, provider.labelBestCombo,
                '${provider.bestCombo}', Colors.orange),
            _statRow(Icons.rotate_right, provider.labelTotalRotations,
                '${provider.totalRotationsUsed}', Colors.purple),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(enableFeedback: false),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              provider.resetGame();
            },
            child: Text(provider.newGameLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(enableFeedback: false),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              Navigator.of(ctx).pop();
            },
            child: Text(provider.exitLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmResetGame(
      BuildContext ctx, GameProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        scrollable: true,
        title: Text(provider.resetConfirmTitle),
        content: Text(provider.resetConfirmMessage),
        actions: [
          TextButton(
            style: TextButton.styleFrom(enableFeedback: false),
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(provider.cancelLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(enableFeedback: false),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(provider.resetLabel),
          ),
        ],
      ),
    );
    if (confirmed == true) provider.resetGame();
  }

  Widget _statRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(label)),
          Text(value, style: candyText(20, weight: 800)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<GameProvider>(
      create: (_) => GameProvider(language: widget.language),
      child: Builder(
        builder: (context) => PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            _showStatsDialog(context, context.read<GameProvider>());
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark,
            child: Scaffold(
              body: Consumer<GameProvider>(
                builder: (context, provider, _) => CubePattern(
                  tier: provider.difficultyTier,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      SafeArea(child: _buildBody(context, provider)),
                      if (provider.isTargetRevealed)
                        Confetti(key: ValueKey('confetti-${provider.level}')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, GameProvider provider) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Kısa ekranda parçalar küçülür; yine sığmazsa içerik kayar.
        final compact = constraints.maxHeight < 700;
        final width = math.min(constraints.maxWidth, 480.0);
        final cubeSize = _cubeSize(width);
        final sections = [
          _buildTopBar(context, provider),
          _buildInfoPanel(context, provider, compact),
          _buildTarget(context, provider, cubeSize, compact),
          _buildTray(context, provider, cubeSize, compact),
          Container(
            constraints: BoxConstraints(minHeight: compact ? 38 : 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Semantics(
              liveRegion: true,
              child: Text(
                provider.statusMessage,
                key: const Key('status-text'),
                textAlign: TextAlign.center,
                style: candyText(compact ? 16 : 18, color: kInk),
              ),
            ),
          ),
          _buildActions(context, provider, compact),
        ];
        return SingleChildScrollView(
          child: Center(
            child: Container(
              width: width,
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              padding: EdgeInsets.fromLTRB(12, 8, 12, compact ? 8 : 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final (i, section) in sections.indexed) ...[
                    if (i > 0) SizedBox(height: compact ? 6 : 10),
                    section,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, GameProvider provider) {
    return Row(
      children: [
        _iconButton(Icons.arrow_back_ios_new_rounded, provider.backTooltip,
            () => _showStatsDialog(context, provider)),
        const SizedBox(width: 10),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('Cubeword',
                style: candyText(25, weight: 800, color: kInk)),
          ),
        ),
        const SizedBox(width: 8),
        _iconButton(
          provider.isSoundEnabled
              ? Icons.volume_up_rounded
              : Icons.volume_off_rounded,
          provider.isSoundEnabled
              ? provider.muteSoundTooltip
              : provider.unmuteSoundTooltip,
          provider.toggleSound,
        ),
        const SizedBox(width: 8),
        _iconButton(Icons.bar_chart_rounded, provider.statisticsTooltip,
            () => _showStatsDialog(context, provider)),
        const SizedBox(width: 8),
        _iconButton(Icons.refresh_rounded, provider.resetGameTooltip,
            () => _confirmResetGame(context, provider)),
      ],
    );
  }

  Widget _iconButton(IconData icon, String tooltip, VoidCallback onTap) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: SizedBox(
        width: 44,
        height: 48,
        child: Candy(
          colors: CandyColors.white,
          radius: 16,
          depth: 4,
          semanticLabel: tooltip,
          onTap: onTap,
          child: Icon(icon, size: 24),
        ),
      ),
    );
  }

  Widget _buildInfoPanel(
      BuildContext context, GameProvider provider, bool compact) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          height: compact ? 68 : 84,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            boxShadow: const [
              BoxShadow(color: Color(0x331B1A4B), offset: Offset(0, 5)),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: _fit(
                  Alignment.centerLeft,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${provider.roundLabel} ${provider.level}',
                        key: const Key('score-text'),
                        style: candyText(22, weight: 800, color: kInk),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: _difficultyColor(provider.difficultyTier),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(provider.difficultyLabel,
                            style: candyText(14, color: kInk)),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _fit(
                  Alignment.center,
                  Column(
                    children: [
                      Text(provider.scoreLabel,
                          style: candyText(14, color: kInk)),
                      // Skor yeni değere sayarak ulaşır
                      TweenAnimationBuilder<int>(
                        tween: IntTween(
                            begin: provider.score, end: provider.score),
                        duration: motion(context, 800),
                        builder: (_, value, __) => Text(
                          '$value',
                          style: candyText(38, weight: 800, color: kInk),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _fit(Alignment.centerRight, _buildCombo(provider)),
              ),
            ],
          ),
        ),
        if (provider.isTargetRevealed)
          Positioned(
            bottom: compact ? -13 : -11,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: motion(context, 700),
              curve: Curves.easeOutBack,
              builder: (_, v, child) => Transform.translate(
                // Yol kısa: harf kutuları bu rozetin üstüne çizilir
                offset: Offset(0, 36 * (1 - v)),
                child: Transform.scale(scale: 0.4 + 0.6 * v, child: child),
              ),
              child: Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 16, vertical: compact ? 0 : 2),
                decoration: BoxDecoration(
                  color: CandyColors.green.face,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '+${provider.lastPoints}',
                  textScaler: TextScaler.noScaling,
                  style: candyText(compact ? 16 : 20,
                      weight: 800, color: Colors.white),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _fit(Alignment alignment, Widget child) =>
      FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);

  Widget _buildCombo(GameProvider provider) {
    final multiplier = provider.comboMultiplier;
    final (face, ink) = switch (multiplier) {
      3 => (CandyColors.red.face, Colors.white),
      2 => (CandyColors.gold.face, kInk),
      _ => (const Color(0xFFE6E6F2), kInk),
    };
    return _Pulse(
      active: multiplier > 1,
      period: Duration(milliseconds: multiplier == 3 ? 700 : 1400),
      child: Container(
        constraints: const BoxConstraints(minWidth: 88),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration:
            BoxDecoration(color: face, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Text('×$multiplier', style: candyText(26, weight: 800, color: ink)),
            Text(provider.comboLabel, style: candyText(14, color: ink)),
          ],
        ),
      ),
    );
  }

  Widget _buildTarget(BuildContext context, GameProvider provider,
      double cubeSize, bool compact) {
    final revealed = provider.isTargetRevealed;
    final letters = provider.targetMask.split('');
    final translation = provider.targetTranslation;
    return Column(
      children: [
        Text(provider.targetWordLabel,
            style: candyText(compact ? 16 : 18, color: kInk)),
        SizedBox(height: compact ? 2 : 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, letter) in letters.indexed)
              Padding(
                padding: EdgeInsets.only(left: i == 0 ? 0 : _cellGap),
                child: _hop(
                  context,
                  play: revealed,
                  index: i,
                  child: SizedBox(
                    width: cubeSize,
                    height: cubeSize + _cubeDepth,
                    child: Candy(
                      colors: letter == '*'
                          ? CandyColors.white
                          : revealed
                              ? CandyColors.green
                              : CandyColors.gold,
                      radius: 15,
                      depth: _cubeDepth,
                      child: _letter(letter == '*' ? '?' : letter, cubeSize,
                          color:
                              letter == '*' ? const Color(0xFF6A68A0) : null),
                    ),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(
          height: compact ? 22 : 28,
          child: translation == null
              ? null
              : _fit(
                  Alignment.center,
                  Text(
                    translation,
                    key: const Key('target-translation'),
                    style: candyText(20, color: kInk),
                  ),
                ),
        ),
      ],
    );
  }

  // Küp içindeki harf kutuya göre boyutlanır; sistem yazı ölçeği taşırmasın.
  Widget _letter(String text, double cubeSize, {Color? color}) => Text(
        text,
        textScaler: TextScaler.noScaling,
        style: candyText(cubeSize * 0.56, weight: 800, color: color),
      );

  Widget _buildTray(BuildContext context, GameProvider provider,
      double cubeSize, bool compact) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, compact ? 8 : 12, 12, compact ? 10 : 16),
      decoration: BoxDecoration(
        color: kInk,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0xFF0F0E30), offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        children: [
          _fit(
            Alignment.center,
            Text(provider.boardHintText,
                style: candyText(15, color: Colors.white)),
          ),
          SizedBox(height: compact ? 5 : 8),
          _buildRow(context, provider, GameProvider.spawnRow, cubeSize),
          SizedBox(height: compact ? 7 : 11),
          Semantics(
            key: const Key('word-row-text'),
            container: true,
            explicitChildNodes: true,
            label: '${provider.wordRowLabel}: ${provider.currentWord}',
            // Her reddedilen gönderimde hedef bir artar, satır bir tur sallanır
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                begin: provider.rejectTick.toDouble(),
                end: provider.rejectTick.toDouble(),
              ),
              duration: motion(context, 400),
              builder: (_, v, child) => Transform.translate(
                offset: Offset(math.sin((v % 1) * math.pi * 4) * 9, 0),
                child: child,
              ),
              child:
                  _buildRow(context, provider, GameProvider.wordRow, cubeSize),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(
      BuildContext context, GameProvider provider, bool compact) {
    final revealed = provider.isTargetRevealed;
    final advances = revealed || provider.isRoundStuck;
    return Column(
      children: [
        SizedBox(
          height: compact ? 58 : 72,
          width: double.infinity,
          // "Gönder"e çift dokunuş kutlamayı atlayıp yeni tura geçirmesin diye
          // düğme, hedef bulunduktan kısa süre sonra dokunuş kabul eder.
          child: TweenAnimationBuilder<double>(
            key: ValueKey('primary-$revealed-${provider.level}'),
            tween: Tween(begin: revealed ? 0 : 1, end: 1),
            duration: const Duration(milliseconds: 700),
            builder: (_, v, __) => Candy(
              key: Key(advances ? 'next-round' : 'submit-word'),
              colors: revealed
                  ? CandyColors.green
                  : advances
                      ? CandyColors.pink
                      : CandyColors.gold,
              radius: 24,
              depth: 7,
              onTap: v < 1
                  ? null
                  : advances
                      ? provider.nextRound
                      : provider.submitWord,
              child: _buttonText(
                revealed
                    ? provider.nextRoundLabel
                    : advances
                        ? provider.skipRoundLabel
                        : provider.submitWordLabel,
                27,
              ),
            ),
          ),
        ),
        SizedBox(height: compact ? 6 : 10),
        // Hedef bulununca gizlenir ama yeri korunur, düğme yerinden oynamaz
        Visibility(
          visible: !revealed,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: SizedBox(
            height: 50,
            child: Row(
              children: [
                Expanded(
                  child: Candy(
                    key: const Key('clear-word-row'),
                    colors: CandyColors.white,
                    depth: 4,
                    onTap: provider.clearWordRow,
                    child: _buttonText(provider.clearRowLabel, 17),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Candy(
                    colors: CandyColors.white,
                    depth: 4,
                    enabled: _adReady,
                    onTap: () => _adService.showRewardedAd(
                      onRewarded: () {
                        if (mounted) {
                          context.read<GameProvider>().addBonusRotations(3);
                        }
                      },
                      onStateChanged: _onAdStateChanged,
                    ),
                    child: _buttonText(
                      _adReady
                          ? provider.adWatchLabel(3)
                          : provider.adLoadingLabel,
                      17,
                      icon: Icons.play_arrow_rounded,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buttonText(String text, double size, {IconData? icon}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: _fit(
        Alignment.center,
        Row(
          children: [
            if (icon != null)
              Icon(icon, size: 24, color: CandyColors.pink.face),
            Text(text, style: candyText(size, weight: size > 20 ? 800 : 700)),
          ],
        ),
      ),
    );
  }

  // Hedef bulununca harfler soldan sağa sırayla zıplar.
  Widget _hop(
    BuildContext context, {
    required bool play,
    required int index,
    required Widget child,
  }) {
    final total = 600 + index * 90;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: play ? 1 : 0, end: play ? 1 : 0),
      duration: play ? motion(context, total) : Duration.zero,
      curve: Interval(index * 90 / total, 1),
      builder: (_, v, child) => Transform.translate(
        offset: Offset(0, -22 * math.sin(v * math.pi)),
        child: child,
      ),
      child: child,
    );
  }

  Widget _buildRow(
      BuildContext context, GameProvider provider, int row, double cubeSize) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var col = 0; col < GameProvider.cols; col++)
          Padding(
            padding: EdgeInsets.only(left: col == 0 ? 0 : _cellGap),
            child: SizedBox(
              width: cubeSize,
              height: cubeSize + _cubeDepth,
              child: row == GameProvider.wordRow
                  ? _buildWordCell(context, provider, col, cubeSize)
                  : _buildSpawnCell(provider, col, cubeSize),
            ),
          ),
      ],
    );
  }

  Widget _emptyCell({
    required Key key,
    required String label,
    required bool playable,
    VoidCallback? onTap,
  }) {
    return Semantics(
      label: label,
      button: onTap != null,
      onTap: onTap,
      child: GestureDetector(
        key: key,
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: _cubeDepth),
          decoration: BoxDecoration(
            color: onTap != null
                ? const Color(0xFF24235A)
                : playable
                    ? const Color(0xFF2D2C66)
                    : const Color(0xFF211F54),
            borderRadius: BorderRadius.circular(15),
            border: onTap == null
                ? null
                : Border.all(color: const Color(0xFF8F8DD6), width: 2.5),
          ),
        ),
      ),
    );
  }

  Widget _buildSpawnCell(GameProvider provider, int col, double cubeSize) {
    const row = GameProvider.spawnRow;
    final cube = provider.grid[row][col];
    final label = _cellSemanticsLabel(provider, col, cube, false);
    if (cube == null) {
      return _emptyCell(
        key: Key('cell-$row-$col'),
        label: label,
        playable: provider.isPlayableCol(col),
      );
    }
    final special = switch (cube.type) {
      CubeType.joker => Icons.star_rounded,
      CubeType.hint => Icons.lightbulb_rounded,
      CubeType.normal => null,
    };
    return Candy(
      key: Key('cell-$row-$col'),
      colors: _cubeColors(cube, col),
      radius: 15,
      depth: _cubeDepth,
      semanticLabel: label,
      onTap: () => provider.rotateCube(row, col),
      wrapSurface: (surface) => _cubeFlip(
        flipKey: ValueKey(
            'f-${provider.level}-$col-${provider.rollTickAt(row, col)}'),
        child: surface,
      ),
      child: Stack(
        children: [
          Align(
            alignment: const Alignment(0, -0.35),
            child: _letter(cube.currentLetter, cubeSize),
          ),
          if (special != null)
            Positioned(
              left: 3,
              top: 2,
              child: Icon(special, size: cubeSize * 0.27),
            ),
          if (cube.type != CubeType.hint)
            Positioned(
              left: 0,
              right: 0,
              bottom: cubeSize * 0.09,
              child: Center(child: _rotationsLeft(provider, cube, cubeSize)),
            ),
        ],
      ),
    );
  }

  // Kalan dönüş hakkı: 6'ya kadar nokta, reklam bonusuyla aşılırsa rakam.
  Widget _rotationsLeft(GameProvider provider, Cube cube, double cubeSize) {
    final left = cube.rotationLimit;
    if (left > 6) {
      return Text('$left',
          textScaler: TextScaler.noScaling,
          style: candyText(cubeSize * 0.25, weight: 800).copyWith(height: 0.8));
    }
    final total = math.max(left, provider.rotationsPerCube);
    final dot = cubeSize * 0.095;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          Builder(
            builder: (context) => Container(
              width: dot,
              height: dot,
              margin: EdgeInsets.symmetric(horizontal: dot * 0.25),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: IconTheme.of(context)
                    .color
                    ?.withValues(alpha: i < left ? 1 : 0.3),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWordCell(
      BuildContext context, GameProvider provider, int col, double cubeSize) {
    const row = GameProvider.wordRow;
    final cube = provider.grid[row][col];
    final label = _cellSemanticsLabel(provider, col, cube, true);
    if (cube == null) {
      final playable = provider.isPlayableCol(col);
      return _emptyCell(
        key: Key('cell-$row-$col'),
        label: label,
        playable: playable,
        onTap: playable ? () => provider.dropCube(col) : null,
      );
    }
    final state = provider.wordRowCellState(col);
    return _hop(
      context,
      play: provider.isTargetRevealed,
      index: col,
      // Küp üst satırdan düşerek yerine oturur
      child: TweenAnimationBuilder<double>(
        key: ValueKey('d-${provider.level}-${provider.rollTickAt(row, col)}'),
        tween: Tween(begin: 0, end: 1),
        duration: motion(context, 380),
        curve: Curves.bounceOut,
        builder: (_, v, child) => Transform.translate(
          offset: Offset(0, -(cubeSize + 16) * (1 - v)),
          child: child,
        ),
        child: Semantics(
          label: label,
          child: ExcludeSemantics(
            child: Candy(
              key: Key('cell-$row-$col'),
              colors: _wordRowColors(state),
              radius: 15,
              depth: _cubeDepth,
              child: Stack(
                children: [
                  Center(child: _letter(cube.currentLetter, cubeSize)),
                  // Renk körü dostu durum ikonu
                  Positioned(
                    right: 3,
                    top: 2,
                    child:
                        Icon(_wordRowStateIcon(state), size: cubeSize * 0.28),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Küpün tamamını çapraz eksende yuvarlar: çıkan yüz 0°→90°, giren yüz
  // -90°→0° (AnimatedSwitcher çıkan çocukta anim'i 1→0 oynatır).
  Widget _cubeFlip({required Key flipKey, required Widget child}) {
    return AnimatedSwitcher(
      duration: motion(context, 200),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, anim) {
        final isIncoming = child.key == flipKey;
        return AnimatedBuilder(
          animation: anim,
          child: child,
          builder: (context, child) {
            final angle =
                (1 - anim.value) * math.pi / 2 * (isIncoming ? -1 : 1);
            return Transform(
              alignment: Alignment.center,
              // Dokunma alanını dıştaki Candy belirler; tam yan duran yüzün
              // matrisi terslenemediği için dokunuş hesabına katılmaz.
              transformHitTests: false,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.004) // perspektif
                // Ekseni 45° çevirip X'te döndür: çapraz eksende dönüş
                ..rotateZ(math.pi / 4)
                ..rotateX(angle)
                ..rotateZ(-math.pi / 4),
              child: child,
            );
          },
        );
      },
      child: KeyedSubtree(key: flipKey, child: child),
    );
  }

  IconData _wordRowStateIcon(String state) {
    switch (state) {
      case 'correct':
        return Icons.check;
      case 'present':
        return Icons.remove;
      case 'absent':
        return Icons.close;
      default:
        return Icons.circle_outlined;
    }
  }

  String _cellSemanticsLabel(
      GameProvider provider, int col, Cube? cube, bool isWordRow) {
    final isEn = provider.isEnglish;
    if (!provider.isPlayableCol(col)) {
      return isEn
          ? 'Column ${col + 1}, not used this round'
          : 'Sütun ${col + 1}, bu turda kullanılmıyor';
    }
    if (isWordRow) {
      if (cube == null) {
        return isEn
            ? 'Word row, column ${col + 1}, empty'
            : 'Kelime satırı, sütun ${col + 1}, boş';
      }
      final state = provider.wordRowCellState(col);
      final stateLabel = isEn
          ? switch (state) {
              'correct' => 'in the correct spot',
              'present' => 'in the word',
              'absent' => 'not in the word',
              _ => '',
            }
          : switch (state) {
              'correct' => 'doğru yerde',
              'present' => 'kelimede var',
              'absent' => 'kelimede yok',
              _ => '',
            };
      return isEn
          ? 'Word row, column ${col + 1}, letter ${cube.currentLetter}, $stateLabel'
          : 'Kelime satırı, sütun ${col + 1}, harf ${cube.currentLetter}, $stateLabel';
    }
    if (cube == null) {
      return isEn
          ? 'Top row, column ${col + 1}, empty'
          : 'Üst satır, sütun ${col + 1}, boş';
    }
    final typeLabel = isEn
        ? switch (cube.type) {
            CubeType.joker => 'joker cube, ',
            CubeType.hint => 'hint cube, ',
            CubeType.normal => '',
          }
        : switch (cube.type) {
            CubeType.joker => 'joker küp, ',
            CubeType.hint => 'ipucu küpü, ',
            CubeType.normal => '',
          };
    return isEn
        ? '$typeLabel Top row, column ${col + 1}, letter ${cube.currentLetter}, '
            '${cube.rotationLimit} rotations left'
        : '$typeLabel Üst satır, sütun ${col + 1}, harf ${cube.currentLetter}, '
            '${cube.rotationLimit} döndürme hakkı kaldı';
  }
}

/// Etkinken çocuğunu hafifçe büyütüp küçülten sürekli nabız.
class _Pulse extends StatefulWidget {
  const _Pulse({
    required this.active,
    required this.period,
    required this.child,
  });

  final bool active;
  final Duration period;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  void _sync() {
    if (widget.active && !MediaQuery.disableAnimationsOf(context)) {
      _controller.repeat(reverse: true, period: widget.period ~/ 2);
    } else {
      _controller.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Pulse old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active || old.period != widget.period) _sync();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 1, end: 1.07).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}
