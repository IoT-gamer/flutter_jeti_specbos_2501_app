import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/jeti_cubit.dart';
import '../models/spectral_point.dart';

class SpectrumScreen extends StatefulWidget {
  const SpectrumScreen({super.key});

  @override
  State<SpectrumScreen> createState() => _SpectrumScreenState();
}

class _SpectrumScreenState extends State<SpectrumScreen> {
  late final JetiCubit _jetiCubit;

  @override
  void initState() {
    super.initState();
    _jetiCubit = context.read<JetiCubit>();
    _jetiCubit.setSpectrumEnabled(true);
  }

  @override
  void dispose() {
    _jetiCubit.setSpectrumEnabled(false);
    super.dispose();
  }

  SpectralPoint? _findPeak(List<SpectralPoint> points) {
    if (points.isEmpty) return null;
    return points.reduce((a, b) => a.intensity >= b.intensity ? a : b);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Spectral Distribution')),
      body: BlocBuilder<JetiCubit, JetiState>(
        builder: (context, state) {
          final spectrum = state.spectrum;
          final peak = _findPeak(spectrum);
          final rangeLabel = spectrum.isNotEmpty
              ? '${spectrum.first.wavelength.toInt()}–${spectrum.last.wavelength.toInt()} nm'
              : '--';

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Summary metrics card
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F222A),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat(
                        'Peak Wavelength',
                        peak != null
                            ? '${peak.wavelength.toStringAsFixed(0)} nm'
                            : '--',
                      ),
                      _buildStat(
                        'Peak Intensity',
                        peak != null
                            ? peak.intensity.toStringAsExponential(2)
                            : '--',
                      ),
                      _buildStat('Range', rangeLabel),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Radiometric Intensity vs. Wavelength (nm)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Spectrum plot canvas
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF16181D),
                      border: Border.all(color: Colors.white24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.fromLTRB(8, 16, 16, 12),
                    child: spectrum.isEmpty
                        ? const Center(
                            child: Text(
                              'Waiting for spectral data...',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : CustomPaint(
                            painter: SpectrumPainter(
                              spectrum: spectrum,
                              peak: peak,
                            ),
                            child: Container(),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

class SpectrumPainter extends CustomPainter {
  final List<SpectralPoint> spectrum;
  final SpectralPoint? peak;

  SpectrumPainter({required this.spectrum, this.peak});

  @override
  void paint(Canvas canvas, Size size) {
    if (spectrum.length < 2) return;

    const double leftPad = 56;
    const double bottomPad = 28;
    const double topPad = 12;
    const double rightPad = 8;

    final chartRect = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );

    final double minWave = spectrum.first.wavelength;
    final double maxWave = spectrum.last.wavelength;
    final double waveSpan = math.max(1.0, maxWave - minWave);

    double maxIntensity = spectrum
        .map((p) => p.intensity)
        .reduce((a, b) => math.max(a, b));
    if (maxIntensity <= 0) maxIntensity = 1.0;
    // Add 10% headroom above the peak
    final double yMax = maxIntensity * 1.1;

    double toX(double wl) =>
        chartRect.left + ((wl - minWave) / waveSpan) * chartRect.width;
    double toY(double val) =>
        chartRect.bottom - (val.clamp(0.0, yMax) / yMax) * chartRect.height;

    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 1;

    final axisPaint = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1.2;

    // Horizontal gridlines & Y-axis labels
    const int yTicks = 4;
    for (int i = 0; i <= yTicks; i++) {
      final frac = i / yTicks;
      final y = chartRect.bottom - frac * chartRect.height;
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );

      final labelVal = yMax * frac;
      final tp = TextPainter(
        text: TextSpan(
          text: labelVal == 0 ? '0' : labelVal.toStringAsExponential(1),
          style: const TextStyle(color: Colors.grey, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(chartRect.left - tp.width - 6, y - tp.height / 2),
      );
    }

    // Vertical gridlines & X-axis labels (every 50 nm or adaptive step)
    final double stepNm = waveSpan <= 250 ? 25 : (waveSpan <= 500 ? 50 : 100);
    final double firstTick = (minWave / stepNm).ceil() * stepNm;
    for (double wl = firstTick; wl <= maxWave; wl += stepNm) {
      final x = toX(wl);
      canvas.drawLine(
        Offset(x, chartRect.top),
        Offset(x, chartRect.bottom),
        gridPaint,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: '${wl.toInt()}',
          style: const TextStyle(color: Colors.grey, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, chartRect.bottom + 6));
    }

    // Build curve and fill paths
    final linePath = Path();
    final fillPath = Path();

    for (int i = 0; i < spectrum.length; i++) {
      final pt = spectrum[i];
      final x = toX(pt.wavelength);
      final y = toY(pt.intensity);

      if (i == 0) {
        linePath.moveTo(x, y);
        fillPath.moveTo(x, chartRect.bottom);
        fillPath.lineTo(x, y);
      } else {
        linePath.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(toX(spectrum.last.wavelength), chartRect.bottom);
    fillPath.close();

    // Visible-spectrum horizontal gradient under the curve
    final gradientColors = [
      const Color(0xFF6A00FF), // ~380 nm violet
      const Color(0xFF004CFF), // ~450 nm blue
      const Color(0xFF00E5FF), // ~490 nm cyan
      const Color(0xFF00FF40), // ~530 nm green
      const Color(0xFFFFFF00), // ~580 nm yellow
      const Color(0xFFFF7B00), // ~620 nm orange
      const Color(0xFFFF0000), // ~700+ nm red
    ];
    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: gradientColors.map((c) => c.withValues(alpha: 0.35)).toList(),
      ).createShader(chartRect)
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Spectrum curve stroke
    final strokePaint = Paint()
      ..color = Colors.tealAccent
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(linePath, strokePaint);

    // Peak wavelength indicator
    if (peak != null && peak!.intensity > 0) {
      final px = toX(peak!.wavelength);
      final py = toY(peak!.intensity);

      canvas.drawLine(
        Offset(px, py),
        Offset(px, chartRect.bottom),
        Paint()
          ..color = Colors.white38
          ..strokeWidth = 1.0,
      );
      canvas.drawCircle(Offset(px, py), 4.5, Paint()..color = Colors.white);
    }

    // Draw X and Y axes
    canvas.drawLine(
      Offset(chartRect.left, chartRect.top),
      Offset(chartRect.left, chartRect.bottom),
      axisPaint,
    );
    canvas.drawLine(
      Offset(chartRect.left, chartRect.bottom),
      Offset(chartRect.right, chartRect.bottom),
      axisPaint,
    );
  }

  @override
  bool shouldRepaint(covariant SpectrumPainter oldDelegate) {
    return oldDelegate.spectrum != spectrum;
  }
}
