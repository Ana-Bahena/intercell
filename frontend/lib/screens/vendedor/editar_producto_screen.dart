import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../models/producto.dart';
import '../../models/categoria.dart';
import '../../utils/constants.dart';

class EditarProductoScreen extends StatefulWidget {
  final Producto producto;

  const EditarProductoScreen({super.key, required this.producto});

  @override
  State<EditarProductoScreen> createState() => _EditarProductoScreenState();
}

class _EditarProductoScreenState extends State<EditarProductoScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nombreController;
  late TextEditingController _descripcionController;
  late TextEditingController _precioController;
  late TextEditingController _stockController;

  final ApiService _api = ApiService();

  List<Categoria> _categorias = [];
  int? _categoriaId;
  String _estado = 'activo';
  bool _cargando = false;
  bool _cargandoCategorias = true;

  @override
  void initState() {
    super.initState();
    final p = widget.producto;
    _nombreController = TextEditingController(text: p.nombre);
    _descripcionController = TextEditingController(text: p.descripcion ?? '');
    _precioController = TextEditingController(text: p.precio.toStringAsFixed(2));
    _stockController = TextEditingController(text: p.stock.toString());
    _categoriaId = p.categoriaId;
    _estado = p.estado;
    _cargarCategorias();
  }

  Future<void> _cargarCategorias() async {
    try {
      final data = await _api.obtenerCategorias();
      setState(() {
        _categorias = data.map((e) => Categoria.fromJson(e)).toList();
        _cargandoCategorias = false;
      });
    } catch (e) {
      setState(() => _cargandoCategorias = false);
    }
  }

  Future<void> _guardarCambios() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoriaId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una categoría')),
      );
      return;
    }

    setState(() => _cargando = true);

    try {
      await _api.actualizarProducto(
        id: widget.producto.id,
        nombre: _nombreController.text.trim(),
        descripcion: _descripcionController.text.trim(),
        precio: double.parse(_precioController.text.trim()),
        stock: int.parse(_stockController.text.trim()),
        categoriaId: _categoriaId,
        estado: _estado,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto actualizado correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true); // true = se actualizó
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final urlImagen = widget.producto.imagenPrincipal != null &&
        widget.producto.imagenPrincipal!.isNotEmpty
        ? (widget.producto.imagenPrincipal!.startsWith('http')
        ? widget.producto.imagenPrincipal!
        : '${Constants.imageBaseUrl}${widget.producto.imagenPrincipal}')
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Producto'),
        centerTitle: true,
      ),
      body: _cargandoCategorias
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Imagen actual (solo visualización)
              Center(
                child: Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: urlImagen != null
                      ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      urlImagen,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.image_not_supported,
                        size: 50,
                        color: Colors.grey,
                      ),
                    ),
                  )
                      : const Icon(Icons.image_outlined,
                      size: 50, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 8),
              const Center(
                child: Text(
                  'La imagen no se puede cambiar en esta versión',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
              const SizedBox(height: 24),

              // Nombre
              TextFormField(
                controller: _nombreController,
                decoration: _decoration(
                    'Nombre del producto', Icons.shopping_bag_outlined),
                validator: (v) =>
                v == null || v.isEmpty ? 'Ingresa el nombre' : null,
              ),
              const SizedBox(height: 14),

              // Descripción
              TextFormField(
                controller: _descripcionController,
                maxLines: 3,
                decoration: _decoration(
                    'Descripción', Icons.description_outlined),
              ),
              const SizedBox(height: 14),

              // Precio y Stock
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _precioController,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      decoration:
                      _decoration('Precio', Icons.attach_money),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Requerido';
                        if (double.tryParse(v) == null) {
                          return 'Número inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      decoration: _decoration(
                          'Stock', Icons.inventory_2_outlined),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Requerido';
                        if (int.tryParse(v) == null) {
                          return 'Número inválido';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Categoría
              DropdownButtonFormField<int>(
                initialValue: _categoriaId,
                decoration:
                _decoration('Categoría', Icons.category_outlined),
                items: _categorias.map((cat) {
                  return DropdownMenuItem(
                    value: cat.id,
                    child: Text(cat.nombre),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _categoriaId = value);
                },
                validator: (v) =>
                v == null ? 'Selecciona una categoría' : null,
              ),
              const SizedBox(height: 14),

              // Estado
              DropdownButtonFormField<String>(
                initialValue: _estado,
                decoration:
                _decoration('Estado', Icons.toggle_on_outlined),
                items: const [
                  DropdownMenuItem(
                      value: 'activo', child: Text('Activo')),
                  DropdownMenuItem(
                      value: 'inactivo', child: Text('Inactivo')),
                  DropdownMenuItem(
                      value: 'agotado', child: Text('Agotado')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _estado = value);
                  }
                },
              ),
              const SizedBox(height: 32),

              // Botón Guardar
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _cargando ? null : _guardarCambios,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _cargando
                      ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Guardar Cambios',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

