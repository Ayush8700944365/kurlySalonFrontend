class LatLngPair {
  const LatLngPair(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

/// Extracts `(latitude, longitude)` from Google Maps URLs, `geo:` URIs,
/// or plain `"lat, lng"` coordinate strings.
class LocationLinkParser {
  LocationLinkParser._();

  static final RegExp _place3d4dRegex = RegExp(
    r'!3d(-?\d+(?:\.\d+)?)!4d(-?\d+(?:\.\d+)?)',
  );
  static final RegExp _atCoordRegex = RegExp(
    r'@(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)',
  );
  static final RegExp _queryCoordRegex = RegExp(
    r'[?&](?:q|ll|query|center)=(-?\d+(?:\.\d+)?)[,\s]+(-?\d+(?:\.\d+)?)',
  );
  static final RegExp _geoUriRegex = RegExp(
    r'geo:(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)',
    caseSensitive: false,
  );
  static final RegExp _plainPairRegex = RegExp(
    r'^\s*(-?\d+(?:\.\d+)?)\s*[,\s]\s*(-?\d+(?:\.\d+)?)\s*$',
  );

  static LatLngPair? tryParse(String raw) {
    final text = Uri.decodeFull(raw).trim();
    if (text.isEmpty) return null;

    for (final regex in [
      _place3d4dRegex,
      _queryCoordRegex,
      _geoUriRegex,
      _atCoordRegex,
      _plainPairRegex,
    ]) {
      final match = regex.firstMatch(text);
      if (match != null) {
        final lat = double.tryParse(match.group(1) ?? '');
        final lng = double.tryParse(match.group(2) ?? '');
        if (_isValid(lat, lng)) {
          return LatLngPair(lat!, lng!);
        }
      }
    }
    return null;
  }

  static bool _isValid(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    return lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180;
  }
}
