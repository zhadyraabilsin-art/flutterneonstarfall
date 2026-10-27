import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const StarfallApp());
}

class StarfallApp extends StatelessWidget {
  const StarfallApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Neon Starfall Catcher',
      theme: ThemeData.dark(useMaterial3: true),
      home: const StarfallScreen(),
    );
  }
}

enum _DropKind { cyanStar, goldStar, plasmaBomb }

class _FallingObject {
  double x; // 0.0 .. 1.0
  double y; // -0.05 .. 1.05
  double speed;
  double angle;
  _DropKind kind;

  _FallingObject({
    required this.x,
    required this.y,
    required this.speed,
    required this.angle,
    required this.kind,
  });
}

class StarfallScreen extends StatefulWidget {
  const StarfallScreen({super.key});

  @override
  State<StarfallScreen> createState() => _StarfallScreenState();
}

class _StarfallScreenState extends State<StarfallScreen> {
  final Random _rng = Random();
  final List<_FallingObject> _objects = [];
  Timer? _timer;

  double _paddleX = 0.5;
  int _score = 0;
  int _bestScore = 0;
  int _lives = 3;
  int _combo = 1;
  int _ticks = 0;
  bool _isPlaying = false;
  bool _gameOver = false;

  static const double _paddleY = 0.90;
  static const double _paddleHalfWidth = 0.115;

