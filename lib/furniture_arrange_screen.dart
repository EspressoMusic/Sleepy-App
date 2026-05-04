import 'package:flutter/material.dart';

import 'l10n/sleepy_strings.dart';

/// Drag-and-arrange mini-game: empty room (wall + floor) with only the four
/// PNG assets under `assets/game/` — no other furniture artwork.
class FurnitureArrangeScreen extends StatefulWidget {
  const FurnitureArrangeScreen({super.key});

  @override
  State<FurnitureArrangeScreen> createState() => _FurnitureArrangeScreenState();
}

class _DragPiece {
  _DragPiece({
    required this.assetPath,
    required this.position,
    required this.displayWidth,
    required this.estimatedHeight,
  });

  final String assetPath;
  Offset position;
  final double displayWidth;
  final double estimatedHeight;
}

class _FurnitureArrangeScreenState extends State<FurnitureArrangeScreen> {
  late final List<_DragPiece> _pieces;

  static const List<String> _assetPaths = [
    'assets/game/table.png',
    'assets/game/armchair.png',
    'assets/game/wardrobe.png',
    'assets/game/lamp.png',
  ];

  @override
  void initState() {
    super.initState();
    _pieces = [
      _DragPiece(
        assetPath: _assetPaths[0],
        position: const Offset(24, 180),
        displayWidth: 118,
        estimatedHeight: 115,
      ),
      _DragPiece(
        assetPath: _assetPaths[1],
        position: const Offset(170, 200),
        displayWidth: 132,
        estimatedHeight: 140,
      ),
      _DragPiece(
        assetPath: _assetPaths[2],
        position: const Offset(190, 72),
        displayWidth: 104,
        estimatedHeight: 200,
      ),
      _DragPiece(
        assetPath: _assetPaths[3],
        position: const Offset(52, 248),
        displayWidth: 82,
        estimatedHeight: 155,
      ),
    ];
  }

  void _clampPiece(_DragPiece piece, double maxW, double maxH) {
    final maxX = (maxW - piece.displayWidth).clamp(0.0, double.infinity);
    final maxY = (maxH - piece.estimatedHeight).clamp(0.0, double.infinity);
    piece.position = Offset(
      piece.position.dx.clamp(0.0, maxX),
      piece.position.dy.clamp(0.0, maxY),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = SleepyStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.roomArrangeTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Text(
              s.roomArrangeHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(
                      child: Column(
                        children: [
                          Expanded(
                            flex: 54,
                            child: Container(
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFE8F1FB),
                                    Color(0xFFD0E4F7),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 46,
                            child: Container(
                              width: double.infinity,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFFD2BCA3),
                                    Color(0xFF9E7B56),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ..._pieces.map((piece) {
                      return Positioned(
                        left: piece.position.dx,
                        top: piece.position.dy,
                        child: GestureDetector(
                          onPanUpdate: (details) {
                            setState(() {
                              piece.position += details.delta;
                              _clampPiece(piece, w, h);
                            });
                          },
                          child: Image.asset(
                            piece.assetPath,
                            width: piece.displayWidth,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
