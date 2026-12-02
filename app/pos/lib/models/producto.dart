class Producto {

  int id;
  String nombre;
  String? codigoBarras;
  String? descripcion;

  double precioCompra;
  double precioVenta;
  double precioMayoreo;

  int stock;
  int activo;

  String? fechaCreacion;
  String? imagen;
  List<String> etiquetas;

  Producto({
    required this.id,
    required this.nombre,
    this.codigoBarras,
    this.descripcion,
    required this.precioCompra,
    required this.precioVenta,
    required this.precioMayoreo,
    required this.stock,
    required this.activo,
    this.fechaCreacion,
    this.imagen,
    this.etiquetas = const [],
  });

  factory Producto.fromJson(Map<String, dynamic> json) {

    return Producto(
      id: json['id'],
      nombre: json['nombre'],
      codigoBarras: json['codigo_barras'],
      descripcion: json['descripcion'],

      precioCompra: (json['precio_compra'] ?? 0).toDouble(),
      precioVenta: (json['precio_venta'] ?? 0).toDouble(),
      precioMayoreo: (json['precio_mayoreo'] ?? 0).toDouble(),

      stock: json['stock'] ?? 0,
      activo: json['activo'] ?? 1,

      fechaCreacion: json['fecha_creacion'],
      imagen: json['imagen'],
      etiquetas: json['etiquetas'] != null
          ? (json['etiquetas'] is String
              ? (json['etiquetas'].toString().isEmpty
                  ? <String>[]
                  : json['etiquetas'].toString().split(','))
              : List<String>.from(json['etiquetas']))
          : [],
    );

  }

}