  void _startGame() {
    _timer?.cancel();
    setState(() {
      _paddleX = 0.5;
      _objects.clear();
      _score = 0;
      _lives = 3;
      _combo = 1;
      _ticks = 0;
      _isPlaying = true;
      _gameOver = false;
    });

    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (!mounted || !_isPlaying) return;
      _updateLoop();
    });
  }

  void _updateLoop() {
    _ticks++;
    final difficulty = 1.0 + (_score / 800.0);
    final spawnEvery = max(14, (28 / difficulty).round());

    if (_ticks % spawnEvery == 0) {
      final roll = _rng.nextDouble();
      final kind = roll < 0.28
          ? _DropKind.plasmaBomb
          : (roll < 0.48 ? _DropKind.goldStar : _DropKind.cyanStar);

      _objects.add(
        _FallingObject(
          x: 0.08 + _rng.nextDouble() * 0.84,
          y: -0.05,
          speed:
              (0.007 + _rng.nextDouble() * 0.004) * difficulty.clamp(1.0, 2.2),
          angle: _rng.nextDouble() * pi * 2,
          kind: kind,
        ),
      );
    }

    for (int i = _objects.length - 1; i >= 0; i--) {
      final obj = _objects[i];
      obj.y += obj.speed;
      obj.angle += 0.06;

      final hitY = (obj.y - _paddleY).abs() < 0.032;
      final hitX = (obj.x - _paddleX).abs() < _paddleHalfWidth + 0.025;

      if (hitY && hitX) {
        if (obj.kind == _DropKind.plasmaBomb) {
          _lives--;
          _combo = 1;
          _objects.removeAt(i);
          if (_lives <= 0) {
            _endGame();
            return;
          }
        } else {
          final basePoints = obj.kind == _DropKind.goldStar ? 30 : 10;
          _score += basePoints * _combo;
          _combo = (_combo + 1).clamp(1, 5);
          if (_score > _bestScore) {
            _bestScore = _score;
          }
          _objects.removeAt(i);
        }
        continue;
      }

      if (obj.y > 1.06) {
        if (obj.kind != _DropKind.plasmaBomb) {
          _combo = 1;
        }
        _objects.removeAt(i);
      }
    }

    setState(() {});
  }

  void _endGame() {
    _timer?.cancel();
    setState(() {
      _isPlaying = false;
      _gameOver = true;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060911),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Neon Starfall Catcher',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _metricBadge('SCORE', '$_score', Colors.cyanAccent),
                _metricBadge('COMBO', 'x$_combo', Colors.amberAccent),
                Row(
                  children: List.generate(3, (i) {
                    return Icon(
                      i < _lives ? Icons.favorite : Icons.favorite_border,
                      color: Colors.pinkAccent,
                      size: 20,
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    onHorizontalDragUpdate: (details) {
                      if (!_isPlaying) return;
                      setState(() {
                        _paddleX =
                            (_paddleX + details.delta.dx / constraints.maxWidth)
                                .clamp(
                                  _paddleHalfWidth,
                                  1.0 - _paddleHalfWidth,
                                );
                      });
                    },
                    onTapDown: (details) {
                      if (!_isPlaying) return;
                      setState(() {
                        _paddleX =
                            (details.localPosition.dx / constraints.maxWidth)
                                .clamp(
                                  _paddleHalfWidth,
                                  1.0 - _paddleHalfWidth,
                                );
                      });
                    },
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0F1D),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.cyanAccent.withValues(alpha: 0.3),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Stack(
                          children: [
                            CustomPaint(
                              painter: _StarfallPainter(
                                paddleX: _paddleX,
                                paddleY: _paddleY,
                                paddleHalfWidth: _paddleHalfWidth,
                                objects: _objects,
                              ),
                              size: Size.infinite,
                            ),
                            if (!_isPlaying)
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF0E1528,
                                    ).withValues(alpha: 0.93),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.cyanAccent.withValues(
                                        alpha: 0.4,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _gameOver
                                            ? 'SHIELD DEPLETED!'
                                            : 'STARFALL CATCHER',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: _gameOver
                                              ? Colors.pinkAccent
                                              : Colors.cyanAccent,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _gameOver
                                            ? 'Score: $_score  •  Best: $_bestScore'
                                            : 'Catch Cyan & Gold Stars for combos\nDodge Red Plasma Bombs!',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white70,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      FilledButton.icon(
                                        onPressed: _startGame,
                                        icon: const Icon(Icons.auto_awesome),
                                        label: Text(
                                          _gameOver
                                              ? 'Play Again'
                                              : 'Start Catching',
                                        ),
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.cyanAccent,
                                          foregroundColor: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricBadge(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF101728),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontSize: 11, color: Colors.white60),
          ),
          Text(
            val,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StarfallPainter extends CustomPainter {
  final double paddleX;
  final double paddleY;
  final double paddleHalfWidth;
  final List<_FallingObject> objects;

  _StarfallPainter({
    required this.paddleX,
    required this.paddleY,
    required this.paddleHalfWidth,
    required this.objects,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw falling stars & plasma bombs
    for (final obj in objects) {
      final center = Offset(obj.x * size.width, obj.y * size.height);
      if (obj.kind == _DropKind.plasmaBomb) {
        canvas.drawCircle(
          center,
          15,
          Paint()..color = Colors.pinkAccent.withValues(alpha: 0.25),
        );
        canvas.drawCircle(center, 10, Paint()..color = Colors.pinkAccent);
        canvas.drawCircle(center, 4, Paint()..color = Colors.white);
      } else {
        final color = obj.kind == _DropKind.goldStar
            ? Colors.amberAccent
            : Colors.cyanAccent;
        final radius = obj.kind == _DropKind.goldStar ? 13.0 : 11.0;

        final diamond = Path();
        for (int i = 0; i < 4; i++) {
          final a = obj.angle + i * (pi / 2);
          final px = center.dx + cos(a) * radius;
          final py = center.dy + sin(a) * radius;
          if (i == 0) {
            diamond.moveTo(px, py);
          } else {
            diamond.lineTo(px, py);
          }
        }
        diamond.close();

        canvas.drawCircle(
          center,
          radius * 1.3,
          Paint()..color = color.withValues(alpha: 0.22),
        );
        canvas.drawPath(diamond, Paint()..color = color);
      }
    }

    // Draw catcher paddle
    final px = paddleX * size.width;
    final py = paddleY * size.height;
    final pw = paddleHalfWidth * size.width;

    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(px, py), width: pw * 2, height: 14),
      const Radius.circular(8),
    );

    canvas.drawRRect(
      rect.inflate(4),
      Paint()..color = Colors.cyanAccent.withValues(alpha: 0.22),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.cyanAccent);
  }

  @override
  bool shouldRepaint(covariant _StarfallPainter oldDelegate) => true;
}
