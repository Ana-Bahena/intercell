import 'package:flutter/foundation.dart';

class Constants {
  // Cambia esta IP según tu entorno:
  // - Web / PWA (local): localhost (o tu dominio HTTPS en producción)
  // - Emulador Android: 10.0.2.2
  // - Celular físico: la IP de tu computadora (ej: 192.168.1.10)
  // - iOS Simulator: localhost
  static String get serverIp => kIsWeb ? 'localhost' : '10.0.2.2';
  static const String port = '3000';

  // URL del API
  static String get baseUrl => 'http://$serverIp:$port/api';

  // URL base para las imágenes
  static String get imageBaseUrl => 'http://$serverIp:$port';
}

