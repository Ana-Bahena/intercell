import 'package:flutter/material.dart';
import '../../models/producto.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';

class DetalleProductoScreen extends StatefulWidget {
  final Producto producto;

  const DetalleProductoScreen({super.key, required this.producto});

  @override
  State<DetalleProductoScreen> createState() => _DetalleProductoScreenState();
}

class _DetalleProductoScreenState extends State<DetalleProductoScreen> {
  int _cantidad = 1;
  bool _comprando = false;
  final ApiService _api = ApiService();

  // Controladores del formulario de tarjeta (simulación)
  final _numeroTarjetaController = TextEditingController();
  final _nombreTitularController = TextEditingController();
  final _fechaController = TextEditingController();
  final _cvvController = TextEditingController();

  String get _urlImagen {
    final img = widget.producto.imagenPrincipal;
    if (img == null || img.isEmpty) return '';
    if (img.startsWith('http')) return img;
    return '${Constants.imageBaseUrl}$img';
  }

  Future<void> _realizarCompra() async {
    // Validaciones básicas de la tarjeta simulada
    if (_numeroTarjetaController.text.replaceAll(' ', '').length < 15) {
      _mostrarError('Número de tarjeta inválido');
      return;
    }
    if (_nombreTitularController.text.trim().isEmpty) {
      _mostrarError('Ingresa el nombre del titular');
      return;
    }
    if (_fechaController.text.length < 4) {
      _mostrarError('Fecha de vencimiento inválida (MM/AA)');
      return;
    }
    if (_cvvController.text.length < 3) {
      _mostrarError('CVV inválido');
      return;
    }

    setState(() => _comprando = true);

    try {
      final ultimos4 = _numeroTarjetaController.text
          .replaceAll(' ', '')
          .substring(_numeroTarjetaController.text.replaceAll(' ', '').length - 4);

      await _api.realizarCompra(
        items: [
          {
            'producto_id': widget.producto.id,
            'cantidad': _cantidad,
          }
        ],
        ultimos4Digitos: ultimos4,
      );

      if (!mounted) return;

      // Mostrar diálogo de éxito
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 28),
              SizedBox(width: 10),
              Expanded(                                   // ← esto evita el overflow
                child: Text(
                  '¡Compra exitosa!',
                  style: TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Text(
            'Has comprado $_cantidad unidad(es) de "${widget.producto.nombre}".\n\n'
                'Pago simulado con tarjeta terminada en $ultimos4.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // cierra el diálogo
                Navigator.pop(context); // regresa al catálogo
              },
              child: const Text('Aceptar'),
            ),
          ],
        ),
      );
    } catch (e) {
      _mostrarError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _comprando = false);
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _mostrarFormularioPago() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'Simulación de Pago',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Total: \$${(widget.producto.precio * _cantidad).toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 16,
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Número de tarjeta
                TextField(
                  controller: _numeroTarjetaController,
                  keyboardType: TextInputType.number,
                  maxLength: 19,
                  decoration: const InputDecoration(
                    labelText: 'Número de tarjeta',
                    prefixIcon: Icon(Icons.credit_card),
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),

                // Nombre del titular
                TextField(
                  controller: _nombreTitularController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del titular',
                    prefixIcon: Icon(Icons.person_outline),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),

                // Fecha y CVV
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _fechaController,
                        keyboardType: TextInputType.number,
                        maxLength: 5,
                        decoration: const InputDecoration(
                          labelText: 'MM/AA',
                          prefixIcon: Icon(Icons.calendar_today),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _cvvController,
                        keyboardType: TextInputType.number,
                        maxLength: 4,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'CVV',
                          prefixIcon: Icon(Icons.lock_outline),
                          border: OutlineInputBorder(),
                          counterText: '',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Botón pagar
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _comprando
                        ? null
                        : () {
                      Navigator.pop(context); // cierra el bottom sheet
                      _realizarCompra();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _comprando
                        ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                        : const Text(
                      'Confirmar Pago (Simulado)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Center(
                  child: Text(
                    'Esta es una simulación. No se realiza ningún cargo real.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _numeroTarjetaController.dispose();
    _nombreTitularController.dispose();
    _fechaController.dispose();
    _cvvController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final producto = widget.producto;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle del producto'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen grande
            Container(
              width: double.infinity,
              height: 280,
              color: Colors.grey.shade100,
              child: _urlImagen.isNotEmpty
                  ? Image.network(
                _urlImagen,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.image_not_supported,
                  size: 80,
                  color: Colors.grey,
                ),
              )
                  : const Icon(Icons.image_outlined, size: 80, color: Colors.grey),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Categoría
                  Chip(
                    label: Text(producto.categoria),
                    backgroundColor: colorScheme.primaryContainer,
                    labelStyle: TextStyle(color: colorScheme.primary),
                  ),
                  const SizedBox(height: 8),

                  // Nombre
                  Text(
                    producto.nombre,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Precio
                  Text(
                    '\$${producto.precio.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Stock y vendedor
                  Row(
                    children: [
                      Icon(Icons.inventory_2_outlined, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Stock: ${producto.stock}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.storefront_outlined, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        producto.vendedorNombre,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Descripción
                  const Text(
                    'Descripción',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    producto.descripcion?.isNotEmpty == true
                        ? producto.descripcion!
                        : 'Sin descripción',
                    style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                  ),
                  const SizedBox(height: 28),

                  // Selector de cantidad
                  const Text(
                    'Cantidad',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      IconButton.filled(
                        onPressed: _cantidad > 1
                            ? () => setState(() => _cantidad--)
                            : null,
                        icon: const Icon(Icons.remove),
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.primaryContainer,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Text(
                          '$_cantidad',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton.filled(
                        onPressed: _cantidad < producto.stock
                            ? () => setState(() => _cantidad++)
                            : null,
                        icon: const Icon(Icons.add),
                        style: IconButton.styleFrom(
                          backgroundColor: colorScheme.primaryContainer,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Total: \$${(producto.precio * _cantidad).toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Botón Comprar
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: producto.stock > 0 ? _mostrarFormularioPago : null,
                      icon: const Icon(Icons.shopping_cart_checkout),
                      label: Text(
                        producto.stock > 0 ? 'Comprar ahora' : 'Sin stock',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

