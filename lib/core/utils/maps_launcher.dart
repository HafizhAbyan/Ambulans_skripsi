import 'package:url_launcher/url_launcher.dart';

class MapsLauncher {
  /// Opens a refer link directly if provided, or falls back to a Google Maps
  /// search query for [destinationAddress].
  static Future<bool> openNavigation({
    String? referUrl,
    required String destinationAddress,
  }) async {
    final Uri uri;
    if (referUrl != null && referUrl.trim().isNotEmpty) {
      uri = Uri.parse(referUrl.trim());
    } else {
      final encodedQuery = Uri.encodeComponent(destinationAddress.trim());
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$encodedQuery',
      );
    }

    if (!await canLaunchUrl(uri)) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
