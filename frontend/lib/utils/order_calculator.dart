/// Utilidad para el procesamiento y cálculo de órdenes de compra.
/// Lógica de negocio pura para cálculo de subtotales, descuentos, impuestos y totales.
class OrderItem {
  final int productoId;
  final String nombre;
  final double precioUnitario;
  final int cantidad;
  final int stockDisponible;

  OrderItem({
    required this.productoId,
    required this.nombre,
    required this.precioUnitario,
    required this.cantidad,
    required this.stockDisponible,
  });
}

class OrderCalculationResult {
  final double subtotal;
  final double montoDescuento;
  final double baseImponible;
  final double iva;
  final double totalFinal;
  final int totalArticulos;

  OrderCalculationResult({
    required this.subtotal,
    required this.montoDescuento,
    required this.baseImponible,
    required this.iva,
    required this.totalFinal,
    required this.totalArticulos,
  });
}

class OrderCalculator {
  static const double tasaIva = 0.16; // 16% IVA

  /// Calcula el subtotal individual para un artículo.
  /// Lanza ArgumentError si el precio es negativo o la cantidad <= 0.
  static double calculateItemSubtotal(double precio, int cantidad) {
    if (precio < 0) {
      throw ArgumentError('El precio no puede ser negativo');
    }
    if (cantidad <= 0) {
      throw ArgumentError('La cantidad debe ser mayor a cero');
    }
    final subtotal = precio * cantidad;
    return double.parse(subtotal.toStringAsFixed(2));
  }

  /// Procesa y calcula los importes totales de un pedido de compra.
  /// Aplica reglas de negocio:
  /// - Descuento por volumen: >= 10 artículos -> 10%, >= 5 artículos -> 5%.
  /// - Cliente VIP: +5% de descuento adicional.
  /// - Descuento máximo acumulable: 30%.
  /// - Verificación de disponibilidad de stock.
  static OrderCalculationResult processOrder({
    required List<OrderItem> items,
    bool isVip = false,
    double cuponDescuento = 0.0,
  }) {
    if (items.isEmpty) {
      throw ArgumentError('La lista de productos no puede estar vacía');
    }
    if (cuponDescuento < 0.0 || cuponDescuento > 1.0) {
      throw ArgumentError('El porcentaje de cupón debe estar entre 0.0 y 1.0');
    }

    double subtotalAcumulado = 0.0;
    int cantidadTotal = 0;

    for (final item in items) {
      if (item.cantidad > item.stockDisponible) {
        throw StateError(
          'Stock insuficiente para ${item.nombre}. Solicitado: ${item.cantidad}, Disponible: ${item.stockDisponible}',
        );
      }
      final itemSubtotal = calculateItemSubtotal(item.precioUnitario, item.cantidad);
      subtotalAcumulado += itemSubtotal;
      cantidadTotal += item.cantidad;
    }

    // Regla de descuento por volumen
    double porcentajeDescuento = 0.0;
    if (cantidadTotal >= 10) {
      porcentajeDescuento += 0.10;
    } else if (cantidadTotal >= 5) {
      porcentajeDescuento += 0.05;
    }

    // Descuento VIP
    if (isVip) {
      porcentajeDescuento += 0.05;
    }

    // Descuento por cupón
    if (cuponDescuento > 0.0) {
      porcentajeDescuento += cuponDescuento;
    }

    // Límite máximo de descuento permitido: 30%
    if (porcentajeDescuento > 0.30) {
      porcentajeDescuento = 0.30;
    }

    final double montoDescuento = double.parse(
      (subtotalAcumulado * porcentajeDescuento).toStringAsFixed(2),
    );
    final double baseImponible = double.parse(
      (subtotalAcumulado - montoDescuento).toStringAsFixed(2),
    );
    final double iva = double.parse(
      (baseImponible * tasaIva).toStringAsFixed(2),
    );
    final double totalFinal = double.parse(
      (baseImponible + iva).toStringAsFixed(2),
    );

    return OrderCalculationResult(
      subtotal: double.parse(subtotalAcumulado.toStringAsFixed(2)),
      montoDescuento: montoDescuento,
      baseImponible: baseImponible,
      iva: iva,
      totalFinal: totalFinal,
      totalArticulos: cantidadTotal,
    );
  }
}
