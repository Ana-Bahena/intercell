class Usuario {
  final int id;
  final String nombre;
  final String? apellido;
  final String email;
  final String? telefono;
  final String rol;
  final String estado;
  final String? fotoPerfilUrl;

  Usuario({
    required this.id,
    required this.nombre,
    this.apellido,
    required this.email,
    this.telefono,
    required this.rol,
    required this.estado,
    this.fotoPerfilUrl,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      //id: json['id'],
      id: int.parse(json['id'].toString()),
      nombre: json['nombre'],
      apellido: json['apellido'],
      email: json['email'],
      telefono: json['telefono'],
      rol: json['rol'],
      estado: json['estado'],
      fotoPerfilUrl: json['foto_perfil_url'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'apellido': apellido,
      'email': email,
      'telefono': telefono,
      'rol': rol,
      'estado': estado,
      'foto_perfil_url': fotoPerfilUrl,
    };
  }

  String get nombreCompleto => apellido != null ? '$nombre $apellido' : nombre;
}

