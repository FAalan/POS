import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/producto.dart'; 
import '../models/item_venta.dart';
import '../models/usuario_actual.dart';
import '../main.dart';

class ApiService {

  static const String _servidorPorDefecto = "http://192.168.1.14:3000";
  static String _servidor = _servidorPorDefecto;

  static String get baseUrl => kIsWeb ? "http://localhost:3000" : _servidor;

  /// Carga la dirección del servidor (PC) guardada en el dispositivo.
  static Future<void> cargarServidor() async {
    final prefs = await SharedPreferences.getInstance();
    _servidor = prefs.getString('servidor_url') ?? _servidorPorDefecto;
  }

  static String normalizarServidor(String entrada) {
    var url = entrada.trim();
    if (url.isEmpty) return _servidorPorDefecto;
    if (!url.startsWith('http://') && !url.startsWith('https://')) url = 'http://$url';
    final uri = Uri.parse(url);
    if (!uri.hasPort) url = '${uri.scheme}://${uri.host}:3000';
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  static Future<void> guardarServidor(String entrada) async {
    _servidor = normalizarServidor(entrada);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('servidor_url', _servidor);
  }

  /// Prueba si la API responde en la dirección indicada (sin guardarla).
  static Future<bool> probarServidor(String entrada) async {
    try {
      final r = await http.get(Uri.parse(normalizarServidor(entrada))).timeout(const Duration(seconds: 4));
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // Control de tiempo para evitar mostrar múltiples SnackBar simultáneos si fallan varias peticiones
  static DateTime? _ultimoAvisoError;

  static void _mostrarErrorConexion(Object e) {
    debugPrint("Error de conexión API: $e");
    
    final ahora = DateTime.now();
    if (_ultimoAvisoError != null && ahora.difference(_ultimoAvisoError!).inSeconds < 4) {
      // Evitar spam de alertas en pantalla si se disparan muchas peticiones juntas
      return;
    }
    _ultimoAvisoError = ahora;

    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error de conexión: No se pudo establecer comunicación con el servidor. Verifica tu red o el estado de la API."),
          backgroundColor: Colors.orangeAccent,
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  // Helper genérico para capturar excepciones de red y timeout de forma unificada
  static Future<T> _safeCall<T>(Future<T> Function() action, T fallback) async {
    try {
      return await action().timeout(const Duration(seconds: 8));
    } catch (e) {
      _mostrarErrorConexion(e);
      return fallback;
    }
  }

  static Future<bool> eliminarProducto(int id) async {
    try {
      final response = await http.delete(Uri.parse("$baseUrl/productos/$id"));
      return response.statusCode == 200;
    } catch (e) {
      print("Error al eliminar producto: $e");
      return false;
    }
  }

  static Future<List<Producto>> obtenerProductos() async {
    return _safeCall(() async {
      final response = await http.get(Uri.parse("$baseUrl/productos"));
      if(response.statusCode == 200){
        List data = json.decode(response.body);
        return data.map((e)=>Producto.fromJson(e)).toList();
      }else{
        throw Exception("Error cargando productos");
      }
    }, <Producto>[]);
  }

  static Future<Map<String,dynamic>> obtenerProductoCompleto(int id) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/productos/$id/completo');
      final res = await http.get(url);
      return jsonDecode(res.body) as Map<String, dynamic>;
    }, <String, dynamic>{});
  }

  static Future<List<dynamic>> obtenerVariantes(int productoId) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/api/variantes/producto/$productoId');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<Producto>> buscarProductos(String texto) async {
    return _safeCall(() async {
      final response = await http.get(Uri.parse("$baseUrl/productos/buscar?q=$texto"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        return data.map((e) => Producto.fromJson(e)).toList();
      }
      return [];
    }, <Producto>[]);
  }

  static Future<bool> guardarVenta({
    required List<ItemVenta> carrito,
    required double total,
    required String metodoPago,
    required double pagoCon,
    required double cambio,
  }) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/ventas');
      final items = carrito.map((item){
        return {
          "producto_id": item.producto.id,
          "variante_id": item.variante?['id'],
          "cantidad": item.cantidad,
          "precio": item.precio_base,
          "descuento": item.esDescuentoMonto ? ((item.descuento / item.precio_base) * 100) : item.descuento,
          "nombre_descuento": item.nombreDescuento
        };
      }).toList();
      final res = await http.post(
        url,
        headers: {"Content-Type":"application/json"},
        body: jsonEncode({
          "items": items,
          "total": total,
          "usuario_id": UsuarioActual.usuario?['id'],
          "metodo_pago": metodoPago,
          "pago_con": pagoCon,
          "cambio": cambio,
        }),
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<List<dynamic>> obtenerVentas() async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/ventas');
      final res = await http.get(url);
      if(res.statusCode == 200){
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerDetalleVenta(int ventaId) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/ventas/$ventaId');
      final res = await http.get(url);
      if(res.statusCode == 200){
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<Producto?> buscarPorCodigo(String codigo) async {
    return _safeCall<Producto?>(() async {
      final response = await http.get(Uri.parse("$baseUrl/productos/barcode/$codigo"));
      if(response.statusCode == 200){
        final data = json.decode(response.body);
        return Producto.fromJson(data);
      }
      return null;
    }, null);
  }

  static Future<bool> crearProducto(String nombre, String codigo, double precio, int stock) async {
    return _safeCall(() async {
      final response = await http.post(
        Uri.parse("$baseUrl/productos"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nombre": nombre,
          "codigo_barras": codigo,
          "precio": precio,
          "stock": stock
        })
      );
      return response.statusCode == 200;
    }, false);
  }

  static Future<bool> actualizarProducto(
    int id,
    String nombre,
    String descripcion,
    double precioCompra,
    double precioVenta,
    double precioMayoreo,
    int stock,
    List<String> etiquetas,
    List<Map<String,dynamic>> variantes,
    String? imagen
  ) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/productos/$id');
      final res = await http.put(
        url,
        headers: {"Content-Type":"application/json"},
        body: jsonEncode({
          "nombre": nombre,
          "descripcion": descripcion,
          "precio_compra": precioCompra,
          "precio_venta": precioVenta,
          "precio_mayoreo": precioMayoreo,
          "stock": stock,
          "etiquetas": etiquetas,
          "variantes": variantes,
          "imagen": imagen
        }),
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<bool> crearProductoCompleto(
    String nombre,
    String codigo,
    String descripcion,
    double precioCompra,
    double precioVenta,
    double precioMayoreo,
    int stock,
    List<String> etiquetas,
    List<Map<String, dynamic>> variantes,
    String? imagen
  ) async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/productos/completo');
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nombre": nombre,
          "codigo_barras": codigo,
          "descripcion": descripcion,
          "precio_compra": precioCompra,
          "precio_venta": precioVenta,
          "precio_mayoreo": precioMayoreo,
          "stock": stock,
          "activo": 1,
          "etiquetas": etiquetas,
          "variantes": variantes,
          "imagen": imagen
        }),
      );
      return response.statusCode == 200;
    }, false);
  }
  
  static Future<List<String>> obtenerEtiquetas() async {
    return _safeCall(() async {
      final url = Uri.parse('$baseUrl/etiquetas');
      final res = await http.get(url);
      if (res.statusCode == 200) {
        List data = jsonDecode(res.body);
        return data.map((e) => e.toString()).toList();
      }
      return [];
    }, <String>[]);
  }

  static Future<Map<String, dynamic>?> login(String usuario, String password) async {
    return _safeCall<Map<String, dynamic>?>(() async {
      final response = await http.post(
        Uri.parse("$baseUrl/usuarios/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "usuario": usuario,
          "password": password
        })
      );
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        return null;
      }
    }, null);
  }

  static Future<List<dynamic>> obtenerUsuarios() async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/usuarios'));
      if(res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<bool> crearUsuario(String usuario, String password, String rol) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/usuarios/crear'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "usuario": usuario,
          "password": password,
          "rol": rol
        })
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<List<dynamic>> obtenerDescuentos() async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/descuentos'));
      if(res.statusCode == 200) return jsonDecode(res.body) as List<dynamic>;
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerDescuentosActivosHoy() async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/descuentos/activos'));
      if(res.statusCode == 200) return jsonDecode(res.body) as List<dynamic>;
      return [];
    }, <dynamic>[]);
  }

  static Future<bool> crearDescuento({
    required String nombre,
    required double porcentaje,
    required String aplicaA,
    required String dias,
    required bool activo,
    required String tipo,
    required int compraX,
    required double pagaY,
    required String aplicaATipo,
  }) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/descuentos'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "nombre": nombre,
          "porcentaje": porcentaje,
          "aplica_a": aplicaA,
          "dias": dias,
          "activo": activo,
          "tipo": tipo,
          "compra_x": compraX,
          "paga_y": pagaY,
          "aplica_a_tipo": aplicaATipo,
        })
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<bool> eliminarDescuento(int id) async {
    return _safeCall(() async {
      final res = await http.delete(Uri.parse('$baseUrl/descuentos/$id'));
      return res.statusCode == 200;
    }, false);
  }

  static Future<bool> toggleDescuento(int id, bool activo) async {
    return _safeCall(() async {
      final res = await http.put(
        Uri.parse('$baseUrl/descuentos/$id/toggle'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"activo": activo})
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<bool> cancelarVenta(int id) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/ventas/$id/cancelar'),
        headers: {"Content-Type":"application/json"},
        body: jsonEncode({"usuario_cancelo_id": UsuarioActual.usuario?['id']})
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<String?> obtenerConfiguracion(String clave) async {
    return _safeCall<String?>(() async {
      final res = await http.get(Uri.parse('$baseUrl/configuracion/$clave'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['valor']?.toString();
      }
      return null;
    }, null);
  }

  static Future<bool> guardarConfiguracion(String clave, String valor) async {
    return _safeCall(() async {
      final res = await http.post(
        Uri.parse('$baseUrl/configuracion'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "clave": clave,
          "valor": valor
        })
      );
      return res.statusCode == 200;
    }, false);
  }

  static Future<Map<String, dynamic>> obtenerResumen({String fecha = 'now'}) async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/resumen?fecha=$fecha'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return {"total_ventas": 0, "total_dinero": 0, "total_ganancia": 0};
    }, {"total_ventas": 0, "total_dinero": 0, "total_ganancia": 0});
  }

  static Future<List<dynamic>> obtenerVentasYGanancias({int dias = 7}) async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/ventas-ganancias?dias=$dias'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerVentasYGananciasMensuales({int meses = 6}) async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/ventas-ganancias-mensuales?meses=$meses'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerProductosMasVendidos() async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/mas-vendidos'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerInventarioBajo() async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/inventario-bajo'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

  static Future<List<dynamic>> obtenerReporteDetallado({required String fecha}) async {
    return _safeCall(() async {
      final res = await http.get(Uri.parse('$baseUrl/estadisticas/reporte-detallado?fecha=$fecha'));
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as List<dynamic>;
      }
      return [];
    }, <dynamic>[]);
  }

}
