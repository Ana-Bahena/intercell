import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/usuario.dart';
import '../../models/producto.dart';
import '../../models/categoria.dart';
import '../auth/login_screen.dart';
import '../auth/editar_perfil_screen.dart';
import '../../utils/constants.dart';
import 'detalle_producto_screen.dart';
import 'package:intl/intl.dart';

class ClienteHomeScreen extends StatefulWidget {
  const ClienteHomeScreen({super.key});

  @override
  State<ClienteHomeScreen> createState() => _ClienteHomeScreenState();
}

class _ClienteHomeScreenState extends State<ClienteHomeScreen> {
  int _currentIndex = 0;
  Usuario? _usuario;
  final ApiService _api = ApiService();

  // Datos del catálogo
  List<Producto> _productos = [];
  List<Categoria> _categorias = [];
  int? _categoriaSeleccionada;
  String _busqueda = '';
  bool _cargandoProductos = true;
  final TextEditingController _busquedaController = TextEditingController();
  // Compras
  List<dynamic> _compras = [];
  bool _cargandoCompras = true;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
    _cargarCategorias();
    _cargarProductos();
    _cargarCompras();
  }

  Future<void> _cargarUsuario() async {
    final usuario = await _api.obtenerUsuarioActual();
    setState(() => _usuario = usuario);
  }

  Future<void> _cargarCategorias() async {
    try {
      final data = await _api.obtenerCategorias();
      setState(() {
        _categorias = data.map((e) => Categoria.fromJson(e)).toList();
      });
    } catch (e) {
      debugPrint('Error categorías: $e');
    }
  }

  Future<void> _cargarProductos() async {
    setState(() => _cargandoProductos = true);
    try {
      final data = await _api.obtenerProductos(
        categoriaId: _categoriaSeleccionada,
        busqueda: _busqueda.isEmpty ? null : _busqueda,
      );
      setState(() {
        _productos = data.map((e) => Producto.fromJson(e)).toList();
        _cargandoProductos = false;
      });
    } catch (e) {
      setState(() => _cargandoProductos = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cargar productos: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  Future<void> _cargarCompras() async {
    setState(() => _cargandoCompras = true);
    try {
      final data = await _api.obtenerMisCompras();
      setState(() {
        _compras = data;
        _cargandoCompras = false;
      });
    } catch (e) {
      setState(() => _cargandoCompras = false);
      debugPrint('Error compras: $e');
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

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pantallas = [
      _buildCatalogo(),
      _buildMisCompras(),
      _buildPerfil(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? 'Catálogo'
              : _currentIndex == 1
              ? 'Mis Compras'
              : 'Mi Perfil',
        ),
      ),
      body: pantallas[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          // Recargar compras cuando se entra a esa pestaña
          if (index == 1) {
            _cargarCompras();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Catálogo',
          ),
          NavigationDestination(
            icon: Icon(Icons.shopping_bag_outlined),
            selectedIcon: Icon(Icons.shopping_bag),
            label: 'Mis Compras',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  // ===================== CATÁLOGO =====================
  Widget _buildCatalogo() {
    return Column(
      children: [
        // Buscador
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _busquedaController,
            decoration: InputDecoration(
              hintText: 'Buscar productos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busqueda.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _busquedaController.clear();
                  setState(() => _busqueda = '');
                  _cargarProductos();
                },
              )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onSubmitted: (value) {
              setState(() => _busqueda = value.trim());
              _cargarProductos();
            },
          ),
        ),

        // Filtro de categorías (horizontal)
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              // Chip "Todos"
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  label: const Text('Todos'),
                  selected: _categoriaSeleccionada == null,
                  onSelected: (_) {
                    setState(() => _categoriaSeleccionada = null);
                    _cargarProductos();
                  },
                ),
              ),
              // Chips de cada categoría
              ..._categorias.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(cat.nombre),
                    selected: _categoriaSeleccionada == cat.id,
                    onSelected: (_) {
                      setState(() => _categoriaSeleccionada = cat.id);
                      _cargarProductos();
                    },
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 8),

        // Lista de productos
        Expanded(
          child: _cargandoProductos
              ? const Center(child: CircularProgressIndicator())
              : _productos.isEmpty
              ? const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inventory_2_outlined, size: 70, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No hay productos disponibles',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ],
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarProductos,
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.60,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: _productos.length,
              itemBuilder: (context, index) {
                final producto = _productos[index];
                return _ProductoCard(producto: producto);
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===================== MIS COMPRAS =====================
  Widget _buildMisCompras() {
    if (_cargandoCompras) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_compras.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 70, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Aún no tienes compras',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Cuando compres un producto aparecerá aquí',
              style: TextStyle(color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');
    final formatoMoneda = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return RefreshIndicator(
      onRefresh: _cargarCompras,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _compras.length,
        itemBuilder: (context, index) {
          final compra = _compras[index];
          final fecha = (DateTime.tryParse(compra['fecha_venta'] ?? '') ?? DateTime.now()).toLocal();
          //OPCION 2 DE FECHA
          //final fecha = DateTime.parse(compra['fecha_venta']).toLocal();
          //OPCION 3 DE FECHA
          //final fecha = DateTime.parse(compra['fecha_venta']);
          final items = compra['items'] as List<dynamic>? ?? [];
          final total = double.tryParse(compra['total'].toString()) ?? 0.0;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Encabezado
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatoFecha.format(fecha),
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          compra['estado'] ?? 'completada',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  // Ítems de la compra
                  ...items.map((item) {
                    final rawImg = item['imagen_principal'] ?? item['imagenPrincipal'];
                    final url = rawImg != null && rawImg.toString().isNotEmpty
                        ? (rawImg.toString().startsWith('http')
                            ? rawImg.toString()
                            : '${Constants.imageBaseUrl}${rawImg.toString()}')
                        : null;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              width: 40,
                              height: 40,
                              color: Colors.grey.shade100,
                              child: url != null
                                  ? Image.network(
                                      url,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) =>
                                          const Icon(Icons.image, size: 20),
                                    )
                                  : const Icon(Icons.image_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item['nombre_producto'] ?? '',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                          ),
                          Text(
                            'x${item['cantidad']}',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            formatoMoneda.format(
                              double.tryParse(item['subtotal'].toString()) ?? 0,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 20),

                  // Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        formatoMoneda.format(total),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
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
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            child: Text(
              _usuario!.nombre[0].toUpperCase(),
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _usuario!.nombreCompleto,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            _usuario!.email,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Chip(
            label: Text(
              _usuario!.rol.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          ),
          const SizedBox(height: 32),
          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Teléfono'),
            subtitle: Text(_usuario!.telefono ?? 'No registrado'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Estado'),
            subtitle: Text(_usuario!.estado),
          ),
          const SizedBox(height: 24),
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

// ===================== CARD DE PRODUCTO =====================
class _ProductoCard extends StatelessWidget {
  final Producto producto;

  const _ProductoCard({required this.producto});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DetalleProductoScreen(producto: producto),
            ),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen
          /*
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                color: Colors.grey.shade100,
                child: producto.imagenPrincipal != null &&
                    producto.imagenPrincipal!.isNotEmpty
                    ? Image.network(
                        producto.imagenPrincipal!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.image_not_supported,
                          size: 40,
                          color: Colors.grey,
                        ),
                      )

                    : const Icon(
                  Icons.image_outlined,
                  size: 50,
                  color: Colors.grey,
                ),
              ),
            ), */
            // Imagen
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                color: Colors.grey.shade100,
                child: Builder(
                  builder: (context) {
                    final imagen = producto.imagenPrincipal;

                    if (imagen == null || imagen.isEmpty) {
                      return const Icon(Icons.image_outlined, size: 50, color: Colors.grey);
                    }

                    // Si ya es una URL completa
                    final urlCompleta = imagen.startsWith('http')
                        ? imagen
                        : '${Constants.imageBaseUrl}$imagen';

                    return Image.network(
                      urlCompleta,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.image_not_supported,
                        size: 40,
                        color: Colors.grey,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Información
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      producto.nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      producto.categoria,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '\$${producto.precio.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

