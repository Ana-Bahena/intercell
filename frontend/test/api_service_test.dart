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

  group('ApiService.obtenerProductos (White Box Path & Branch Coverage)', () {
    test('Camino 1: Sin filtros (categoriaId == null, busqueda == null) -> URL limpia', () async {
      String? requestedUrl;
      final mockClient = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(jsonEncode([{'id': 1, 'nombre': 'Funda'}]), 200);
      });

      final api = ApiService();
      api.client = mockClient;

      final result = await api.obtenerProductos();

      expect(requestedUrl, equals('${Constants.baseUrl}/productos'));
      expect(result.length, equals(1));
      expect(result[0]['nombre'], equals('Funda'));
    });

    test('Camino 2: Filtro por categoría activo (categoriaId != null, busqueda == null)', () async {
      String? requestedUrl;
      final mockClient = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiService();
      api.client = mockClient;

      await api.obtenerProductos(categoriaId: 3);

      expect(requestedUrl, equals('${Constants.baseUrl}/productos?categoria_id=3'));
    });

    test('Camino 3: Filtro por búsqueda activo y no vacío', () async {
      String? requestedUrl;
      final mockClient = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiService();
      api.client = mockClient;

      await api.obtenerProductos(busqueda: 'cargador');

      expect(requestedUrl, equals('${Constants.baseUrl}/productos?busqueda=cargador'));
    });

    test('Camino 4: Búsqueda con string vacío (busqueda != null pero isEmpty es true)', () async {
      String? requestedUrl;
      final mockClient = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiService();
      api.client = mockClient;

      // La condición busqueda != null && busqueda.isNotEmpty evalúa a falso por la segunda condición
      await api.obtenerProductos(busqueda: '');

      expect(requestedUrl, equals('${Constants.baseUrl}/productos'));
    });

    test('Camino 5: Ambos filtros combinados (categoriaId y busqueda)', () async {
      String? requestedUrl;
      final mockClient = MockClient((request) async {
        requestedUrl = request.url.toString();
        return http.Response(jsonEncode([]), 200);
      });

      final api = ApiService();
      api.client = mockClient;

      await api.obtenerProductos(categoriaId: 2, busqueda: 'pantalla');

      expect(
        requestedUrl,
        equals('${Constants.baseUrl}/productos?categoria_id=2&busqueda=pantalla'),
      );
    });

    test('Camino 6: Servidor responde error 500 -> dispara Exception', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Internal Server Error', 500);
      });

      final api = ApiService();
      api.client = mockClient;

      expect(
        () async => await api.obtenerProductos(),
        throwsA(isA<Exception>()),
      );
    });

    test('Camino 7: Servidor no responde / falla de red -> excepción de transporte', () async {
      final mockClient = MockClient((request) async {
        throw http.ClientException('Conexión rehusada');
      });

      final api = ApiService();
      api.client = mockClient;

      expect(
        () async => await api.obtenerProductos(),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  group('ApiService.login (Auth Branch & Exception Coverage)', () {
    test('Login exitoso (200 OK) guarda token y usuario en SharedPreferences', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'token': 'jwt_fake_token_123',
            'usuario': {'id': 1, 'email': 'test@intercell.com', 'rol': 'cliente'}
          }),
          200,
        );
      });

      final api = ApiService();
      api.client = mockClient;

      final res = await api.login('test@intercell.com', '123456');

      expect(res['token'], equals('jwt_fake_token_123'));
      final storedToken = await api.obtenerToken();
      expect(storedToken, equals('jwt_fake_token_123'));
    });

    test('Login fallido (400 Bad Request) lanza excepción con mensaje del servidor', () async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'mensaje': 'Correo o contraseña incorrectos'}),
          400,
        );
      });

      final api = ApiService();
      api.client = mockClient;

      expect(
        () async => await api.login('test@intercell.com', 'error_pass'),
        throwsA(predicate((e) => e.toString().contains('Correo o contraseña incorrectos'))),
      );
    });
  });
}

