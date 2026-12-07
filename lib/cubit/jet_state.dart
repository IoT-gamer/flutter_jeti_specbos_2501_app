part of 'jeti_cubit.dart';

class JetiState {
  final bool isScanning;
  final bool isConnected;
  final double x;
  final double y;
  final double photometricY;
  final double cct;
  final double flickerFrequency;
  final bool isFlickerEnabled;
  final bool isRecording;
  final DateTime? lastUpdate;
  final String statusMessage;

  const JetiState({
    this.isScanning = false,
    this.isConnected = false,
    this.x = 0.0,
    this.y = 0.0,
    this.photometricY = 0.0,
    this.cct = 0.0,
    this.flickerFrequency = 0.0,
    this.isFlickerEnabled = false, // Default to false to keep loop fast
    this.isRecording = false,
    this.lastUpdate,
    this.statusMessage = 'Disconnected',
  });

  // Calculate X and Z from xyY coordinates locally
  double get tristimulusX => y > 0 ? (x * photometricY) / y : 0;
  double get tristimulusZ => y > 0 ? ((1 - x - y) * photometricY) / y : 0;

  JetiState copyWith({
    bool? isScanning,
    bool? isConnected,
    double? x,
    double? y,
    double? photometricY,
    double? cct,
    double? flickerFrequency,
    bool? isFlickerEnabled,
    bool? isRecording,
    DateTime? lastUpdate,
    String? statusMessage,
  }) {
    return JetiState(
      isScanning: isScanning ?? this.isScanning,
      isConnected: isConnected ?? this.isConnected,
      x: x ?? this.x,
      y: y ?? this.y,
      photometricY: photometricY ?? this.photometricY,
      cct: cct ?? this.cct,
      flickerFrequency: flickerFrequency ?? this.flickerFrequency,
      isFlickerEnabled: isFlickerEnabled ?? this.isFlickerEnabled,
      isRecording: isRecording ?? this.isRecording,
      lastUpdate: lastUpdate ?? this.lastUpdate,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}
