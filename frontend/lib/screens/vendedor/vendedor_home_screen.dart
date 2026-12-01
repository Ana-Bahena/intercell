import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/usuario.dart';
import '../../models/producto.dart';
import '../auth/login_screen.dart';
import '../auth/editar_perfil_screen.dart';
import 'agregar_producto_screen.dart';
import '../../utils/constants.dart';
import 'package:intl/intl.dart';
import 'editar_producto_screen.dart';

class VendedorHomeScreen extends StatefulWidget {
  const VendedorHomeScreen({super.key});

  @override
  State<VendedorHomeScreen> createState() => _VendedorHomeScreenState();
}

class _VendedorHomeScreenState extends State<VendedorHomeScreen> {
  int _currentIndex = 0;
  Usuario? _usuario;
  final ApiService _api = ApiService();

  // Productos del vendedor
  List<Producto> _misProductos = [];
  bool _cargandoProductos = true;
  String _busqueda = '';
  final TextEditingController _busquedaController = TextEditingController();

  // Ventas
  List<dynamic> _misVentas = [];
  bool _cargandoVentas = true;

  @override
  void initState() {
    super.initState();
    _cargarUsuario();
    _cargarMisProductos();
  }

  Future<void> _cargarUsuario() async {
    final usuario = await _api.obtenerUsuarioActual();
    setState(() => _usuario = usuario);
  }

  Future<void> _cargarMisProductos() async {
    setState(() => _cargandoProductos = true);
    try {
      final data = await _api.obtenerMisProductos();
      setState(() {
        _misProductos = data.map((e) => Producto.fromJson(e)).toList();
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

  Future<void> _cargarMisVentas() async {
    setState(() => _cargandoVentas = true);
    try {
      final data = await _api.obtenerMisVentas();
      setState(() {
        _misVentas = data;
        _cargandoVentas = false;
      });
    } catch (e) {
      setState(() => _cargandoVentas = false);
      debugPrint('Error ventas: $e');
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

  List<Producto> get _productosFiltrados {
    if (_busqueda.isEmpty) return _misProductos;
    return _misProductos
        .where((p) =>
    p.nombre.toLowerCase().contains(_busqueda.toLowerCase()) ||
        p.categoria.toLowerCase().contains(_busqueda.toLowerCase()))
        .toList();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pantallas = [
      _buildProductos(),
      _buildVentas(),
      _buildPerfil(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _currentIndex == 0
              ? 'Mis Productos'
              : _currentIndex == 1
              ? 'Mis Ventas'
              : 'Mi Perfil',
        ),
      ),
      body: pantallas[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
          if (index == 1) {
            _cargarMisVentas(); // Recargar al entrar a Ventas
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Productos',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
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
              builder: (_) => const AgregarProductoScreen(),
            ),
          );

          // Si se creó un producto, recargamos la lista
          if (resultado == true) {
            _cargarMisProductos();
          }
        },
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Nuevo Producto'),
      )
          : null,
    );
  }

  // ===================== MIS PRODUCTOS =====================
  Widget _buildProductos() {
    return Column(
      children: [
        // Buscador
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _busquedaController,
            decoration: InputDecoration(
              hintText: 'Buscar mis productos...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busqueda.isNotEmpty
                  ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _busquedaController.clear();
                  setState(() => _busqueda = '');
                },
              )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (value) {
              setState(() => _busqueda = value.trim());
            },
          ),
        ),

        // Lista
        Expanded(
          child: _cargandoProductos
              ? const Center(child: CircularProgressIndicator())
              : _productosFiltrados.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.inventory_2_outlined,
                    size: 70, color: Colors.grey.shade400),
                const SizedBox(height: 16),
                Text(
                  _misProductos.isEmpty
                      ? 'Aún no tienes productos'
                      : 'No se encontraron resultados',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                if (_misProductos.isEmpty)
                  Text(
                    'Presiona "Nuevo Producto" para agregar',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
              ],
            ),
          )
              : RefreshIndicator(
            onRefresh: _cargarMisProductos,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 8),
              itemCount: _productosFiltrados.length,
              itemBuilder: (context, index) {
                final producto = _productosFiltrados[index];
                return _ProductoListTile(
                  producto: producto,
                  onActualizado: _cargarMisProductos,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  // ===================== MIS VENTAS =====================
  Widget _buildVentas() {
    if (_cargandoVentas) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_misVentas.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.bar_chart_outlined, size: 70, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Aún no tienes ventas',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              'Cuando alguien compre tus productos aparecerán aquí',
              style: TextStyle(color: Colors.grey.shade500),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final formatoFecha = DateFormat('dd/MM/yyyy HH:mm');
    final formatoMoneda = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    // Calcular total general de ventas
    double totalGeneral = 0;
    for (var v in _misVentas) {
      totalGeneral += double.tryParse(v['subtotal'].toString()) ?? 0;
    }

    return Column(
      children: [
        // Resumen superior
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text(
                    '${_misVentas.length}',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const Text('Ventas', style: TextStyle(fontSize: 13)),
                ],
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey.shade400,
              ),
              Column(
                children: [
                  Text(
                    formatoMoneda.format(totalGeneral),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const Text('Ventas Totales', style: TextStyle(fontSize: 13)),
                ],
              ),
            ],
          ),
        ),

        // Lista de ventas
        Expanded(
          child: RefreshIndicator(
            onRefresh: _cargarMisVentas,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _misVentas.length,
              itemBuilder: (context, index) {
                final venta = _misVentas[index];
                final fecha = DateTime.tryParse(venta['fecha_venta'] ?? '') ??
                    DateTime.now();
                final subtotal =
                    double.tryParse(venta['subtotal'].toString()) ?? 0.0;
                final rawImg = venta['imagen_principal'] ?? venta['imagenPrincipal'];
                final url = rawImg != null && rawImg.toString().isNotEmpty
                    ? (rawImg.toString().startsWith('http')
                        ? rawImg.toString()
                        : '${Constants.imageBaseUrl}${rawImg.toString()}')
                    : null;

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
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
                      venta['nombre_producto'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          'Cliente: ${venta['cliente_nombre'] ?? 'Desconocido'}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          formatoFecha.format(fecha),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatoMoneda.format(subtotal),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        Text(
                          'x${venta['cantidad']}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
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
          Text(_usuario!.email, style: TextStyle(color: Colors.grey.shade600)),
          const SizedBox(height: 8),
          Chip(
            label: Text(_usuario!.rol.toUpperCase()),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          ),
          const SizedBox(height: 32),
          ListTile(
            leading: const Icon(Icons.phone),
            title: const Text('Teléfono'),
            subtitle: Text(_usuario!.telefono ?? 'No registrado'),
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
                if (res == true) {
                  final u = await _api.obtenerUsuarioActual();
                  setState(() => _usuario = u);
                }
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

// ===================== TILE DE PRODUCTO =====================

/*
class _ProductoListTile extends StatelessWidget {
  final Producto producto;

  const _ProductoListTile({required this.producto});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 40,
            height: 40,
            color: Colors.grey.shade100,
            child: producto.imagenPrincipal != null &&
                producto.imagenPrincipal!.isNotEmpty
                ? Image.network(
                    producto.imagenPrincipal!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.image_not_supported,
                      color: Colors.grey,
                    ),
                  )
                : const Icon(Icons.image_outlined, color: Colors.grey),
            ),
          ),
        title: Text(
          producto.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        /* ANTES
        subtitle: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              producto.categoria,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 2),
            Text(
              'Stock: ${producto.stock}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        */
        subtitle: Text(
          '${producto.categoria}  •  Stock: ${producto.stock}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\$${producto.precio.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 1),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: producto.estado == 'activo'
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                producto.estado,
                style: TextStyle(
                  fontSize: 7,
                  color: producto.estado == 'activo'
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                ),
              ),
            ),
          ],
        ),
        onTap: () {
          // Más adelante: editar producto
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Producto: ${producto.nombre}')),
          );
        },
      ),
    );
  }
}
*/

// ===================== TILE DE PRODUCTO =====================
class _ProductoListTile extends StatelessWidget {
  final Producto producto;
  final VoidCallback onActualizado;

  const _ProductoListTile({required this.producto, required this.onActualizado,});

  Future<void> _eliminar(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar producto'),
        content: Text(
        '¿Estás seguro de eliminar "${producto.nombre}"?\nEsta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
        ),
      ],
    ),
  );

