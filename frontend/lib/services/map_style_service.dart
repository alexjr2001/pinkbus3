import 'package:flutter/services.dart' show rootBundle;

class MapStyleService {
  /// Carga el estilo del mapa desde el archivo JSON
  static Future<String?> loadMapStyle() async {
    try {
      return await rootBundle.loadString('assets/map_style.json');
    } catch (e) {
      return null;
    }
  }
}
