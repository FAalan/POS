import 'dart:convert';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'api_service.dart';

class PdfService {

  static Future<void> generarTicket({
    required int ventaId,
    required String fecha,
    required List items,
    required String metodoPago,
    required double pagoCon,
    required double cambio,
  }) async {

    // Obtener configuración de tienda
    final nombreTienda = await ApiService.obtenerConfiguracion("nombre_tienda") ?? "MI NEGOCIO";
    final domicilioTienda = await ApiService.obtenerConfiguracion("domicilio_tienda");
    final logoBase64 = await ApiService.obtenerConfiguracion("logo_base64");

    pw.MemoryImage? logoImage;
    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        logoImage = pw.MemoryImage(base64Decode(logoBase64));
      } catch (e) {
        print("Error logo PDF: $e");
      }
    }

    final pdf = pw.Document();

    double total = 0;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80, // tipo ticket térmico
        build: (pw.Context context) {

          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [

              // HEADER
              pw.Center(
                child: pw.Column(
                  children: [

                    if (logoImage != null)
                      pw.Container(
                        height: 60,
                        margin: const pw.EdgeInsets.only(bottom: 8),
                        child: pw.Image(logoImage),
                      ),

                    pw.Text(
                      nombreTienda,
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold
                      ),
                    ),

                    if (domicilioTienda != null && domicilioTienda.isNotEmpty)
                      pw.Text(domicilioTienda, style: const pw.TextStyle(fontSize: 10), textAlign: pw.TextAlign.center),

                    pw.SizedBox(height: 5),

                    pw.Text("Ticket de Venta"),

                    pw.Text("Venta #$ventaId"),

                    pw.Text(fecha),

                  ],
                )
              ),

              pw.Divider(),

              // PRODUCTOS
              ...items.map((item){

                final precio = (item['precio'] as num).toDouble();
                final cantidad = (item['cantidad'] as num).toDouble();
                final descuento = (item['descuento'] as num?)?.toDouble() ?? 0.0;
                final nombreDescuento = item['nombre_descuento']?.toString() ?? 'Dto';
                final subtotal = cantidad * (precio * (1 - descuento / 100));

                total += subtotal;

                return pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [

                    pw.Text(item['nombre']),

                    if(item['variante_nombre'] != null)
                      pw.Text(
                        "${item['variante_nombre']}: ${item['variante_valor']}",
                        style: const pw.TextStyle(fontSize: 10)
                      ),

                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [

                        pw.Text(
                          "${item['cantidad']} x \$${item['precio']}" + (descuento > 0 ? " ($nombreDescuento: ${descuento.toStringAsFixed(0)}%)" : "")
                        ),

                        pw.Text(
                          "\$${subtotal.toStringAsFixed(2)}"
                        ),

                      ],
                    ),

                    pw.SizedBox(height: 5),

                  ],
                );

              }).toList(),

              pw.Divider(),

              // TOTAL
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [

                  pw.Text(
                    "TOTAL",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold
                    ),
                  ),

                  pw.Text(
                    "\$${total.toStringAsFixed(2)}",
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold
                    ),
                  ),

                ],
              ),

              pw.SizedBox(height: 6),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text("Metodo de Pago:", style: const pw.TextStyle(fontSize: 10)),
                  pw.Text(metodoPago.toUpperCase(), style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ],
              ),
              if (metodoPago == 'efectivo') ...[
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Pago Con:", style: const pw.TextStyle(fontSize: 10)),
                    pw.Text("\$${pagoCon.toStringAsFixed(2)}", style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
                pw.SizedBox(height: 2),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Cambio:", style: const pw.TextStyle(fontSize: 10)),
                    pw.Text("\$${cambio.toStringAsFixed(2)}", style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              ],

              pw.SizedBox(height: 10),

              pw.Center(
                child: pw.Text("Gracias por su compra")
              )

            ],
          );

        },
      ),
    );

    // 👇 ABRE VISTA PREVIA + IMPRIMIR
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
    );

  }

}