    if (confirmar != true) return;

    try {
      await ApiService().eliminarProducto(producto.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Producto eliminado'),
            backgroundColor: Colors.green,
          ),
        );
        onActualizado();
      }
    } catch (e) {
      if (context.mounted) {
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
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final urlImagen = producto.imagenPrincipal != null &&
        producto.imagenPrincipal!.isNotEmpty
        ? (producto.imagenPrincipal!.startsWith('http')
        ? producto.imagenPrincipal!
        : '${Constants.imageBaseUrl}${producto.imagenPrincipal}')
        : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 40,
            height: 40,
            color: Colors.grey.shade100,
            child: Container(
              width: 60,
              height: 60,
              color: Colors.grey.shade100,
              child: urlImagen != null
                  ? Image.network(
                urlImagen,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.image_not_supported,
                  color: Colors.grey,
                ),
              )
                  : const Icon(Icons.image_outlined, color: Colors.grey),
            ),
            /*
            child: Builder(
              builder: (context) {
                final imagen = producto.imagenPrincipal;

                if (imagen == null || imagen.isEmpty) {
                  return const Icon(Icons.image_outlined, color: Colors.grey);
                }

                final urlCompleta = imagen.startsWith('http')
                    ? imagen
                    : '${Constants.imageBaseUrl}$imagen';

                return Image.network(
                  urlCompleta,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.image_not_supported,
                    color: Colors.grey,
                  ),
                );
              },
            ),
            */
          ),
        ),
        title: Text(
          producto.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              producto.categoria,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            Text(
              'Stock: ${producto.stock}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        /*
        subtitle: Text(
          '${producto.categoria}  •  Stock: ${producto.stock}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
         */
        /*
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\$${producto.precio.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 1),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: producto.estado == 'activo'
                    ? Colors.green.shade50
                    : Colors.red.shade50,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                producto.estado,
                style: TextStyle(
                  fontSize: 7,
                  color: producto.estado == 'activo'
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                ),
              ),
            ),
          ],
        ),
        */
        /*
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Producto: ${producto.nombre}')),
          );
        },
      ),
    );
  }
}
*/

        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '\$${producto.precio.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: producto.estado == 'activo'
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    producto.estado,
                    style: TextStyle(
                      fontSize: 10,
                      color: producto.estado == 'activo'
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) async {
                if (value == 'editar') {
                  final resultado = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          EditarProductoScreen(producto: producto),
                    ),
                  );
                  if (resultado == true) {
                    onActualizado();
                  }
                } else if (value == 'eliminar') {
                  await _eliminar(context);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'editar',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 20),
                      SizedBox(width: 10),
                      Text('Editar'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'eliminar',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline, size: 20, color: Colors.red),
                      SizedBox(width: 10),
                      Text('Eliminar', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
