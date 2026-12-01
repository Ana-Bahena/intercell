import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/order_calculator.dart';

void main() {
  group('PRÁCTICA 13 y 14 - Fase 2: Automatización de Pruebas Unitarias (Lógica de Negocio)', () {
    // -------------------------------------------------------------
    // PRUEBA UNITARIA 1: Entrada válida y resultado esperado
    // -------------------------------------------------------------
    test('AUT-01: Entrada válida procesa pedido estándar con IVA y totales correctos', () {
      final items = [
        OrderItem(
          productoId: 101,
          nombre: 'Funda Silicona Pro',
          precioUnitario: 150.00,
          cantidad: 2,
          stockDisponible: 10,
        ),
        OrderItem(
          productoId: 102,
          nombre: 'Mica Cerámica 9D',
          precioUnitario: 100.00,
          cantidad: 1,
          stockDisponible: 20,
        ),
      ];

      final resultado = OrderCalculator.processOrder(items: items);

      // Subtotal esperado: (150 * 2) + (100 * 1) = 400.00
      expect(resultado.subtotal, equals(400.00));
      // Descuento 0% (artículos < 5, no VIP, sin cupón)
      expect(resultado.montoDescuento, equals(0.00));
      expect(resultado.baseImponible, equals(400.00));
      // IVA 16% de 400.00 = 64.00
      expect(resultado.iva, equals(64.00));
      // Total final = 464.00
      expect(resultado.totalFinal, equals(464.00));
      expect(resultado.totalArticulos, equals(3));
    });

    // -------------------------------------------------------------
    // PRUEBA UNITARIA 2: Entrada vacía o nula
    // -------------------------------------------------------------
    test('AUT-02: Entrada vacía lanza ArgumentError con mensaje explicativo', () {
      expect(
        () => OrderCalculator.processOrder(items: []),
        throwsA(
          predicate(
            (e) =>
                e is ArgumentError &&
                e.message.toString().contains('La lista de productos no puede estar vacía'),
          ),
        ),
      );
    });

    // -------------------------------------------------------------
    // PRUEBA UNITARIA 3: Valores fuera de rango (límite frontera cupón y cantidad)
    // -------------------------------------------------------------
    test('AUT-03: Valores fuera de rango (cupón > 1.0 o < 0.0, cantidad <= 0) lanzan ArgumentError', () {
      final dummyItems = [
        OrderItem(
          productoId: 201,
          nombre: 'Cargador Rápido 35W',
          precioUnitario: 250.00,
          cantidad: 1,
          stockDisponible: 5,
        ),
      ];

      // Cupón fuera de rango superior (120% = 1.20)
      expect(
        () => OrderCalculator.processOrder(items: dummyItems, cuponDescuento: 1.20),
        throwsA(isA<ArgumentError>()),
      );

      // Cupón fuera de rango inferior (-15% = -0.15)
      expect(
        () => OrderCalculator.processOrder(items: dummyItems, cuponDescuento: -0.15),
        throwsA(isA<ArgumentError>()),
      );

      // Cantidad fuera de rango en cálculo unitario (0 o negativa)
      expect(
        () => OrderCalculator.calculateItemSubtotal(250.00, 0),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => OrderCalculator.calculateItemSubtotal(250.00, -3),
        throwsA(isA<ArgumentError>()),
      );

      // Precio negativo
      expect(
        () => OrderCalculator.calculateItemSubtotal(-10.00, 2),
        throwsA(isA<ArgumentError>()),
      );
    });

    // -------------------------------------------------------------
    // PRUEBA UNITARIA 4: Resultado esperado con descuentos acumulativos y techo máximo
    // -------------------------------------------------------------
    test('AUT-04: Cálculo acumulativo de descuentos por volumen, VIP y tope máximo del 30%', () {
      // Pedido con 12 artículos (aplica 10% por volumen), cliente VIP (+5%) y cupón de 25%
      // Suma teórica = 10% + 5% + 25% = 40%, pero debe toparse al 30% máximo
      final items = [
        OrderItem(
          productoId: 301,
          nombre: 'Cable USB-C Reforzado',
          precioUnitario: 100.00,
          cantidad: 12,
          stockDisponible: 50,
        ),
      ];

      final resultado = OrderCalculator.processOrder(
        items: items,
        isVip: true,
        cuponDescuento: 0.25,
      );

      // Subtotal = 12 * 100 = 1200.00
      expect(resultado.subtotal, equals(1200.00));
      // Descuento máximo 30% de 1200.00 = 360.00
      expect(resultado.montoDescuento, equals(360.00));
      // Base imponible = 1200 - 360 = 840.00
      expect(resultado.baseImponible, equals(840.00));
      // IVA 16% de 840 = 134.40
      expect(resultado.iva, equals(134.40));
      // Total final = 840 + 134.40 = 974.40
      expect(resultado.totalFinal, equals(974.40));
      expect(resultado.totalArticulos, equals(12));
    });

    // -------------------------------------------------------------
    // PRUEBA UNITARIA 5: Manejo de excepciones por stock insuficiente
    // -------------------------------------------------------------
    test('AUT-05: Manejo de excepción StateError cuando la cantidad supera el stock disponible', () {
      final itemsConSobrepedido = [
        OrderItem(
          productoId: 401,
          nombre: 'PowerBank 20000mAh',
          precioUnitario: 500.00,
          cantidad: 8,
          stockDisponible: 3, // Solo 3 disponibles, solicita 8
        ),
      ];

      expect(
        () => OrderCalculator.processOrder(items: itemsConSobrepedido),
        throwsA(
          predicate(
            (e) =>
                e is StateError &&
                e.message.contains('Stock insuficiente para PowerBank 20000mAh') &&
                e.message.contains('Solicitado: 8') &&
                e.message.contains('Disponible: 3'),
          ),
        ),
      );
    });
  });
}

