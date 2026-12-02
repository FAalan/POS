import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../services/pdf_service.dart';
import '../services/printer_service.dart';

class DetalleVentaScreen extends StatefulWidget {
  final int ventaId;

  const DetalleVentaScreen({super.key, required this.ventaId});

  @override
  State<DetalleVentaScreen> createState() => _DetalleVentaScreenState();
}

class _DetalleVentaScreenState extends State<DetalleVentaScreen> {
  List items = [];
  bool cargando = true;
  String fecha = "";
  String estado = "completada";
  String vendedor = "N/A";
  String cancelador = "N/A";

  double total = 0;
  String metodoPago = "efectivo";
  double pagoCon = 0.0;
  double cambio = 0.0;

  // Configuración de la tienda
  String nombreTienda = "MI NEGOCIO";
  String? domicilioTienda;
  String? logoBase64;

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    // Cargar configuración de tienda
    nombreTienda = await ApiService.obtenerConfiguracion("nombre_tienda") ?? "MI NEGOCIO";
    domicilioTienda = await ApiService.obtenerConfiguracion("domicilio_tienda");
    logoBase64 = await ApiService.obtenerConfiguracion("logo_base64");

    // Cargar detalle de venta
    final data = await ApiService.obtenerDetalleVenta(widget.ventaId);

    double t = 0;

    for (var item in data) {
      final precio = (item['precio'] as num).toDouble();
      final cantidad = (item['cantidad'] as num).toDouble();
      final descuento = (item['descuento'] as num?)?.toDouble() ?? 0;

      final precioConDescuento = precio - (precio * descuento / 100);

      t += cantidad * precioConDescuento;
    }

    if (mounted) {
      setState(() {
        items = data;
        total = t;
        cargando = false;
        if (items.isNotEmpty) {
          fecha = items[0]['fecha'];
          estado = items[0]['estado'] ?? 'completada';
          vendedor = items[0]['vendedor_nombre'] ?? 'N/A';
          cancelador = items[0]['cancelador_nombre'] ?? 'N/A';
          metodoPago = items[0]['metodo_pago'] ?? 'efectivo';
          pagoCon = (items[0]['pago_con'] as num?)?.toDouble() ?? 0.0;
          cambio = (items[0]['cambio'] as num?)?.toDouble() ?? 0.0;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Venta #${widget.ventaId}"),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: "Ver PDF",
            onPressed: () {
              PdfService.generarTicket(
                ventaId: widget.ventaId,
                fecha: fecha.isNotEmpty
                    ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(fecha).toLocal())
                    : "",
                items: items,
                metodoPago: metodoPago,
                pagoCon: pagoCon,
                cambio: cambio,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: "Imprimir Ticket",
            onPressed: () async {
              try {
                await PrinterService.imprimirTicket(
                  ventaId: widget.ventaId,
                  fecha: fecha.isNotEmpty
                      ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(fecha).toLocal())
                      : null,
                  items: items,
                  total: total,
                  metodoPago: metodoPago,
                  pagoCon: pagoCon,
                  cambio: cambio,
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                }
              }
            },
          ),
        ],
      ),

      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // 🧾 ENCABEZADO DE LA TIENDA
                  if (logoBase64 != null && logoBase64!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Image.memory(
                        base64Decode(logoBase64!),
                        height: 60,
                        fit: BoxFit.contain,
                      ),
                    ),
                  
                  Text(
                    nombreTienda,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),

                  if (domicilioTienda != null && domicilioTienda!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        domicilioTienda!,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ),

                  const SizedBox(height: 10),

                  Text("Ticket de Venta #${widget.ventaId}", style: const TextStyle(fontWeight: FontWeight.w600)),

                  if (fecha.isNotEmpty)
                    Text(
                      DateFormat(
                        'dd/MM/yyyy HH:mm',
                      ).format(DateTime.parse(fecha).toLocal()),
                    ),
                    
                  Text("Atendido por: $vendedor", style: const TextStyle(color: Colors.blueAccent)),

                  const Divider(),

                  // 🛒 LISTA
                  Expanded(
                    child: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];

                        final subtotal = item['cantidad'] * item['precio'];

                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // nombre producto
                              Text(
                                item['nombre'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              // variante si existe
                              if (item['variante_nombre'] != null)
                                Text(
                                  "${item['variante_nombre']}: ${item['variante_valor']}",
                                  style: const TextStyle(fontSize: 12),
                                ),

                              // cantidad x precio
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "${item['cantidad']} x \$${item['precio']}",
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  if (item['descuento'] > 0)
                                    Text(
                                      "${item['nombre_descuento'] ?? 'Desc'}: ${((item['descuento'] as num).toDouble()).toStringAsFixed(0)}%",
                                      style: const TextStyle(fontSize: 12, color: Colors.blue, fontWeight: FontWeight.w600),
                                    )
                                ],
                              ),

                              // subtotal alineado a la derecha
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  "\$${subtotal.toStringAsFixed(2)}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),

                              const Divider(),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                  // 💰 TOTAL
                  const Divider(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "TOTAL",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      Text(
                        "\$${total.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Método de Pago:", style: TextStyle(fontSize: 14, color: Colors.grey)),
                      Text(metodoPago.toUpperCase(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (metodoPago == 'efectivo') ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Pagó Con:", style: TextStyle(fontSize: 14, color: Colors.grey)),
                        Text("\$${pagoCon.toStringAsFixed(2)}", style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Cambio:", style: TextStyle(fontSize: 14, color: Colors.grey)),
                        Text("\$${cambio.toStringAsFixed(2)}", style: const TextStyle(fontSize: 14, color: Colors.green, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],

                  const SizedBox(height: 10),

                  const Text(
                    "¡Gracias por su compra!",
                    style: TextStyle(fontSize: 12),
                  ),

                  const SizedBox(height: 20),

                  if (estado != 'cancelada')
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 50)
                      ),
                      onPressed: () async {
                        final val = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
                          title: const Text("Cancelar Venta"),
                          content: const Text("Se revertirá el inventario, ¿continuar?"),
                          actions: [
                            TextButton(onPressed: ()=>Navigator.pop(context, false), child: const Text("Cerrar")),
                            TextButton(onPressed: ()=>Navigator.pop(context, true), child: const Text("Cancelar Venta")),
                          ],
                        ));

                        if (val == true) {
                          try {
                            final ok = await ApiService.cancelarVenta(widget.ventaId);
                            if(ok) {
                               if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Venta Cancelada")));
                               if (mounted) Navigator.pop(context);
                            }
                          }catch(e) {
                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
                          }
                        }
                      },
                      child: const Text("CANCELAR VENTA"),
                    )
                  else ...[
                    const Text("--- ESTA VENTA FUE CANCELADA ---", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 5),
                    Text("Cancelada por: $cancelador", style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                  ]

                ],
              ),
            ),
    );
  }
}
