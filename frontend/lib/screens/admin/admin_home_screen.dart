import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import '../../models/usuario.dart';
import '../../models/producto.dart';
import '../../utils/constants.dart';
import '../auth/login_screen.dart';
import '../auth/editar_perfil_screen.dart';
import '../vendedor/agregar_producto_screen.dart';
import '../vendedor/editar_producto_screen.dart';
import 'agregar_usuario_screen.dart';

class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  int _currentIndex = 0;
  Usuario? _usuario;
  final ApiService _api = ApiService();

  // Usuarios
  List<dynamic> _clientes = [];
  List<dynamic> _vendedores = [];
  bool _cargandoUsuarios = true;
  int _tabUsuarios = 0; // 0=clientes, 1=vendedores
  String _busquedaUsuarios = '';
  final TextEditingController _busquedaUsuariosController =
  TextEditingController();

  // Productos
  List<Producto> _productosPersonales = [];
  List<dynamic> _productosVendedores = [];
  bool _cargandoProductos = true;
  int _tabProductos = 0; // 0=personales, 1=vendedores
  String _busquedaProd = '';
  final TextEditingController _busquedaProdController = TextEditingController();

  // Ventas
  List<dynamic> _ventasPersonales = [];
  List<dynamic> _ventasVendedores = [];
  bool _cargandoVentas = true;
  int _tabVentas = 0; // 0=personales, 1=vendedores

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
    _cargarUsuarios();
    _cargarProductos();
    _cargarVentas();
  }

  Future<void> _cargarUsuario() async {
    final u = await _api.obtenerUsuarioActual();
    setState(() => _usuario = u);
  }

  Future<void> _cargarUsuarios() async {
    setState(() => _cargandoUsuarios = true);
    try {
      final clientes = await _api.obtenerUsuarios(rol: 'cliente');
      final vendedores = await _api.obtenerUsuarios(rol: 'vendedor');
      setState(() {
        _clientes = clientes;
        _vendedores = vendedores;
        _cargandoUsuarios = false;
      });
    } catch (e) {
      setState(() => _cargandoUsuarios = false);
    }
  }

  Future<void> _cargarProductos() async {
    setState(() => _cargandoProductos = true);
    try {
      final personales = await _api.obtenerMisProductos();
      final vendedores = await _api.obtenerProductosVendedores();
      setState(() {
        _productosPersonales =
            personales.map((e) => Producto.fromJson(e)).toList();
        _productosVendedores = vendedores;
        _cargandoProductos = false;
      });
    } catch (e) {
      setState(() => _cargandoProductos = false);
    }
  }

  Future<void> _cargarVentas() async {
    setState(() => _cargandoVentas = true);
    try {
      final personales =
      await _api.obtenerHistorialAdmin(tipo: 'personales');
      final vendedores =
      await _api.obtenerHistorialAdmin(tipo: 'vendedores');
      setState(() {
        _ventasPersonales = personales;
        _ventasVendedores = vendedores;
        _cargandoVentas = false;
      });
    } catch (e) {
      setState(() => _cargandoVentas = false);
    }
  }

  Future<void> _cerrarSesion() async {
    await _api.eliminarToken();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
    );
  }

  Future<void> _cambiarEstado(int id, String estadoActual) async {
    final nuevoEstado = estadoActual == 'activo' ? 'inactivo' : 'activo';
    try {
      await _api.cambiarEstadoUsuario(id, nuevoEstado);
      _cargarUsuarios();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Usuario marcado como $nuevoEstado'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  Future<void> _eliminarUsuario(int id, String nombre) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar usuario'),
        content:
        Text('¿Eliminar a "$nombre"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    try {
      await _api.eliminarUsuario(id);
      _cargarUsuarios();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Usuario eliminado'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _busquedaUsuariosController.dispose();
    _busquedaProdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pantallas = [
      _buildUsuarios(),
      _buildProductos(),
      _buildVentas(),
      _buildPerfil(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? 'Usuarios'
              : _currentIndex == 1
              ? 'Productos'
              : _currentIndex == 2
              ? 'Ventas'
              : 'Mi Perfil',
        ),
      ),
      body: pantallas[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          setState(() => _currentIndex = i);
          if (i == 0) _cargarUsuarios();
          if (i == 1) _cargarProductos();
          if (i == 2) _cargarVentas();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Usuarios',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Productos',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Ventas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
        onPressed: () async {
          final resultado = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AgregarUsuarioScreen(
                rolInicial:
                _tabUsuarios == 0 ? 'cliente' : 'vendedor',
              ),
            ),
          );
          if (resultado == true) {
            _cargarUsuarios();
          }
        },
        icon: const Icon(Icons.person_add),
        label: const Text('Agregar usuario'),
      )
          : (_currentIndex == 1 && _tabProductos == 0
          ? FloatingActionButton.extended(
        onPressed: () async {
          final r = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AgregarProductoScreen(),
            ),
          );
          if (r == true) _cargarProductos();
        },
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Nuevo Producto'),
      )
          : null),
    );
  }

  // ===================== USUARIOS =====================
  Widget _buildUsuarios() {
    final listaBase = _tabUsuarios == 0 ? _clientes : _vendedores;

    final lista = _busquedaUsuarios.isEmpty
        ? listaBase
        : listaBase.where((u) {
      final nombre =
      '${u['nombre'] ?? ''} ${u['apellido'] ?? ''}'.toLowerCase();
      final email = (u['email'] ?? '').toLowerCase();
      final q = _busquedaUsuarios.toLowerCase();
      return nombre.contains(q) || email.contains(q);
    }).toList();

    return Column(
      children: [
        // Tabs
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Text('Clientes (${_clientes.length})'),
                  selected: _tabUsuarios == 0,
                  onSelected: (_) {
                    setState(() {
                      _tabUsuarios = 0;
                      _busquedaUsuarios = '';
                      _busquedaUsuariosController.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Text('Vendedores (${_vendedores.length})'),
                  selected: _tabUsuarios == 1,
                  onSelected: (_) {
                    setState(() {
                      _tabUsuarios = 1;
                      _busquedaUsuarios = '';
                      _busquedaUsuariosController.clear();
                    });
                  },
                ),
              ),
            ],
          ),
        ),

        // Buscador
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _busquedaUsuariosController,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre o correo...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busquedaUsuarios.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _busquedaUsuariosController.clear();
                  setState(() => _busquedaUsuarios = '');
                },
              )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) {
              setState(() => _busquedaUsuarios = value.trim());
            },
          ),
        ),

        // Lista
        Expanded(
          child: _cargandoUsuarios
              ? const Center(child: CircularProgressIndicator())
              : lista.isEmpty
              ? Center(
            child: Text(
              _busquedaUsuarios.isNotEmpty
                  ? 'No se encontraron resultados'
                  : 'No hay ${_tabUsuarios == 0 ? 'clientes' : 'vendedores'}',
              style: const TextStyle(color: Colors.grey),
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarUsuarios,
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 12),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final u = lista[index];
                final nombre =
                '${u['nombre'] ?? ''} ${u['apellido'] ?? ''}'
                    .trim();
                final activo = u['estado'] == 'activo';

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: activo
                          ? Colors.green.shade100
                          : Colors.red.shade100,
                      child: Text(
                        (u['nombre'] ?? '?')[0].toUpperCase(),
                        style: TextStyle(
                          color: activo
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                      ),
                    ),
                    title: Text(
                      nombre,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(u['email'] ?? ''),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'estado') {
                          _cambiarEstado(u['id'], u['estado']);
                        } else if (value == 'eliminar') {
                          _eliminarUsuario(u['id'], nombre);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'estado',
                          child: Text(activo
                              ? 'Desactivar'
                              : 'Activar'),
                        ),
                        const PopupMenuItem(
                          value: 'eliminar',
                          child: Text(
                            'Eliminar',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===================== PRODUCTOS =====================
  Widget _buildProductos() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Text(
                      'Personales (${_productosPersonales.length})'),
                  selected: _tabProductos == 0,
                  onSelected: (_) {
                    setState(() {
                      _tabProductos = 0;
                      _busquedaProd = '';
                      _busquedaProdController.clear();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: Text(
                      'Vendedores (${_productosVendedores.length})'),
                  selected: _tabProductos == 1,
                  onSelected: (_) {
                    setState(() {
                      _tabProductos = 1;
                      _busquedaProd = '';
                      _busquedaProdController.clear();
                    });
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _cargandoProductos
              ? const Center(child: CircularProgressIndicator())
              : _tabProductos == 0
              ? _buildProductosPersonales()
              : _buildProductosVendedores(),
        ),
      ],
    );
  }

  Widget _buildProductosPersonales() {
    final lista = _busquedaProd.isEmpty
        ? _productosPersonales
        : _productosPersonales.where((p) {
      final q = _busquedaProd.toLowerCase();
      return p.nombre.toLowerCase().contains(q) ||
          p.categoria.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _busquedaProdController,
            decoration: InputDecoration(
              hintText: 'Buscar mis productos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busquedaProd.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _busquedaProdController.clear();
                  setState(() => _busquedaProd = '');
                },
              )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) {
              setState(() => _busquedaProd = value.trim());
            },
          ),
        ),
        Expanded(
          child: _productosPersonales.isEmpty
              ? const Center(
            child: Text(
              'No tienes productos personales',
              style: TextStyle(color: Colors.grey),
            ),
          )
              : lista.isEmpty
              ? const Center(
            child: Text(
              'No se encontraron resultados',
              style: TextStyle(color: Colors.grey),
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarProductos,
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 12),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final p = lista[index];
                final url = p.imagenPrincipal != null &&
                    p.imagenPrincipal!.isNotEmpty
                    ? (p.imagenPrincipal!.startsWith('http')
                    ? p.imagenPrincipal!
                    : '${Constants.imageBaseUrl}${p.imagenPrincipal}')
                    : null;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey.shade100,
                        child: url != null
                            ? Image.network(
                          url,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.image),
                        )
                            : const Icon(Icons.image_outlined),
                      ),
                    ),
                    title: Text(
                      p.nombre,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${p.categoria} · Stock: ${p.stock} · \$${p.precio.toStringAsFixed(2)}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'editar') {
                          final r = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EditarProductoScreen(
                                      producto: p),
                            ),
                          );
                          if (r == true) _cargarProductos();
                        } else if (value == 'eliminar') {
                          try {
                            await _api.eliminarProducto(p.id);
                            _cargarProductos();
                          } catch (_) {}
                        }
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'editar',
                            child: Text('Editar')),
                        PopupMenuItem(
                          value: 'eliminar',
                          child: Text(
                            'Eliminar',
                            style:
                            TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductosVendedores() {
    final lista = _busquedaProd.isEmpty
        ? _productosVendedores
        : _productosVendedores.where((p) {
      final nombre = (p['nombre'] ?? '').toString().toLowerCase();
      final categoria =
      (p['categoria'] ?? '').toString().toLowerCase();
      final vendedor =
      (p['vendedor_nombre'] ?? '').toString().toLowerCase();
      final q = _busquedaProd.toLowerCase();
      return nombre.contains(q) ||
          categoria.contains(q) ||
          vendedor.contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            controller: _busquedaProdController,
            decoration: InputDecoration(
              hintText: 'Buscar por nombre, categoría o vendedor...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busquedaProd.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _busquedaProdController.clear();
                  setState(() => _busquedaProd = '');
                },
              )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) {
              setState(() => _busquedaProd = value.trim());
            },
          ),
        ),
        Expanded(
          child: _productosVendedores.isEmpty
              ? const Center(
            child: Text(
              'No hay productos de vendedores',
              style: TextStyle(color: Colors.grey),
            ),
          )
              : lista.isEmpty
              ? const Center(
            child: Text(
              'No se encontraron resultados',
              style: TextStyle(color: Colors.grey),
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarProductos,
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 12),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final p = lista[index];
                final rawImg = p['imagen_principal'] ?? p['imagenPrincipal'];
                final url = rawImg != null && rawImg.toString().isNotEmpty
                    ? (rawImg.toString().startsWith('http')
                        ? rawImg.toString()
                        : '${Constants.imageBaseUrl}${rawImg.toString()}')
                    : null;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey.shade100,
                        child: url != null
                            ? Image.network(
                                url,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.image),
                              )
                            : const Icon(Icons.image_outlined),
                      ),
                    ),
                    title: Text(
                      p['nombre'] ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${p['categoria'] ?? ''} · Stock: ${p['stock']} · '
                          '\$${double.tryParse(p['precio'].toString())?.toStringAsFixed(2) ?? '0'} · '
                          'Vendedor: ${p['vendedor_nombre'] ?? ''}',
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===================== VENTAS =====================
  Widget _buildVentas() {
    final lista =
    _tabVentas == 0 ? _ventasPersonales : _ventasVendedores;
    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');
    final formatoMoneda =
    NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    double ventasTotales = 0.0;
    for (final v in lista) {
      ventasTotales += double.tryParse(v['subtotal']?.toString() ?? '0') ?? 0.0;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label:
                  Text('Personales (${_ventasPersonales.length})'),
                  selected: _tabVentas == 0,
                  onSelected: (_) => setState(() => _tabVentas = 0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label:
                  Text('Vendedores (${_ventasVendedores.length})'),
                  selected: _tabVentas == 1,
                  onSelected: (_) => setState(() => _tabVentas = 1),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Ventas Totales (${lista.length}):',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
              Text(
                formatoMoneda.format(ventasTotales),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _cargandoVentas
              ? const Center(child: CircularProgressIndicator())
              : lista.isEmpty
              ? const Center(
            child: Text(
              'No hay ventas',
              style: TextStyle(color: Colors.grey),
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarVentas,
            child: ListView.builder(
              padding:
              const EdgeInsets.symmetric(horizontal: 12),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final v = lista[index];
                final fecha = DateTime.tryParse(
                    v['fecha_venta'] ?? '') ??
                    DateTime.now();
                final subtotal = double.tryParse(
                    v['subtotal'].toString()) ??
                    0.0;
                final rawImg = v['imagen_principal'] ?? v['imagenPrincipal'];
                final url = rawImg != null && rawImg.toString().isNotEmpty
                    ? (rawImg.toString().startsWith('http')
                        ? rawImg.toString()
                        : '${Constants.imageBaseUrl}${rawImg.toString()}')
                    : null;

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey.shade100,
                        child: url != null
                            ? Image.network(
                                url,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.image),
                              )
                            : const Icon(Icons.image_outlined),
                      ),
                    ),
                    title: Text(
                      v['nombre_producto'] ?? '',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Cliente: ${v['cliente_nombre'] ?? ''} · '
                          '${v['categoria'] ?? ''} · '
                          '${formatoFecha.format(fecha)}',
                    ),
                    trailing: Column(
                      mainAxisAlignment:
                      MainAxisAlignment.center,
                      crossAxisAlignment:
                      CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatoMoneda.format(subtotal),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context)
                                .colorScheme
                                .primary,
                          ),
                        ),
                        Text(
                          'x${v['cantidad']}',
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===================== PERFIL =====================
  Widget _buildPerfil() {
    if (_usuario == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          CircleAvatar(
            radius: 50,
            backgroundColor:
            Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              _usuario!.nombre[0].toUpperCase(),
              style: const TextStyle(
                  fontSize: 40, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _usuario!.nombreCompleto,
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(_usuario!.email,
              style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 8),
          Chip(
            label: const Text('ADMINISTRADOR'),
            backgroundColor: Colors.orange.shade100,
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final res = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditarPerfilScreen(usuario: _usuario!),
                  ),
                );
                if (res == true) _cargarUsuario();
              },
              icon: const Icon(Icons.edit),
              label: const Text('Editar perfil'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}