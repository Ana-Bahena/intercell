import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../models/usuario.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  http.Client client = http.Client();
  String? _token;

  // ==================== TOKEN ====================
  Future<void> guardarToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<String?> obtenerToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('token');
    return _token;
  }

  Future<void> eliminarToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('usuario');
  }

  Future<Map<String, String>> _headers({bool conAuth = false}) async {
    final headers = {'Content-Type': 'application/json'};
    if (conAuth) {
      final token = await obtenerToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  dynamic _parseJson(http.Response response) {
    try {
      return jsonDecode(response.body);
    } catch (e) {
      if (response.body.trim().startsWith('<')) {
        throw Exception(
          'Error ${response.statusCode}: El servidor respondió HTML en lugar de JSON. Verifica que el backend esté ejecutándose.',
        );
      }
      throw Exception('Respuesta no válida del servidor.');
    }
  }

  List<dynamic> _parseListResponse(http.Response response) {
    final decoded = _parseJson(response);
    if (decoded is List) {
      return decoded;
    } else if (decoded is Map<String, dynamic> && decoded.containsKey('data') && decoded['data'] is List) {
      return decoded['data'] as List<dynamic>;
    }
    return [];
  }

  // ==================== AUTH ====================
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await client
        .post(
          Uri.parse('${Constants.baseUrl}/auth/login'),
          headers: await _headers(),
          body: jsonEncode({'email': email, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));

    final data = _parseJson(response);

    if (response.statusCode == 200) {
      await guardarToken(data['token']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('usuario', jsonEncode(data['usuario']));
      return data;
    } else {
      throw Exception(data['mensaje'] ?? 'Error al iniciar sesión');
    }
  }

  Future<Map<String, dynamic>> registro({
    required String nombre,
    String? apellido,
    required String email,
    String? telefono,
    required String password,
    required String rol, // 'cliente' o 'vendedor'
  }) async {
    final response = await http.post(
      Uri.parse('${Constants.baseUrl}/auth/registro'),
      headers: await _headers(),
      body: jsonEncode({
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'telefono': telefono,
        'password': password,
        'rol': rol,
      }),
    );

    final data = _parseJson(response);

    if (response.statusCode == 201) {
      await guardarToken(data['token']);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('usuario', jsonEncode(data['usuario']));
      return data;
    } else {
      throw Exception(data['mensaje'] ?? 'Error al registrarse');
    }
  }

  Future<Map<String, dynamic>> actualizarPerfil({
    required String nombre,
    String? apellido,
    String? email,
    String? telefono,
    String? password,
  }) async {
    final response = await http.put(
      Uri.parse('${Constants.baseUrl}/usuarios/perfil'),
      headers: await _headers(conAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'apellido': apellido,
        if (email != null && email.isNotEmpty) 'email': email,
        'telefono': telefono,
        if (password != null && password.isNotEmpty) 'password': password,
      }),
    );

    final data = _parseJson(response);

    if (response.statusCode == 200) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('usuario', jsonEncode(data['usuario']));
      return data;
    } else {
      throw Exception(data['mensaje'] ?? 'Error al actualizar perfil');
    }
  }

  Future<Usuario?> obtenerUsuarioActual() async {
    final prefs = await SharedPreferences.getInstance();
    final usuarioStr = prefs.getString('usuario');
    if (usuarioStr == null) return null;
    return Usuario.fromJson(jsonDecode(usuarioStr));
  }

  // ==================== CATEGORÍAS ====================
  Future<List<dynamic>> obtenerCategorias() async {
    final response = await http.get(
      Uri.parse('${Constants.baseUrl}/categorias'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return _parseListResponse(response);
    } else {
      throw Exception('Error al obtener categorías');
    }
  }

  // ==================== PRODUCTOS ====================
  Future<List<dynamic>> obtenerProductos({int? categoriaId, String? busqueda}) async {
    String url = '${Constants.baseUrl}/productos';
    final params = <String>[];
    if (categoriaId != null) params.add('categoria_id=$categoriaId');
    if (busqueda != null && busqueda.isNotEmpty) params.add('busqueda=$busqueda');
    if (params.isNotEmpty) url += '?${params.join('&')}';

    final response = await client
        .get(Uri.parse(url), headers: await _headers())
        .timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return _parseListResponse(response);
    } else {
      throw Exception('Error al obtener productos');
    }
  }

  Future<Map<String, dynamic>> obtenerProducto(int id) async {
    final response = await http.get(
      Uri.parse('${Constants.baseUrl}/productos/$id'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Producto no encontrado');
    }
  }

  /*ANTES
  Future<Map<String, dynamic>> crearProducto(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('${Constants.baseUrl}/productos'),
      headers: await _headers(conAuth: true),
      body: jsonEncode(data),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['mensaje'] ?? 'Error al crear producto');
    }
  }
   */

  Future<Map<String, dynamic>> crearProducto({
    required String nombre,
    String? descripcion,
    required double precio,
    required int stock,
    required int categoriaId,
    XFile? imagen,
  }) async {
    final token = await obtenerToken();
    final uri = Uri.parse('${Constants.baseUrl}/productos');

    final request = http.MultipartRequest('POST', uri);

    // Headers
    request.headers['Authorization'] = 'Bearer $token';

    // Campos de texto
    request.fields['nombre'] = nombre;
    if (descripcion != null && descripcion.isNotEmpty) {
      request.fields['descripcion'] = descripcion;
    }
    request.fields['precio'] = precio.toString();
    request.fields['stock'] = stock.toString();
    request.fields['categoria_id'] = categoriaId.toString();

    // Imagen (compatible con Web/PWA y Móvil)
    if (imagen != null) {
      final bytes = await imagen.readAsBytes();
      final nombreArchivo = imagen.name.contains('.') ? imagen.name : 'producto.jpg';
      request.files.add(
        http.MultipartFile.fromBytes(
          'imagen', // debe coincidir con upload.single('imagen')
          bytes,
          filename: nombreArchivo,
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    final body = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['mensaje'] ?? 'Error al crear producto');
    }
  }

  Future<List<dynamic>> obtenerMisProductos() async {
    final response = await http.get(
      Uri.parse('${Constants.baseUrl}/productos/mis-productos/lista'),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener mis productos');
    }
  }

  // ==================== VENTAS ====================
  Future<Map<String, dynamic>> realizarCompra({
    required List<Map<String, dynamic>> items,
    String? ultimos4Digitos,
  }) async {
    final response = await http.post(
      Uri.parse('${Constants.baseUrl}/ventas'),
      headers: await _headers(conAuth: true),
      body: jsonEncode({
        'items': items,
        'ultimos_4_digitos': ultimos4Digitos,
      }),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['mensaje'] ?? 'Error al realizar la compra');
    }
  }

  Future<List<dynamic>> obtenerMisCompras() async {
    final response = await http.get(
      Uri.parse('${Constants.baseUrl}/ventas/mis-compras'),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener compras');
    }
  }

  Future<List<dynamic>> obtenerMisVentas() async {
    final response = await http.get(
      Uri.parse('${Constants.baseUrl}/ventas/mis-ventas'),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener ventas');
    }
  }

  // ==================== EDITAR PRODUCTO ====================
  Future<Map<String, dynamic>> actualizarProducto({
    required int id,
    String? nombre,
    String? descripcion,
    double? precio,
    int? stock,
    int? categoriaId,
    String? estado,
  }) async {
    final response = await client.put(
      Uri.parse('${Constants.baseUrl}/productos/$id'),
      headers: await _headers(conAuth: true),
      body: jsonEncode({
        'nombre': ?nombre,
        'descripcion': ?descripcion,
        'precio': ?precio,
        'stock': ?stock,
        'categoria_id': ?categoriaId,
        'estado': ?estado,
      }),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 200) {
      return body;
    } else {
      throw Exception(body['mensaje'] ?? 'Error al actualizar producto');
    }
  }

  // ==================== ELIMINAR PRODUCTO ====================
  Future<void> eliminarProducto(int id) async {
    final response = await http.delete(
      Uri.parse('${Constants.baseUrl}/productos/$id'),
      headers: await _headers(conAuth: true),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['mensaje'] ?? 'Error al eliminar producto');
    }
  }

  // ==================== ADMIN: USUARIOS ====================
  Future<List<dynamic>> obtenerUsuarios({String? rol}) async {
    String url = '${Constants.baseUrl}/usuarios';
    if (rol != null) url += '?rol=$rol';

    final response = await http.get(
      Uri.parse(url),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener usuarios');
    }
  }

  Future<void> cambiarEstadoUsuario(int id, String estado) async {
    final response = await http.put(
      Uri.parse('${Constants.baseUrl}/usuarios/$id/estado'),
      headers: await _headers(conAuth: true),
      body: jsonEncode({'estado': estado}),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['mensaje'] ?? 'Error al cambiar estado');
    }
  }

  Future<void> eliminarUsuario(int id) async {
    final response = await http.delete(
      Uri.parse('${Constants.baseUrl}/usuarios/$id'),
      headers: await _headers(conAuth: true),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['mensaje'] ?? 'Error al eliminar usuario');
    }
  }

  // ==================== ADMIN: PRODUCTOS DE VENDEDORES ====================
  Future<List<dynamic>> obtenerProductosVendedores({String? busqueda}) async {
    String url = '${Constants.baseUrl}/productos/admin/vendedores';
    if (busqueda != null && busqueda.isNotEmpty) {
      url += '?busqueda=$busqueda';
    }

    final response = await http.get(
      Uri.parse(url),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener productos de vendedores');
    }
  }

  // ==================== ADMIN: HISTORIAL DE VENTAS ====================
  Future<List<dynamic>> obtenerHistorialAdmin({String? tipo}) async {
    String url = '${Constants.baseUrl}/ventas/admin/historial';
    if (tipo != null) url += '?tipo=$tipo';

    final response = await http.get(
      Uri.parse(url),
      headers: await _headers(conAuth: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Error al obtener historial');
    }
  }

  // ==================== ADMIN: CREAR USUARIO ====================
  Future<Map<String, dynamic>> crearUsuario({
    required String nombre,
    String? apellido,
    required String email,
    String? telefono,
    required String password,
    required String rol, // 'cliente' o 'vendedor'
  }) async {
    final response = await http.post(
      Uri.parse('${Constants.baseUrl}/usuarios'),
      headers: await _headers(conAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'apellido': apellido,
        'email': email,
        'telefono': telefono,
        'password': password,
        'rol': rol,
      }),
    );

    final body = jsonDecode(response.body);
    if (response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['mensaje'] ?? 'Error al crear usuario');
    }
  }

}

