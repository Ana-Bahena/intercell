class Producto {
  final int id;
  final String nombre;
  final String? descripcion;
  final double precio;
  final int stock;
  final String estado;
  final int categoriaId;
  final String categoria;
  final int vendedorId;
  final String vendedorNombre;
  final String? imagenPrincipal;
  final DateTime? createdAt;

  Producto({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.precio,
    required this.stock,
    required this.estado,
    required this.categoriaId,
    required this.categoria,
    required this.vendedorId,
    required this.vendedorNombre,
    this.imagenPrincipal,
    this.createdAt,
  });

/*YO
  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      //id: json['id'],
      id: int.parse(json['id'].toString()),
      nombre: json['nombre'] ?? '',
      descripcion: json['descripcion'],
      precio: double.tryParse(json['precio'].toString()) ?? 0.0,
      stock: json['stock'] ?? 0,
      estado: json['estado'] ?? 'activo',
      categoriaId: json['categoria_id'] ?? 0,
      categoria: json['categoria'] ?? '',
      vendedorId: json['vendedor_id'] ?? 0,
      vendedorNombre: json['vendedor_nombre'] ?? '',
      imagenPrincipal: json['imagen_principal'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : null,
    );
  }
  */

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: int.parse(json['id'].toString()),
      nombre: json['nombre'] ?? '',
      descripcion: json['descripcion'],
      precio: double.tryParse(json['precio'].toString()) ?? 0.0,
      stock: int.tryParse(json['stock'].toString()) ?? 0,
      estado: json['estado'] ?? 'activo',
      categoriaId: int.tryParse(json['categoria_id'].toString()) ?? 0,
      categoria: json['categoria'] ?? '',
      vendedorId: int.tryParse(json['vendedor_id'].toString()) ?? 0,
      vendedorNombre: json['vendedor_nombre'] ?? '',
      imagenPrincipal: json['imagen_principal'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

}

