import 'package:flutter/foundation.dart';

class Constants {
  // Cambia esta IP/URL según tu entorno:
  // - Web / PWA (producción): URL HTTPS donde alojes el backend (SIN barra '/' al final)
  // - Emulador Android: http://10.0.2.2:3000
  // - Celular físico: http://TU_IP_LOCAL:3000
  static const String webBackendUrl = 'https://TU-BACKEND-HTTPS-AQUI.com';
  static const String mobileBackendUrl = 'http://10.0.2.2:3000';

  static String get _host => kIsWeb ? webBackendUrl : mobileBackendUrl;

  // URL del API
  static String get baseUrl => '$_host/api';

  // URL base para las imágenes
  static String get imageBaseUrl => _host;
}

