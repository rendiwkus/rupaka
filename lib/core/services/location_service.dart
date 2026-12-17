import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../utils/formatters.dart';

/// Error ramah Bahasa Indonesia ketika izin atau layanan GPS tidak tersedia.
class LocationException implements Exception {
  const LocationException(
    this.message, {
    this.isPermanentlyDenied = false,
    this.isServiceDisabled = false,
  });

  final String message;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;

  @override
  String toString() => message;
}

/// Layanan GPS dan kalkulasi jarak Haversine untuk fitur Publish & Kreator Terdekat.
class LocationService {
  const LocationService();

  static const double _earthRadiusKm = 6371.0;

  Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        'Layanan lokasi (GPS) sedang nonaktif. Aktifkan GPS perangkat terlebih dahulu.',
        isServiceDisabled: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          'Izin lokasi ditolak. Fitur lokasi dilewati agar aplikasi tetap berjalan normal.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkannya.',
        isPermanentlyDenied: true,
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// Menghitung jarak permukaan bumi (km) dengan rumus Haversine (R = 6371 km).
  double calculateDistanceKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final phi1 = _toRadians(lat1);
    final phi2 = _toRadians(lat2);

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(phi1) * math.cos(phi2) * math.pow(math.sin(dLng / 2), 2);
    final clampedA = a.clamp(0.0, 1.0);
    final c = 2 * math.asin(math.sqrt(clampedA));
    return _earthRadiusKm * c;
  }

  String formatDistance(double distanceKm) =>
      RupakaFormatters.formatDistanceKm(distanceKm);

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  double _toRadians(double degrees) => degrees * math.pi / 180.0;
}
