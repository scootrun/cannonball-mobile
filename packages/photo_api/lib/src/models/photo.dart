///
class PhotoCheckin {
  ///
  const PhotoCheckin({
    this.id = 0,
    required this.type,
    required this.path,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
  });

  ///
  final int id;

  ///
  final String path;

  ///
  final String type;

  ///
  final double latitude;

  ///
  final double longitude;

  ///
  final DateTime timestamp;
}
