import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationService {
  static const String PERMISSION_ASKED_KEY = 'location_permission_asked';
  static const String PERMISSION_GRANTED_KEY = 'location_permission_granted';

  // Check if location services are enabled and permission is granted
  static Future<Map<String, dynamic>> checkLocationStatus() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return {
          'success': false,
          'message':
              'Location services are disabled. Please enable location services.',
          'needsServiceEnable': true,
        };
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        // Check if we've already asked for permission
        final prefs = await SharedPreferences.getInstance();
        bool hasAskedBefore = prefs.getBool(PERMISSION_ASKED_KEY) ?? false;

        if (!hasAskedBefore) {
          // First time asking for permission
          return await _requestLocationPermission();
        } else {
          return {
            'success': false,
            'message': 'Location permission is required for this feature.',
            'needsPermissionRequest': true,
          };
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return {
          'success': false,
          'message':
              'Location permissions permanently denied. Please enable in app settings.',
          'needsSettings': true,
        };
      }

      // Permission granted
      return {
        'success': true,
        'message': 'Location access granted',
        'permission': permission.toString(),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error checking location status: ${e.toString()}',
      };
    }
  }

  // Request location permission
  static Future<Map<String, dynamic>> _requestLocationPermission() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      LocationPermission permission = await Geolocator.requestPermission();

      // Mark that we've asked for permission
      await prefs.setBool(PERMISSION_ASKED_KEY, true);

      if (permission == LocationPermission.denied) {
        await prefs.setBool(PERMISSION_GRANTED_KEY, false);
        return {
          'success': false,
          'message': 'Location permission denied',
          'permission': permission.toString(),
        };
      }

      if (permission == LocationPermission.deniedForever) {
        await prefs.setBool(PERMISSION_GRANTED_KEY, false);
        return {
          'success': false,
          'message':
              'Location permissions permanently denied. Please enable in app settings.',
          'needsSettings': true,
          'permission': permission.toString(),
        };
      }

      // Permission granted
      await prefs.setBool(PERMISSION_GRANTED_KEY, true);
      return {
        'success': true,
        'message': 'Location permission granted',
        'permission': permission.toString(),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error requesting location permission: ${e.toString()}',
      };
    }
  }

  // Get current location
  static Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      final statusResult = await checkLocationStatus();
      if (!statusResult['success']) {
        return statusResult;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      );

      return {
        'success': true,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'timestamp': position.timestamp.toIso8601String(),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to get current location: ${e.toString()}',
      };
    }
  }

  // Get address from coordinates (reverse geocoding)
  static Future<Map<String, dynamic>> getAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];

        String address = '';
        if (place.street != null && place.street!.isNotEmpty) {
          address += place.street!;
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.subLocality!;
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.locality!;
        }
        if (place.administrativeArea != null &&
            place.administrativeArea!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.administrativeArea!;
        }
        if (place.country != null && place.country!.isNotEmpty) {
          if (address.isNotEmpty) address += ', ';
          address += place.country!;
        }

        return {
          'success': true,
          'address': address,
          'placemark': {
            'street': place.street ?? '',
            'subLocality': place.subLocality ?? '',
            'locality': place.locality ?? '',
            'administrativeArea': place.administrativeArea ?? '',
            'postalCode': place.postalCode ?? '',
            'country': place.country ?? '',
          },
        };
      } else {
        return {
          'success': false,
          'message': 'No address found for the given coordinates',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to get address: ${e.toString()}',
      };
    }
  }

  // Open app settings for location permission
  static Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (e) {
      print('Error opening app settings: $e');
      return false;
    }
  }

  // Open location settings
  static Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (e) {
      print('Error opening location settings: $e');
      return false;
    }
  }

  // Reset permission tracking (for testing purposes)
  static Future<void> resetPermissionTracking() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PERMISSION_ASKED_KEY);
    await prefs.remove(PERMISSION_GRANTED_KEY);
  }

  // Check if we should show permission rationale
  static Future<bool> shouldShowPermissionRationale() async {
    final prefs = await SharedPreferences.getInstance();
    bool hasAskedBefore = prefs.getBool(PERMISSION_ASKED_KEY) ?? false;
    bool wasGranted = prefs.getBool(PERMISSION_GRANTED_KEY) ?? false;

    LocationPermission permission = await Geolocator.checkPermission();

    // Show rationale if we've asked before, it was denied, and it's not permanently denied
    return hasAskedBefore &&
        !wasGranted &&
        permission != LocationPermission.deniedForever;
  }
}
