import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/order_calculator.dart';

void main() {
  group('OrderCalculator.calculateItemSubtotal (Statement, Decision & Boundary Tests)', () {
    test('Cálculo estándar válido: precio 100.50 y cantidad 2', () {
      final subtotal = OrderCalculator.calculateItemSubtotal(100.50, 2);
      expect(subtotal, equals(201.00));
    });

    // Valores límite para cantidad
    test('Límite inferior exacto: cantidad = 1 (mínimo permitido)', () {
      final subtotal = OrderCalculator.calculateItemSubtotal(50.0, 1);
      expect(subtotal, equals(50.0));
    });

    test('Límite frontera inválido: cantidad = 0 lanza ArgumentError', () {
      expect(
        () => OrderCalculator.calculateItemSubtotal(50.0, 0),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('Límite negativo inválido: cantidad = -1 lanza ArgumentError', () {
      expect(
        () => OrderCalculator.calculateItemSubtotal(50.0, -1),
        throwsA(isA<ArgumentError>()),
      );
    });

    // Valores límite para precio
    test('Límite inferior exacto: precio = 0.0 (artículo gratuito)', () {
      final subtotal = OrderCalculator.calculateItemSubtotal(0.0, 5);
      expect(subtotal, equals(0.0));
    });

    test('Límite frontera inválido: precio = -0.01 lanza ArgumentError', () {
      expect(
        () => OrderCalculator.calculateItemSubtotal(-0.01, 2),
        throwsA(isA<ArgumentError>()),
      );
    });
  });

  group('OrderCalculator.processOrder (Basis Path & Condition Coverage)', () {
    test('Camino 1: Excepción por lista vacía de items', () {
      expect(
        () => OrderCalculator.processOrder(items: []),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('Camino 2: Excepción por cupón de descuento inválido (< 0.0 o > 1.0)', () {
      final dummyItems = [
        OrderItem(productoId: 1, nombre: 'Funda', precioUnitario: 100, cantidad: 1, stockDisponible: 5),
      ];
      expect(
        () => OrderCalculator.processOrder(items: dummyItems, cuponDescuento: -0.1),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => OrderCalculator.processOrder(items: dummyItems, cuponDescuento: 1.1),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('Camino 3: Excepción por stock insuficiente (StateError)', () {
      final items = [
        OrderItem(productoId: 1, nombre: 'Cargador Rápido', precioUnitario: 250, cantidad: 5, stockDisponible: 2),
      ];
      expect(
        () => OrderCalculator.processOrder(items: items),
        throwsA(isA<StateError>()),
      );
    });

    test('Camino 4: Pedido básico sin descuentos (artículos < 5, no VIP, sin cupón)', () {
      final items = [
        OrderItem(productoId: 1, nombre: 'Mica Vidrio', precioUnitario: 100.0, cantidad: 2, stockDisponible: 10),
      ];
      final res = OrderCalculator.processOrder(items: items);

      expect(res.subtotal, equals(200.00));
      expect(res.montoDescuento, equals(0.00));
      expect(res.baseImponible, equals(200.00));
      expect(res.iva, equals(32.00)); // 16% de 200
      expect(res.totalFinal, equals(232.00));
      expect(res.totalArticulos, equals(2));
    });

    test('Camino 5: Descuento por volumen nivel 1 (artículos >= 5 y < 10 -> 5%)', () {
      final items = [
        OrderItem(productoId: 1, nombre: 'Cable USB-C', precioUnitario: 100.0, cantidad: 5, stockDisponible: 10),
      ];
      final res = OrderCalculator.processOrder(items: items);

      expect(res.subtotal, equals(500.00));
      expect(res.montoDescuento, equals(25.00)); // 5% de 500
      expect(res.baseImponible, equals(475.00));
      expect(res.iva, equals(76.00)); // 16% de 475
      expect(res.totalFinal, equals(551.00));
      expect(res.totalArticulos, equals(5));
    });

    test('Camino 6: Descuento por volumen nivel 2 (artículos >= 10 -> 10%)', () {
      final items = [
        OrderItem(productoId: 1, nombre: 'Adaptador OTG', precioUnitario: 50.0, cantidad: 10, stockDisponible: 20),
      ];
      final res = OrderCalculator.processOrder(items: items);

      expect(res.subtotal, equals(500.00));
      expect(res.montoDescuento, equals(50.00)); // 10% de 500
      expect(res.baseImponible, equals(450.00));
      expect(res.iva, equals(72.00)); // 16% de 450
      expect(res.totalFinal, equals(522.00));
      expect(res.totalArticulos, equals(10));
    });

    test('Camino 7: Cliente VIP (+5% adicional)', () {
      final items = [
        OrderItem(productoId: 1, nombre: 'Funda Silicona', precioUnitario: 100.0, cantidad: 1, stockDisponible: 5),
      ];
      final res = OrderCalculator.processOrder(items: items, isVip: true);

      expect(res.subtotal, equals(100.00));
      expect(res.montoDescuento, equals(5.00)); // 5% VIP
      expect(res.baseImponible, equals(95.00));
      expect(res.iva, equals(15.20));
      expect(res.totalFinal, equals(110.20));
    });

    test('Camino 8: Cupón de descuento acumulado y techo máximo de 30%', () {
      // 10 artículos (10%) + VIP (5%) + cupón (20%) = 35% teórico -> limitado al 30%
      final items = [
        OrderItem(productoId: 1, nombre: 'Audífonos', precioUnitario: 100.0, cantidad: 10, stockDisponible: 15),
      ];
      final res = OrderCalculator.processOrder(
        items: items,
        isVip: true,
        cuponDescuento: 0.20,
      );

      expect(res.subtotal, equals(1000.00));
      expect(res.montoDescuento, equals(300.00)); // 30% tope máximo
      expect(res.baseImponible, equals(700.00));
      expect(res.iva, equals(112.00)); // 16% de 700
      expect(res.totalFinal, equals(812.00));
    });
  });
}
