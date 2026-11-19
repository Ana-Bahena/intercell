/// Lógica de validación de autenticación.
/// Clase pura: no depende de Flutter UI, HTTP ni base de datos.
/// Ideal para pruebas unitarias.
class AuthValidator {
  /// Valida el formato básico de un correo electrónico.
  /// Retorna null si es válido, o un mensaje de error si no lo es.
  static String? validateEmail(String? email) {
    if (email == null || email.trim().isEmpty) {
      return 'Ingresa tu correo';
    }
    final value = email.trim();
    if (!value.contains('@')) {
      return 'Correo no válido';
    }
    // Debe tener algo antes y después del @
    final parts = value.split('@');
    if (parts.length != 2 || parts[0].isEmpty || parts[1].isEmpty) {
      return 'Correo no válido';
    }
    if (!parts[1].contains('.')) {
      return 'Correo no válido';
    }
    return null; // válido
  }

  /// Valida la contraseña.
  /// Mínimo 6 caracteres.
  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Ingresa tu contraseña';
    }
    if (password.length < 6) {
      return 'Mínimo 6 caracteres';
    }
    return null; // válido
  }

  /// Valida que la confirmación coincida con la contraseña.
  static String? validateConfirmPassword(
      String? password,
      String? confirm,
      ) {
    if (confirm == null || confirm.isEmpty) {
      return 'Confirma tu contraseña';
    }
    if (confirm != password) {
      return 'Las contraseñas no coinciden';
    }
    return null; // válido
  }

  /// Valida el rol permitido en el registro.
  /// Solo 'cliente' o 'vendedor'.
  static String? validateRol(String? rol) {
    if (rol == null || rol.isEmpty) {
      return 'Selecciona un tipo de cuenta';
    }
    if (rol != 'cliente' && rol != 'vendedor') {
      return 'Rol no válido';
    }
    return null; // válido
  }

  /// Valida el conjunto de datos de registro.
  /// Retorna un mapa campo → error. Vacío = todo OK.
  static Map<String, String> validateRegistro({
    required String? nombre,
    required String? email,
    required String? password,
    required String? confirmPassword,
    required String? rol,
  }) {
    final errors = <String, String>{};

    if (nombre == null || nombre.trim().isEmpty) {
      errors['nombre'] = 'Ingresa tu nombre';
    }

    final emailError = validateEmail(email);
    if (emailError != null) errors['email'] = emailError;

    final passwordError = validatePassword(password);
    if (passwordError != null) errors['password'] = passwordError;

    final confirmError = validateConfirmPassword(password, confirmPassword);
    if (confirmError != null) errors['confirmPassword'] = confirmError;

    final rolError = validateRol(rol);
    if (rolError != null) errors['rol'] = rolError;

    return errors;
  }

  /// Indica si el registro es válido (sin errores).
  static bool isRegistroValido({
    required String? nombre,
    required String? email,
    required String? password,
    required String? confirmPassword,
    required String? rol,
  }) {
    return validateRegistro(
      nombre: nombre,
      email: email,
      password: password,
      confirmPassword: confirmPassword,
      rol: rol,
    ).isEmpty;
  }
}