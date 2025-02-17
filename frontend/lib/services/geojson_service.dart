import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:google_maps_flutter/google_maps_flutter.dart';

class GeoJsonService {
  static Future<List<LatLng>> loadRoute(String key) async {
    try {
      final String data = await rootBundle.loadString('assets/routes/SachacaTiabaya.geojson');
      final Map<String, dynamic> json = jsonDecode(data);

      for (var feature in json['features']) {
        if (feature['type'] == 'Feature' && feature['geometry']['type'] == 'LineString') {
          List<dynamic> coords = feature['geometry']['coordinates'];
          return coords.map((c) => LatLng(c[1], c[0])).toList(); // 🔥 Invertimos [lon, lat] -> [lat, lon]
        }
      }
    } catch (e) {
      print('❌ Error cargando la ruta: $e');
    }
    return [];
  }
}
