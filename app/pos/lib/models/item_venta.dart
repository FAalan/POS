import 'producto.dart';

class ItemVenta {
  final dynamic producto;
  final Map<String, dynamic>? variante;

  int cantidad;
  double descuento;
  bool esDescuentoMonto;
  bool tieneDescuentoManual;
  String? nombreDescuento;

  ItemVenta({
    required this.producto,
    this.variante,
    this.cantidad = 1,
    this.descuento = 0,
    this.esDescuentoMonto = false,
    this.tieneDescuentoManual = false,
    this.nombreDescuento,
  });

  double get precio_base {
    if (variante != null && variante!['precio'] != null) {
      return (variante!['precio'] as num).toDouble();
    }
    return producto.precioVenta;
  }
  
  double get precio {
    if (esDescuentoMonto) {
      return (precio_base - descuento) > 0 ? (precio_base - descuento) : 0.0;
    } else {
      return precio_base * (1 - (descuento / 100));
    }
  }

  double get subtotal => precio * cantidad;
}