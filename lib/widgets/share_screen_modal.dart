import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// Modale de partage d'écran affichant un code d'appairage à 6 caractères
/// et une matrice géométrique de type QR générée de façon déterministe.
class ShareScreenModal extends StatefulWidget {
  final String mediaTitle;
  final String roomCode;
  final int connectedCount;

  const ShareScreenModal({
    super.key,
    required this.mediaTitle,
    required this.roomCode,
    this.connectedCount = 1,
  });

  static Future<void> show(
    BuildContext context, {
    required String mediaTitle,
    required String roomCode,
    int connectedCount = 1,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShareScreenModal(
        mediaTitle: mediaTitle,
        roomCode: roomCode,
        connectedCount: connectedCount,
      ),
    );
  }

  @override
  State<ShareScreenModal> createState() => _ShareScreenModalState();
}

class _ShareScreenModalState extends State<ShareScreenModal> {
  bool _copied = false;

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.roomCode));
    if (!mounted) return;
    setState(() => _copied = true);

    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Code « ${widget.roomCode} » copié dans le presse-papiers.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final normalizedCode = widget.roomCode.trim().toUpperCase();
    final safeBottom = MediaQuery.viewPaddingOf(context).bottom;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          decoration: const BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: AppTheme.divider),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + safeBottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryRed.withValues(alpha: 0.22),
                            AppTheme.accentPurple.withValues(alpha: 0.22),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.primaryRed.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        Icons.cast_connected_rounded,
                        color: AppTheme.textPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Partager l\'écran',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.mediaTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Fermer',
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppTheme.success.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${widget.connectedCount} appareil(s) synchronisé(s)',
                        style: const TextStyle(
                          color: AppTheme.success,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.accentPurple.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: SizedBox(
                    width: 176,
                    height: 176,
                    child: CustomPaint(
                      painter: _PairingMatrixPainter(code: normalizedCode),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'CODE D\'APPAIRAGE',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          normalizedCode,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _copyCode,
                        style: FilledButton.styleFrom(
                          backgroundColor: _copied
                              ? AppTheme.success
                              : AppTheme.primaryRed,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 18,
                        ),
                        label: Text(
                          _copied ? 'Copié' : 'Copier',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.devices_rounded,
                            color: AppTheme.accentPurple,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Lecture simultanée multi-écrans',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Scannez cette matrice ou saisissez le code « $normalizedCode » sur votre TV, PC, tablette ou un autre téléphone pour ouvrir le flux en même temps.',
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _DeviceTag(icon: Icons.tv_rounded, label: 'TV'),
                          _DeviceTag(
                            icon: Icons.computer_rounded,
                            label: 'PC',
                          ),
                          _DeviceTag(
                            icon: Icons.tablet_mac_rounded,
                            label: 'Tablette',
                          ),
                          _DeviceTag(
                            icon: Icons.smartphone_rounded,
                            label: 'Téléphone',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _DeviceTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _PairingMatrixPainter extends CustomPainter {
  static const int _gridSize = 21;

  final String code;

  const _PairingMatrixPainter({required this.code});

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = size.width / _gridSize;
    final darkPaint = Paint()
      ..color = AppTheme.background
      ..style = PaintingStyle.fill;
    final accentPaint = Paint()
      ..color = AppTheme.primaryRed
      ..style = PaintingStyle.fill;
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Motifs de repérage dans les 3 coins (type QR 7x7).
    _drawFinderPattern(canvas, 0, 0, cellSize, darkPaint, whitePaint, accentPaint);
    _drawFinderPattern(
      canvas,
      _gridSize - 7,
      0,
      cellSize,
      darkPaint,
      whitePaint,
      darkPaint,
    );
    _drawFinderPattern(
      canvas,
      0,
      _gridSize - 7,
      cellSize,
      darkPaint,
      whitePaint,
      darkPaint,
    );

    // Motif d'alignement 5x5 en bas à droite.
    _drawAlignmentPattern(canvas, 13, 13, cellSize, darkPaint, whitePaint);

    // Génération déterministe de la matrice de données à partir du code.
    var seed = _fnv1aHash(code);

    for (var row = 0; row < _gridSize; row++) {
      for (var col = 0; col < _gridSize; col++) {
        if (_isReserved(row, col)) continue;

        // Lignes de synchronisation alternées (col/row 6).
        if (row == 6 || col == 6) {
          if ((row + col).isEven) {
            _drawModule(canvas, col, row, cellSize, darkPaint);
          }
          continue;
        }

        seed = _nextRandom(seed);
        final bit = ((seed >> 16) ^ (row * 31 + col * 17)) & 1;
        if (bit == 1 || (seed % 11 == 0)) {
          _drawModule(canvas, col, row, cellSize, darkPaint);
        }
      }
    }
  }

  void _drawFinderPattern(
    Canvas canvas,
    int startCol,
    int startRow,
    double cellSize,
    Paint outerPaint,
    Paint innerPaint,
    Paint corePaint,
  ) {
    final outerRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        startCol * cellSize,
        startRow * cellSize,
        7 * cellSize,
        7 * cellSize,
      ),
      Radius.circular(cellSize * 0.9),
    );
    canvas.drawRRect(outerRect, outerPaint);

    final middleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        (startCol + 1) * cellSize,
        (startRow + 1) * cellSize,
        5 * cellSize,
        5 * cellSize,
      ),
      Radius.circular(cellSize * 0.55),
    );
    canvas.drawRRect(middleRect, innerPaint);

    final coreRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        (startCol + 2) * cellSize,
        (startRow + 2) * cellSize,
        3 * cellSize,
        3 * cellSize,
      ),
      Radius.circular(cellSize * 0.4),
    );
    canvas.drawRRect(coreRect, corePaint);
  }

  void _drawAlignmentPattern(
    Canvas canvas,
    int startCol,
    int startRow,
    double cellSize,
    Paint darkPaint,
    Paint whitePaint,
  ) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          startCol * cellSize,
          startRow * cellSize,
          5 * cellSize,
          5 * cellSize,
        ),
        Radius.circular(cellSize * 0.55),
      ),
      darkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          (startCol + 1) * cellSize,
          (startRow + 1) * cellSize,
          3 * cellSize,
          3 * cellSize,
        ),
        Radius.circular(cellSize * 0.3),
      ),
      whitePaint,
    );
    _drawModule(canvas, startCol + 2, startRow + 2, cellSize, darkPaint);
  }

  void _drawModule(
    Canvas canvas,
    int col,
    int row,
    double cellSize,
    Paint paint,
  ) {
    final inset = cellSize * 0.08;
    final rect = Rect.fromLTWH(
      col * cellSize + inset,
      row * cellSize + inset,
      cellSize - inset * 2,
      cellSize - inset * 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(cellSize * 0.22)),
      paint,
    );
  }

  bool _isReserved(int row, int col) {
    final inTopLeft = row < 8 && col < 8;
    final inTopRight = row < 8 && col >= _gridSize - 8;
    final inBottomLeft = row >= _gridSize - 8 && col < 8;
    final inAlignment =
        row >= 13 && row < 18 && col >= 13 && col < 18;
    return inTopLeft || inTopRight || inBottomLeft || inAlignment;
  }

  int _fnv1aHash(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash == 0 ? 0x5A17C0DE : hash;
  }

  int _nextRandom(int state) {
    var x = state & 0xFFFFFFFF;
    x ^= (x << 13) & 0xFFFFFFFF;
    x ^= (x >> 17) & 0xFFFFFFFF;
    x ^= (x << 5) & 0xFFFFFFFF;
    return x == 0 ? 1 : x;
  }

  @override
  bool shouldRepaint(covariant _PairingMatrixPainter oldDelegate) {
    return oldDelegate.code != code;
  }
}
