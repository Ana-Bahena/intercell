class Constants {
  // Cambia esta IP según tu entorno:
  // - Emulador Android: 10.0.2.2
  // - Celular físico: la IP de tu computadora (ej: 192.168.1.10)
  // - iOS Simulator: localhost
  //static const String baseUrl = 'http://192.168.1.5:3000/api';

  //USAR PARA CELULAR FISICO
  static const String serverIp = '10.0.2.2';
  static const String port = '3000';

  // URL del API
  static const String baseUrl = 'http://$serverIp:$port/api';

  // URL base para las imágenes
  static const String imageBaseUrl = 'http://$serverIp:$port';

// Si usas celular físico, reemplaza por tu IP local:
// static const String baseUrl = 'http://192.168.1.XX:3000/api';
}

