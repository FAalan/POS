import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_usb_printer/flutter_usb_printer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image/image.dart' as img;
import 'api_service.dart';

class PrinterService {
  static BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  static FlutterUsbPrinter usbPrinter = FlutterUsbPrinter(); // Instancia USB

  // ===============================
  // 🔵 BLUETOOTH CONTROL
  // ===============================

  static Future<List<BluetoothDevice>> obtenerDispositivos() async {
    return await bluetooth.getBondedDevices();
  }

  static Future<void> conectar(BluetoothDevice device) async {
    await bluetooth.connect(device);
  }

  static Future<void> reconectar(String address) async {
    final devices = await bluetooth.getBondedDevices();
    final device = devices.firstWhere(
      (d) => d.address == address,
      orElse: () => throw Exception("No encontrado"),
    );
    await bluetooth.connect(device);
  }

  static Future<void> desconectar() async {
    await bluetooth.disconnect();
  }

  // ===============================
  // 🧾 LÓGICA DE IMPRESIÓN GENERAL
  // ===============================

  static Future<void> imprimirTicket({
    required List items,
    required double total,
    required int ventaId,
    String? fecha,
    required String metodoPago,
    required double pagoCon,
    required double cambio,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final tipo = prefs.getString("printer_type") ?? "bluetooth";

    // Obtener configuración de tienda
    final nombreTienda = await ApiService.obtenerConfiguracion("nombre_tienda") ?? "MI NEGOCIO";
    final domicilioTienda = await ApiService.obtenerConfiguracion("domicilio_tienda");
    final logoBase64 = await ApiService.obtenerConfiguracion("logo_base64");

    if (tipo == "bluetooth") {
      await _imprimirBluetooth(items, total, ventaId, fecha, nombreTienda, domicilioTienda, logoBase64, metodoPago, pagoCon, cambio);
    } else if (tipo == "usb") {
      await _imprimirUSB(items, total, ventaId, fecha, nombreTienda, domicilioTienda, logoBase64, metodoPago, pagoCon, cambio);
    } else {
      await _imprimirLAN(items, total, ventaId, fecha, nombreTienda, domicilioTienda, logoBase64, metodoPago, pagoCon, cambio);
    }
  }

  // ===============================
  // 🔌 IMPRESIÓN USB
  // ===============================

  static Future<void> _imprimirUSB(
    List items,
    double total,
    int ventaId,
    String? fecha,
    String nombreTienda,
    String? domicilioTienda,
    String? logoBase64,
    String metodoPago,
    double pagoCon,
    double cambio,
  ) async {
    try {
      List<Map<String, dynamic>> devices = await FlutterUsbPrinter.getUSBDeviceList();
      if (devices.isEmpty) throw Exception("El teléfono no detecta ningún cable/dispositivo USB.");

      // ESTO ES CLAVE: Te mostrará en consola qué encontró conectado
      print("Dispositivos USB detectados: $devices");

      final printer = devices.first; // Toma el primer dispositivo
      
      // Parseo seguro: Si viene nulo o con letras, pondrá 0 en lugar de crashear la app
      int vendorId = int.tryParse(printer['vendorId'].toString()) ?? 0;
      int productId = int.tryParse(printer['productId'].toString()) ?? 0;

      if (vendorId == 0 || productId == 0) {
        throw Exception("El dispositivo USB detectado no tiene un vendorId o productId válido. (Detectado: $printer)");
      }

      bool? conectado = await usbPrinter.connect(vendorId, productId);

      if (conectado != true) throw Exception("La impresora rechazó la conexión. ¿Aceptaste el permiso en pantalla?");

      final profile = await CapabilityProfile.load();
      final generator = Generator(PaperSize.mm58, profile);
      List<int> bytes = _generarBytesComun(generator, items, total, ventaId, fecha, nombreTienda, domicilioTienda, logoBase64, metodoPago, pagoCon, cambio);

      await usbPrinter.write(Uint8List.fromList(bytes));
    } catch (e) {
      throw Exception("Error USB: $e");
    }
  }

  // ===============================
  // 🔵 IMPRESIÓN BLUETOOTH
  // ===============================

  static Future<void> _imprimirBluetooth(
    List items,
    double total,
    int ventaId,
    String? fecha,
    String nombreTienda,
    String? domicilioTienda,
    String? logoBase64,
    String metodoPago,
    double pagoCon,
    double cambio,
  ) async {
    bool conectado = await bluetooth.isConnected ?? false;
    if (!conectado) throw Exception("Bluetooth no conectado");

    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        final Uint8List logoBytes = base64Decode(logoBase64);
        bluetooth.printImageBytes(logoBytes);
      } catch (e) {
        print("Error logo BT: $e");
      }
    }

    bluetooth.printCustom(nombreTienda, 3, 1);
    if (domicilioTienda != null && domicilioTienda.isNotEmpty) {
      bluetooth.printCustom(domicilioTienda, 1, 1);
    }
    bluetooth.printCustom("Ticket #$ventaId", 1, 1);
    if (fecha != null) bluetooth.printCustom(fecha, 1, 1);

    bluetooth.printNewLine();

