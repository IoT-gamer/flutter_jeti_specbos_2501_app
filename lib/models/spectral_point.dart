class SpectralPoint {
  final double wavelength;
  final double intensity;

  const SpectralPoint({required this.wavelength, required this.intensity});

  Map<String, double> toJson() => {
    'wavelength': wavelength,
    'intensity': intensity,
  };
}
