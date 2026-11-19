import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/utils/auth_validator.dart';

void main() {
  // ============================================================
  // 1. CASOS VÁLIDOS
  // ============================================================
  group('Casos válidos', () {
    test('email válido retorna null', () {
      expect(AuthValidator.validateEmail('cliente@test.com'), isNull);
    });

    test('contraseña de 6 o más caracteres retorna null', () {
      expect(AuthValidator.validatePassword('123456'), isNull);
      expect(AuthValidator.validatePassword('secreto123'), isNull);
    });

    test('registro completo válido no tiene errores', () {
      final errores = AuthValidator.validateRegistro(
        nombre: 'Ana',
        email: 'ana@test.com',
        password: '123456',
        confirmPassword: '123456',
        rol: 'cliente',
      );
      expect(errores, isEmpty);
      expect(
        AuthValidator.isRegistroValido(
          nombre: 'Ana',
          email: 'ana@test.com',
          password: '123456',
          confirmPassword: '123456',
          rol: 'cliente',
        ),
        isTrue,
      );
    });
  });

  // ============================================================
  // 2. CASOS LÍMITE (frontera)
  // ============================================================
  group('Casos límite', () {
    test('contraseña con exactamente 6 caracteres es válida', () {
      // Límite inferior aceptado
      expect(AuthValidator.validatePassword('abcdef'), isNull);
    });

    test('contraseña con 5 caracteres es inválida (límite - 1)', () {
      expect(
        AuthValidator.validatePassword('abcde'),
        equals('Mínimo 6 caracteres'),
      );
    });

    test('email con formato mínimo válido (a@b.c)', () {
      expect(AuthValidator.validateEmail('a@b.c'), isNull);
    });
  });

  // ============================================================
  // 3. CASOS INVÁLIDOS / ERROR
  // ============================================================
  group('Casos inválidos', () {
    test('email vacío retorna error', () {
      expect(
        AuthValidator.validateEmail(''),
        equals('Ingresa tu correo'),
      );
      expect(
        AuthValidator.validateEmail(null),
        equals('Ingresa tu correo'),
      );
    });

    test('email sin @ retorna error', () {
      expect(
        AuthValidator.validateEmail('correosincorrecto'),
        equals('Correo no válido'),
      );
    });

    test('contraseña vacía retorna error', () {
      expect(
        AuthValidator.validatePassword(''),
        equals('Ingresa tu contraseña'),
      );
    });

    test('confirmación distinta a la contraseña retorna error', () {
      expect(
        AuthValidator.validateConfirmPassword('123456', '654321'),
        equals('Las contraseñas no coinciden'),
      );
    });

    test('rol inválido retorna error', () {
      expect(
        AuthValidator.validateRol('admin'),
        equals('Rol no válido'),
      );
      expect(
        AuthValidator.validateRol(null),
        equals('Selecciona un tipo de cuenta'),
      );
    });

    test('registro incompleto acumula varios errores', () {
      final errores = AuthValidator.validateRegistro(
        nombre: '',
        email: 'mal',
        password: '123',
        confirmPassword: '456',
        rol: 'superuser',
      );

      expect(errores.containsKey('nombre'), isTrue);
      expect(errores.containsKey('email'), isTrue);
      expect(errores.containsKey('password'), isTrue);
      expect(errores.containsKey('confirmPassword'), isTrue);
      expect(errores.containsKey('rol'), isTrue);
      expect(errores.length, greaterThanOrEqualTo(4));
    });
  });
}