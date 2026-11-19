import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/utils/constants.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PRÁCTICA 13 y 14 - Fase 3: Automatización de Pruebas de Integración', () {
    // -------------------------------------------------------------
    // PRUEBA DE INTEGRACIÓN 1: Comunicación exitosa con servicio (HTTP 200) y parseo de datos
    // -------------------------------------------------------------
    test('INT-01: La aplicación envía credenciales válidas y el servicio devuelve token JWT con código 200', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), equals('${Constants.baseUrl}/auth/login'));
        expect(request.method, equals('POST'));
        expect(request.headers['Content-Type'], equals('application/json'));

        final body = jsonDecode(request.body);
        expect(body['email'], equals('cliente@intercell.com'));
        expect(body['password'], equals('Segura123'));

        return http.Response(
          jsonEncode({
            'mensaje': 'Login exitoso',
            'token': 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.intercell_mock_token',
            'usuario': {
              'id': 10,
              'nombre': 'Carlos Cliente',
              'email': 'cliente@intercell.com',
              'rol': 'cliente',
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final api = ApiService();
      api.client = mockClient;

      final respuesta = await api.login('cliente@intercell.com', 'Segura123');

      expect(respuesta['mensaje'], equals('Login exitoso'));
      expect(respuesta['token'], contains('intercell_mock_token'));
      expect(respuesta['usuario']['nombre'], equals('Carlos Cliente'));
      expect(respuesta['usuario']['rol'], equals('cliente'));
    });

    // -------------------------------------------------------------
    // PRUEBA DE INTEGRACIÓN 2: Persistencia local con SharedPreferences (Almacenamiento seguro)
    // -------------------------------------------------------------
    test('INT-02: La operación de login persiste el token y usuario en almacenamiento local y permite su recuperación y purga', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'token': 'token_persistente_abc_123',
            'usuario': {
              'id': 7,
              'nombre': 'Valeria Vendedora',
              'email': 'valeria@intercell.com',
              'rol': 'vendedor',
              'estado': 'activo',
            },
          }),
          200,
        );
      });

      final api = ApiService();
      api.client = mockClient;

      // 1. Ejecutar login
      await api.login('valeria@intercell.com', 'ClaveSegura');

      // 2. Verificar persistencia del token
      final tokenAlmacenado = await api.obtenerToken();
      expect(tokenAlmacenado, equals('token_persistente_abc_123'));

      // 3. Verificar persistencia del usuario
      final usuarioAlmacenado = await api.obtenerUsuarioActual();
      expect(usuarioAlmacenado, isNotNull);
      expect(usuarioAlmacenado!.nombre, equals('Valeria Vendedora'));
      expect(usuarioAlmacenado.rol, equals('vendedor'));

      // 4. Cerrar sesión / Purga de persistencia
      await api.eliminarToken();
      final tokenTrasCierre = await api.obtenerToken();
      final usuarioTrasCierre = await api.obtenerUsuarioActual();

      expect(tokenTrasCierre, isNull);
      expect(usuarioTrasCierre, isNull);
    });

    // -------------------------------------------------------------
    // PRUEBA DE INTEGRACIÓN 3: Manejo de errores y códigos HTTP no exitosos (400 / 500)
    // -------------------------------------------------------------
    test('INT-03: La aplicación maneja adecuadamente respuestas de error del servidor (400 Bad Request y 500 Error Interno)', () async {
      // Caso 3a: 400 Bad Request (Credenciales incorrectas)
      final mockClient400 = MockClient((request) async {
        return http.Response(
          jsonEncode({'mensaje': 'Correo o contraseña incorrectos'}),
          400,
        );
      });

      final api = ApiService();
      api.client = mockClient400;

      expect(
        () async => await api.login('usuario_invalido@test.com', 'mala_pass'),
        throwsA(
          predicate(
            (e) => e.toString().contains('Correo o contraseña incorrectos'),
          ),
        ),
      );

      // Caso 3b: 500 Error Interno del Servidor
      final mockClient500 = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });
      api.client = mockClient500;

      expect(
        () async => await api.obtenerProductos(),
        throwsA(
          predicate(
            (e) => e.toString().contains('Error al obtener productos'),
          ),
        ),
      );
    });

    // -------------------------------------------------------------
    // PRUEBA DE INTEGRACIÓN 4: Resiliencia ante servidor caído o pérdida de conexión (Transport Exception)
    // -------------------------------------------------------------
    test('INT-04: La aplicación detecta interrupción de red y lanza excepción de transporte controlada', () async {
      final mockClientFallaRed = MockClient((request) async {
        throw http.ClientException('Fallo de red: Conexión rehusada por el servidor remoto');
      });

      final api = ApiService();
      api.client = mockClientFallaRed;

      expect(
        () async => await api.obtenerProductos(),
        throwsA(isA<http.ClientException>()),
      );
    });
  });
}