    for (var item in items) {
      String nombre = item['nombre'];
      if (item['variante_nombre'] != null) {
        nombre += " (${item['variante_nombre']}: ${item['variante_valor']})";
      }
      final precio = (item['precio'] as num).toDouble();
      final cantidad = (item['cantidad'] as num).toDouble();
      final descuento = (item['descuento'] as num?)?.toDouble() ?? 0.0;
      final nombreDescuento = item['nombre_descuento']?.toString() ?? 'Dto';
      final subtotal = cantidad * (precio * (1 - descuento / 100));

      bluetooth.printCustom(nombre, 1, 0);
      bluetooth.printLeftRight(
        "x${item['cantidad']}" + (descuento > 0 ? " ($nombreDescuento: ${descuento.toStringAsFixed(0)}%)" : ""),
        "\$${subtotal.toStringAsFixed(2)}",
        1,
      );
    }

    bluetooth.printNewLine();
    bluetooth.printCustom("TOTAL: \$${total.toStringAsFixed(2)}", 2, 1);
    bluetooth.printLeftRight("Metodo de Pago:", metodoPago.toUpperCase(), 1);
    if (metodoPago == 'efectivo') {
      bluetooth.printLeftRight("Pago Con:", "\$${pagoCon.toStringAsFixed(2)}", 1);
      bluetooth.printLeftRight("Cambio:", "\$${cambio.toStringAsFixed(2)}", 1);
    }
    bluetooth.printNewLine();
    bluetooth.printCustom("Gracias por su compra", 1, 1);
    bluetooth.printNewLine();
    bluetooth.paperCut();
  }

  // ===============================
  // 🌐 IMPRESIÓN LAN
  // ===============================

  static Future<void> _imprimirLAN(
    List items,
    double total,
    int ventaId,
    String? fecha,
    String nombreTienda,
    String? domicilioTienda,
    String? logoBase64,
    String metodoPago,
    double pagoCon,
    double cambio,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final ip = prefs.getString("printer_ip") ?? "192.168.1.100";
    const port = 9100;

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = _generarBytesComun(generator, items, total, ventaId, fecha, nombreTienda, domicilioTienda, logoBase64, metodoPago, pagoCon, cambio);

    try {
      final socket = await Socket.connect(ip, port, timeout: const Duration(seconds: 5));
      socket.add(bytes);
      await socket.flush();
      await socket.close();
    } catch (e) {
      throw Exception("Error de red en $ip: $e");
    }
  }

  // ===========================================
  // 🛠️ GENERADOR DE BYTES COMÚN (USB Y LAN)
  // ===========================================

  static List<int> _generarBytesComun(
    Generator generator,
    List items,
    double total,
    int ventaId,
    String? fecha,
    String nombreTienda,
    String? domicilioTienda,
    String? logoBase64,
    String metodoPago,
    double pagoCon,
    double cambio,
  ) {
    List<int> bytes = [];

    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        final Uint8List logoBytes = base64Decode(logoBase64);
        final img.Image? decodedImage = img.decodeImage(logoBytes);
        if (decodedImage != null) {
          bytes += generator.imageRaster(decodedImage, align: PosAlign.center);
        }
      } catch (e) {
        print("Error decodificando logo LAN/USB: $e");
      }
    }

    bytes += generator.text(
      nombreTienda,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    if (domicilioTienda != null && domicilioTienda.isNotEmpty) {
      bytes += generator.text(
        domicilioTienda,
        styles: const PosStyles(align: PosAlign.center),
      );
    }

    bytes += generator.text("Ticket #$ventaId", styles: const PosStyles(align: PosAlign.center));
    if (fecha != null) bytes += generator.text(fecha, styles: const PosStyles(align: PosAlign.center));

    bytes += generator.hr();

    for (var item in items) {
      String nombre = item['nombre'];
      if (item['variante_nombre'] != null) {
        nombre += " (${item['variante_nombre']}: ${item['variante_valor']})";
      }
      final precio = (item['precio'] as num).toDouble();
      final cantidad = (item['cantidad'] as num).toDouble();
      final descuento = (item['descuento'] as num?)?.toDouble() ?? 0.0;
      final nombreDescuento = item['nombre_descuento']?.toString() ?? 'Dto';
      final subtotal = cantidad * (precio * (1 - descuento / 100));

      bytes += generator.text(nombre);
      bytes += generator.row([
        PosColumn(text: "x${item['cantidad']}" + (descuento > 0 ? " ($nombreDescuento: ${descuento.toStringAsFixed(0)}%)" : ""), width: 7),
        PosColumn(
          text: "\$${subtotal.toStringAsFixed(2)}",
          width: 5,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();
    bytes += generator.row([
      PosColumn(text: "TOTAL", width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: "\$${total.toStringAsFixed(2)}",
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size2),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: "Metodo de Pago", width: 6),
      PosColumn(
        text: metodoPago.toUpperCase(),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    if (metodoPago == 'efectivo') {
      bytes += generator.row([
        PosColumn(text: "Pago Con", width: 6),
        PosColumn(
          text: "\$${pagoCon.toStringAsFixed(2)}",
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(text: "Cambio", width: 6),
        PosColumn(
          text: "\$${cambio.toStringAsFixed(2)}",
          width: 6,
          styles: const PosStyles(align: PosAlign.right, bold: true),
        ),
      ]);
    }

    bytes += generator.feed(2);
    bytes += generator.text("Gracias por su compra", styles: const PosStyles(align: PosAlign.center));
    bytes += generator.cut();

    return bytes;
  }
}