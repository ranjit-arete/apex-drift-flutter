import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RacerApp());
}

class RacerApp extends StatelessWidget {
  const RacerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const GameShell(),
    );
  }
}

enum TrackType { cityNight, desertSunset, rainyHighway }

class CarSpec {
  final String name;
  final Color color;
  final double maxSpeed;
  final double handling;
  final int cost;
  const CarSpec(this.name, this.color, this.maxSpeed, this.handling, this.cost);
}

const List<CarSpec> kCars = [
  CarSpec('Street GT', Color(0xFF00E5FF), 420, 320, 0),
  CarSpec('Blaze V8', Color(0xFFFF5252), 490, 360, 150),
  CarSpec('Apex Phantom', Color(0xFFFFD740), 560, 410, 350),
];

class GameShell extends StatefulWidget {
  const GameShell({super.key});

  @override
  State<GameShell> createState() => _GameShellState();
}

class _GameShellState extends State<GameShell> {
  TrackType selectedTrack = TrackType.cityNight;
  int selectedCarIndex = 0;
  int totalCoins = 0;
  int bestScore = 0;
  List<int> unlockedCars = [0];
  bool playing = false;
  late RacerGame game;

  @override
  void initState() {
    super.initState();
    _loadSave();
  }

  Future<void> _loadSave() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      totalCoins = prefs.getInt('coins') ?? 0;
      bestScore = prefs.getInt('bestScore') ?? 0;
      final saved = prefs.getStringList('unlockedCars');
      if (saved != null) {
        unlockedCars = saved.map(int.parse).toList();
      }
    });
  }

  Future<void> _saveProgress(int addedCoins, int score) async {
    final prefs = await SharedPreferences.getInstance();
    totalCoins += addedCoins;
    if (score > bestScore) bestScore = score;
    await prefs.setInt('coins', totalCoins);
    await prefs.setInt('bestScore', bestScore);
    await prefs.setStringList(
      'unlockedCars',
      unlockedCars.map((e) => e.toString()).toList(),
    );
    if (mounted) setState(() {});
  }

  Future<void> _unlockCar(int index) async {
    final car = kCars[index];
    if (totalCoins >= car.cost && !unlockedCars.contains(index)) {
      totalCoins -= car.cost;
      unlockedCars.add(index);
      selectedCarIndex = index;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('coins', totalCoins);
      await prefs.setStringList(
        'unlockedCars',
        unlockedCars.map((e) => e.toString()).toList(),
      );
      setState(() {});
    }
  }

  void _startRace() {
    game = RacerGame(
      track: selectedTrack,
      carSpec: kCars[selectedCarIndex],
      onGameOver: (score, coinsEarned) {
        _saveProgress(coinsEarned, score);
      },
      onExit: () {
        setState(() => playing = false);
      },
    );
    setState(() => playing = true);
  }

  @override
  Widget build(BuildContext context) {
    if (playing) {
      return Scaffold(
        body: GameWidget(
          game: game,
          overlayBuilderMap: {
            'hud': (context, RacerGame g) => _buildHud(g),
            'gameOver': (context, RacerGame g) => _buildGameOver(g),
          },
          initialActiveOverlays: const ['hud'],
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0A0E17),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'APEX DRIFT',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      color: Color(0xFF00E5FF),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white10,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('🪙 $totalCoins  |  🏆 $bestScore'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('SELECT TRACK', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Row(
                children: TrackType.values.map((t) {
                  final active = t == selectedTrack;
                  final label = t == TrackType.cityNight
                      ? 'City Night'
                      : t == TrackType.desertSunset
                          ? 'Desert'
                          : 'Rainy';
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => selectedTrack = t),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.white10,
                          border: Border.all(color: active ? const Color(0xFF00E5FF) : Colors.transparent),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(label, style: TextStyle(fontWeight: active ? FontWeight.bold : FontWeight.normal)),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              const Text('GARAGE', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: kCars.length,
                  itemBuilder: (context, i) {
                    final car = kCars[i];
                    final unlocked = unlockedCars.contains(i);
                    final selected = selectedCarIndex == i;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: selected ? Colors.white12 : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: selected ? car.color : Colors.white12, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 54,
                            decoration: BoxDecoration(
                              color: car.color,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [BoxShadow(color: car.color.withOpacity(0.5), blurRadius: 10)],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(car.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                Text('Top Speed: ${car.maxSpeed.toInt()}  |  Grip: ${car.handling.toInt()}',
                                    style: const TextStyle(color: Colors.white60, fontSize: 12)),
                              ],
                            ),
                          ),
                          if (unlocked)
                            ElevatedButton(
                              onPressed: () => setState(() => selectedCarIndex = i),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: selected ? car.color : Colors.white24,
                                foregroundColor: selected ? Colors.black : Colors.white,
                              ),
                              child: Text(selected ? 'READY' : 'SELECT'),
                            )
                          else
                            ElevatedButton(
                              onPressed: totalCoins >= car.cost ? () => _unlockCar(i) : null,
                              child: Text('🪙 ${car.cost}'),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              SizedBox(
                height: 58,
                child: ElevatedButton(
                  onPressed: _startRace,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('START RACE', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHud(RacerGame g) {
    return SafeArea(
      child: Stack(
        children: [
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: ValueListenableBuilder<int>(
              valueListenable: g.scoreNotifier,
              builder: (_, score, __) => Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                    child: Text('SCORE $score', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: g.coinsNotifier,
                    builder: (_, coins, __) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                      child: Text('🪙 $coins  |  ❤️ ${g.lives}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Touch Controls
          Positioned(
            bottom: 24,
            left: 20,
            child: Row(
              children: [
                _ctrlBtn(Icons.arrow_back_ios_new, () => g.steerInput = -1, () => g.steerInput = 0),
                const SizedBox(width: 14),
                _ctrlBtn(Icons.arrow_forward_ios, () => g.steerInput = 1, () => g.steerInput = 0),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            right: 20,
            child: GestureDetector(
              onTapDown: (_) => g.nitroActive = true,
              onTapUp: (_) => g.nitroActive = false,
              onTapCancel: () => g.nitroActive = false,
              child: ValueListenableBuilder<double>(
                valueListenable: g.nitroNotifier,
                builder: (_, nitro, __) => Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: nitro > 0.1 ? Colors.orangeAccent.withOpacity(0.85) : Colors.white12,
                    border: Border.all(color: Colors.white54, width: 2),
                  ),
                  child: const Center(
                    child: Text('NITRO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ctrlBtn(IconData icon, VoidCallback onDown, VoidCallback onUp) {
    return GestureDetector(
      onTapDown: (_) => onDown(),
      onTapUp: (_) => onUp(),
      onTapCancel: onUp,
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          color: Colors.white12,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white38, width: 2),
        ),
        child: Icon(icon, size: 28, color: Colors.white),
      ),
    );
  }

  Widget _buildGameOver(RacerGame g) {
    return Center(
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF00E5FF), width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('RACE OVER', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Colors.redAccent)),
            const SizedBox(height: 12),
            Text('Score: ${g.score}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text('Coins Earned: 🪙 ${g.runCoins}', style: const TextStyle(fontSize: 16, color: Colors.amber)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: g.onExit,
                    child: const Text('MENU'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: g.restart,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00E5FF), foregroundColor: Colors.black),
                    child: const Text('RETRY'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class RacerGame extends FlameGame {
  final TrackType track;
  final CarSpec carSpec;
  final void Function(int score, int coins) onGameOver;
  final VoidCallback onExit;

  RacerGame({
    required this.track,
    required this.carSpec,
    required this.onGameOver,
    required this.onExit,
  });

  final Random _rng = Random();
  late PlayerCar player;

  double steerInput = 0;
  bool nitroActive = false;
  double nitro = 1.0;
  double speed = 280;
  double spawnTimer = 0;
  double coinTimer = 0;
  int score = 0;
  int runCoins = 0;
  int lives = 3;
  bool isGameOver = false;
  double shakeTimer = 0;

  final ValueNotifier<int> scoreNotifier = ValueNotifier(0);
  final ValueNotifier<int> coinsNotifier = ValueNotifier(0);
  final ValueNotifier<double> nitroNotifier = ValueNotifier(1.0);

  @override
  Future<void> onLoad() async {
    add(RoadBackground(track));
    player = PlayerCar(carSpec)..position = Vector2(size.x / 2, size.y - 160);
    add(player);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isGameOver) return;

    if (shakeTimer > 0) {
      shakeTimer -= dt;
      camera.viewfinder.position = Vector2(
        (_rng.nextDouble() - 0.5) * 14,
        (_rng.nextDouble() - 0.5) * 14,
      );
    } else {
      camera.viewfinder.position = Vector2.zero();
    }

    final boosting = nitroActive && nitro > 0.05;
    if (boosting) {
      nitro = max(0, nitro - dt * 0.45);
    } else {
      nitro = min(1.0, nitro + dt * 0.12);
    }
    nitroNotifier.value = nitro;

    final targetSpeed = min(carSpec.maxSpeed, 280 + score * 0.8) + (boosting ? 220 : 0);
    speed += (targetSpeed - speed) * dt * 2.5;

    final minX = 48.0;
    final maxX = size.x - 48.0;
    player.position.x = (player.position.x + steerInput * carSpec.handling * dt).clamp(minX, maxX);
    player.angle = steerInput * 0.12;
    player.boosting = boosting;

    spawnTimer += dt;
    if (spawnTimer > max(0.55, 1.25 - score * 0.004)) {
      spawnTimer = 0;
      final laneX = 65 + _rng.nextDouble() * (size.x - 130);
      final colors = [Colors.redAccent, Colors.purpleAccent, Colors.greenAccent, Colors.orangeAccent];
      add(TrafficCar(
        speed: speed * (0.58 + _rng.nextDouble() * 0.25),
        color: colors[_rng.nextInt(colors.length)],
      )..position = Vector2(laneX, -80));
    }

    coinTimer += dt;
    if (coinTimer > 1.4) {
      coinTimer = 0;
      final laneX = 70 + _rng.nextDouble() * (size.x - 140);
      add(CoinItem(speed: speed * 0.72)..position = Vector2(laneX, -40));
    }

    for (final c in children.whereType<CoinItem>().toList()) {
      if (c.toRect().overlaps(player.toRect())) {
        c.removeFromParent();
        runCoins += 5;
        score += 15;
        coinsNotifier.value = runCoins;
        scoreNotifier.value = score;
      }
    }

    for (final car in children.whereType<TrafficCar>().toList()) {
      if (car.toRect().deflate(6).overlaps(player.toRect().deflate(6))) {
        car.removeFromParent();
        shakeTimer = 0.25;
        lives--;
        if (lives <= 0) {
          isGameOver = true;
          overlays.add('gameOver');
          onGameOver(score, runCoins);
        }
      } else if (!car.passed && car.position.y > player.position.y + 60) {
        car.passed = true;
        score += 10;
        scoreNotifier.value = score;
      }
    }
  }

  void restart() {
    children.whereType<TrafficCar>().forEach((e) => e.removeFromParent());
    children.whereType<CoinItem>().forEach((e) => e.removeFromParent());
    player.position = Vector2(size.x / 2, size.y - 160);
    score = 0;
    runCoins = 0;
    lives = 3;
    nitro = 1.0;
    speed = 280;
    isGameOver = false;
    scoreNotifier.value = 0;
    coinsNotifier.value = 0;
    overlays.remove('gameOver');
  }
}

class RoadBackground extends Component with HasGameReference<RacerGame> {
  final TrackType track;
  double offset = 0;
  RoadBackground(this.track);

  @override
  void update(double dt) {
    if (!game.isGameOver) {
      offset = (offset + game.speed * dt) % 80;
    }
  }

  @override
  void render(Canvas canvas) {
    final w = game.size.x;
    final h = game.size.y;

    final roadColor = track == TrackType.cityNight
        ? const Color(0xFF1A1D24)
        : track == TrackType.desertSunset
            ? const Color(0xFF3A2E25)
            : const Color(0xFF131B26);

    final shoulderColor = track == TrackType.desertSunset
        ? const Color(0xFFC2783B)
        : const Color(0xFF0E1117);

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = shoulderColor);
    canvas.drawRect(Rect.fromLTWH(24, 0, w - 48, h), Paint()..color = roadColor);

    // Kerb rumble strips
    for (double y = -80 + offset; y < h; y += 40) {
      final isRed = ((y / 40).floor() % 2 == 0);
      final kerbPaint = Paint()..color = isRed ? Colors.redAccent : Colors.white;
      canvas.drawRect(Rect.fromLTWH(18, y, 8, 40), kerbPaint);
      canvas.drawRect(Rect.fromLTWH(w - 26, y, 8, 40), kerbPaint);
    }

    // Lane dashes
    final lanePaint = Paint()..color = Colors.white54;
    for (double y = -80 + offset; y < h; y += 80) {
      canvas.drawRect(Rect.fromLTWH(w / 3 - 2, y, 4, 42), lanePaint);
      canvas.drawRect(Rect.fromLTWH(w * 2 / 3 - 2, y, 4, 42), lanePaint);
    }

    // Rain streaks
    if (track == TrackType.rainyHighway) {
      final rainPaint = Paint()..color = Colors.cyanAccent.withOpacity(0.18)..strokeWidth = 1.5;
      for (int i = 0; i < 20; i++) {
        final rx = (i * 53 + offset * 0.4) % w;
        final ry = (i * 97 + offset * 4) % h;
        canvas.drawLine(Offset(rx, ry), Offset(rx - 4, ry + 18), rainPaint);
      }
    }
  }
}

class PlayerCar extends PositionComponent {
  final CarSpec spec;
  bool boosting = false;
  PlayerCar(this.spec) : super(size: Vector2(48, 86), anchor: Anchor.center);

  @override
  void render(Canvas canvas) {
    final rect = size.toRect();
    // Headlights glow
    canvas.drawPath(
      Path()
        ..moveTo(8, 0)
        ..lineTo(-10, -90)
        ..lineTo(58, -90)
        ..lineTo(40, 0)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.white.withOpacity(0.28), Colors.transparent],
        ).createShader(const Rect.fromLTWH(-10, -90, 68, 90)),
    );

    // Shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(const Offset(4, 6)), const Radius.circular(10)),
      Paint()..color = Colors.black45,
    );

    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(10)),
      Paint()..color = spec.color,
    );

    // Windshield
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 22, 32, 22), const Radius.circular(5)),
      Paint()..color = const Color(0xFF0A0E17),
    );

    // Rear lights
    canvas.drawRect(const Rect.fromLTWH(6, 80, 12, 4), Paint()..color = Colors.redAccent);
    canvas.drawRect(const Rect.fromLTWH(30, 80, 12, 4), Paint()..color = Colors.redAccent);

    // Nitro flame
    if (boosting) {
      canvas.drawOval(
        const Rect.fromLTWH(14, 84, 20, 26),
        Paint()..color = Colors.orangeAccent,
      );
    }
  }
}

class TrafficCar extends PositionComponent {
  final double speed;
  final Color color;
  bool passed = false;

  TrafficCar({required this.speed, required this.color})
      : super(size: Vector2(46, 82), anchor: Anchor.center);

  @override
  void update(double dt) {
    position.y += speed * dt;
    if (position.y > 1300) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(size.toRect(), const Radius.circular(9)),
      Paint()..color = color,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(8, 18, 30, 18), const Radius.circular(4)),
      Paint()..color = Colors.black87,
    );
  }
}

class CoinItem extends PositionComponent {
  final double speed;
  CoinItem({required this.speed}) : super(size: Vector2(28, 28), anchor: Anchor.center);

  @override
  void update(double dt) {
    position.y += speed * dt;
    if (position.y > 1300) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    canvas.drawCircle(const Offset(14, 14), 13, Paint()..color = Colors.amber);
    canvas.drawCircle(const Offset(14, 14), 9, Paint()..color = Colors.yellowAccent);
  }
}
