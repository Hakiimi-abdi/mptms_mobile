import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  LocationException(this.message);
  final String message;
  @override
  String toString() => message;
}

class CapturedLocation {
  const CapturedLocation(this.latitude, this.longitude, this.accuracyMeters);
  final double latitude;
  final double longitude;
  final double accuracyMeters;
}

class LocationService {
  Future<CapturedLocation> capture() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw LocationException(
        'Turn on location (GPS) on your phone and try again.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw LocationException(
        'Location permission is needed to register a house.',
      );
    }
    if (permission == LocationPermission.deniedForever) {
      throw LocationException(
        'Location permission is blocked. Allow it in the phone settings.',
      );
    }
    try {
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return CapturedLocation(p.latitude, p.longitude, p.accuracy);
    } on Exception {
      throw LocationException(
        'Could not get a GPS fix. Move to open sky and try again.',
      );
    }
  }
}
