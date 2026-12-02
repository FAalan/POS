import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:pos/screens/agregar_producto_screen.dart';
import 'package:pos/screens/productos_screen.dart';
import 'package:pos/screens/scanner_screen.dart';
import '../models/item_venta.dart';
import '../models/producto.dart';
import '../services/api_service.dart';
import '../widgets/visualizar_imagen_dialog.dart';
import '../services/store_config.dart';
import 'ventas_list_screen.dart';
import 'ajustes_screen.dart';
import 'estadisticas_screen.dart';
import 'reporte_corte_screen.dart';
import '../models/usuario_actual.dart';

class VentasScreen extends StatefulWidget {
  const VentasScreen({super.key});

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen> {
  List<Producto> resultados = [];
  List<ItemVenta> carrito = [];
  
  final TextEditingController buscarController = TextEditingController();

  bool cargando = false;
  List<dynamic> descuentosActivos = [];

  @override
  void initState() {
    super.initState();
    cargarDescuentos();
  }

  void cargarDescuentos() async {
    final acts = await ApiService.obtenerDescuentosActivosHoy();
    if(mounted){
      setState(() {
        descuentosActivos = acts;
        actualizarDescuentosCarrito();
      });
    }
  }

  void actualizarDescuentosCarrito() {
    for (var item in carrito) {
      if (item.tieneDescuentoManual) continue;

      double mejorDescuentoPorc = 0.0;
      String? mejorDescuentoNombre;

      for (var d in descuentosActivos) {
        if (d == null) continue;

        final String aplicaATipo = d['aplica_a_tipo']?.toString() ?? 'productos';
        final String aplicaA = d['aplica_a']?.toString() ?? '';

        bool aplica = false;
        if (aplicaATipo == 'todos' || aplicaA == 'todos') {
          aplica = true;
        } else if (aplicaATipo == 'productos') {
          if (aplicaA.split(',').contains(item.producto.id.toString())) {
            aplica = true;
          }
        } else if (aplicaATipo == 'etiquetas') {
          final List<String> prodEtiquetas = item.producto.etiquetas;
          if (prodEtiquetas.isNotEmpty) {
            final filterTags = aplicaA.split(',').map((t) => t.trim().toLowerCase()).toSet();
            for (var tag in prodEtiquetas) {
              if (filterTags.contains(tag.trim().toLowerCase())) {
                aplica = true;
                break;
              }
            }
          }
        }

        if (aplica) {
          double descPorc = 0.0;
          final String tipo = d['tipo']?.toString() ?? 'porcentaje';
          if (tipo == 'porcentaje') {
            descPorc = (d['porcentaje'] as num?)?.toDouble() ?? 0.0;
          } else {
            int compraX = (d['compra_x'] as num?)?.toInt() ?? 0;
            double pagaY = (d['paga_y'] as num?)?.toDouble() ?? 0.0;
            if (tipo == '3x2') {
              compraX = 3;
              pagaY = 2;
            } else if (tipo == '4x2') {
              compraX = 4;
              pagaY = 2;
            } else if (tipo == '2x1_5') {
              compraX = 2;
              pagaY = 1.5;
            }

            if (compraX > 0 && item.cantidad >= compraX) {
              int grupos = item.cantidad ~/ compraX;
              int restantes = item.cantidad % compraX;
              double totalOriginal = item.cantidad * item.precio_base;
              double totalPromo = (grupos * pagaY + restantes) * item.precio_base;
              double descMonto = totalOriginal - totalPromo;
              descPorc = (descMonto / totalOriginal) * 100;
            }
          }

          if (descPorc > mejorDescuentoPorc) {
            mejorDescuentoPorc = descPorc;
            mejorDescuentoNombre = d['nombre']?.toString();
          }
        }
      }

      item.descuento = mejorDescuentoPorc;
      item.esDescuentoMonto = false;
      item.nombreDescuento = mejorDescuentoNombre;
    }
  }

  double get total {
    double t = 0;
    for (var item in carrito) {
      t += item.subtotal;
    }
    return t;
  }

  Future<void> seleccionarVariante(Producto producto) async {
    final variantes = await ApiService.obtenerVariantes(producto.id);

    if (variantes.isEmpty) {
      agregarConVariante(producto, null);
      return;
    }

    if(mounted){
      showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (context) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Seleccionar Variante",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: variantes.length,
                    itemBuilder: (context, index) {
                      final v = variantes[index];
                      return Card(
                        elevation: 0,
                        color: Colors.grey[50],
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: Colors.grey[200]!),
                          borderRadius: BorderRadius.circular(12)
                        ),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text("${v['nombre']} - ${v['valor']}", style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text("Precio: \$${v['precio']}  |  Stock: ${v['stock']}", style: TextStyle(color: Colors.grey[700])),
                          trailing: const Icon(Icons.add_circle, color: Color(0xFF1E3A8A)),
                          onTap: () {
                            Navigator.pop(context);
                            agregarConVariante(producto, v);
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    }
  }

  void agregarConVariante(Producto producto, Map<String, dynamic>? variante) {
    final index = carrito.indexWhere((i) => i.producto.id == producto.id && i.variante?['id'] == variante?['id']);

    setState(() {
      if (index != -1) {
        carrito[index].cantidad++;
      } else {
        carrito.add(
          ItemVenta(
            producto: producto,
            variante: variante,
            descuento: 0,
            tieneDescuentoManual: false,
          )
        );
      }
      actualizarDescuentosCarrito();
    });
  }

  void buscarProducto() async {
    final texto = buscarController.text.trim();
    if (texto.isEmpty) return;

    setState(() {
      cargando = true;
    });

    final productos = await ApiService.buscarProductos(texto);

    final exactBarcodeMatches = productos.where((p) => p.codigoBarras == texto).toList();
    if (exactBarcodeMatches.length == 1) {
      seleccionarVariante(exactBarcodeMatches.first);
      buscarController.clear();
      setState(() {
        cargando = false;
        resultados = [];
      });
      return;
    }

    setState(() {
      cargando = false;
      resultados = productos;
    });
  }

  void eliminarProducto(int index) {
    setState(() {
      carrito.removeAt(index);
      actualizarDescuentosCarrito();
    });
  }

  void descuentoGlobal([VoidCallback? onUpdate]) {
    TextEditingController cPorc = TextEditingController();
    TextEditingController cMonto = TextEditingController();
    showDialog(
      context: context, 
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Descuento a toda la venta", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: cPorc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Porcentaje %"), onChanged: (v) { if(v.isNotEmpty) cMonto.clear(); }),
            const SizedBox(height: 16),
            const Text("O", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(controller: cMonto, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Monto \$"), onChanged: (v) { if(v.isNotEmpty) cPorc.clear(); }),
          ]
        ),
        actions: [
          TextButton(onPressed: ()=>Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: (){
              double? porc = double.tryParse(cPorc.text);
              double? monto = double.tryParse(cMonto.text);
              setState(() {
                if (monto != null && monto > 0) {
                  double tOriginal = 0;
                  for(var i in carrito) tOriginal += (i.precio_base * i.cantidad);
                  if (tOriginal > 0) {
                    double p = (monto / tOriginal) * 100;
                    for(var i in carrito) {
                      i.descuento = p;
                      i.esDescuentoMonto = false;
                      i.tieneDescuentoManual = true;
                      i.nombreDescuento = "Desc. Global";
                    }
                  }
                } else if (porc != null) {
                  for(var i in carrito) {
                    i.descuento = porc;
                    i.esDescuentoMonto = false;
                    i.tieneDescuentoManual = true;
                    i.nombreDescuento = "Desc. Global";
                  }
                }
              });
              Navigator.pop(context);
              onUpdate?.call();
            }, 
            child: const Text("Aplicar")
          ),
        ],
      )
    );
  }
  
  void descuentoItem(int index, [VoidCallback? onUpdate]) {
    TextEditingController cPorc = TextEditingController(text: carrito[index].esDescuentoMonto ? "" : (carrito[index].descuento > 0 ? carrito[index].descuento.toString() : ""));
    TextEditingController cMonto = TextEditingController(text: carrito[index].esDescuentoMonto ? carrito[index].descuento.toString() : "");
    showDialog(
      context: context, 
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Descuento al artículo", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: cPorc, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Porcentaje %"), onChanged: (v) { if(v.isNotEmpty) cMonto.clear(); }),
            const SizedBox(height: 16),
            const Text("O", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(controller: cMonto, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Monto \$"), onChanged: (v) { if(v.isNotEmpty) cPorc.clear(); }),
          ]
        ),
        actions: [
          TextButton(onPressed: ()=>Navigator.pop(context), child: const Text("Cancelar", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: (){
              double? porc = double.tryParse(cPorc.text);
              double? monto = double.tryParse(cMonto.text);
              setState(() {
                if (monto != null && monto > 0) {
                  carrito[index].descuento = monto;
                  carrito[index].esDescuentoMonto = true;
                  carrito[index].tieneDescuentoManual = true;
                  carrito[index].nombreDescuento = "Desc. Manual";
                } else if (porc != null) {
                  carrito[index].descuento = porc;
                  carrito[index].esDescuentoMonto = false;
                  carrito[index].tieneDescuentoManual = true;
                  carrito[index].nombreDescuento = "Desc. Manual";
                } else {
                  carrito[index].descuento = 0;
                  carrito[index].esDescuentoMonto = false;
                  carrito[index].tieneDescuentoManual = false;
                  carrito[index].nombreDescuento = null;
                  actualizarDescuentosCarrito();
                }
              });
              Navigator.pop(context);
              onUpdate?.call();
            }, 
            child: const Text("Aplicar")
          ),
        ],
      )
    );
  }

  Future<void> cobrarVenta() async {
    if(carrito.isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No hay productos en el carrito", style: TextStyle(color: Colors.white)), backgroundColor: Colors.orange,)
      );
      return;
    }

    String metodoPago = 'efectivo';
    double pagoConVal = total;
    double cambioVal = 0.0;
    
    final TextEditingController pagoConController = TextEditingController(text: total.toStringAsFixed(2));

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void recalcularCambio() {
              final double recibido = double.tryParse(pagoConController.text) ?? 0.0;
              setDialogState(() {
                pagoConVal = recibido;
                if (recibido >= total) {
                  cambioVal = recibido - total;
                } else {
                  cambioVal = 0.0;
                }
              });
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text("Registrar Cobro", style: TextStyle(fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Total a pagar: \$${total.toStringAsFixed(2)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                  const SizedBox(height: 16),
                  const Text("Método de Pago:", style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text("Efectivo")),
                          selected: metodoPago == 'efectivo',
                          onSelected: (val) {
                            if (val) {
                              setDialogState(() {
                                metodoPago = 'efectivo';
                                pagoConController.text = total.toStringAsFixed(2);
                                recalcularCambio();
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text("Tarjeta")),
                          selected: metodoPago == 'tarjeta',
                          onSelected: (val) {
                            if (val) {
                              setDialogState(() {
                                metodoPago = 'tarjeta';
                                pagoConVal = total;
                                cambioVal = 0.0;
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  if (metodoPago == 'efectivo') ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: pagoConController,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: "Efectivo Recibido",
                        prefixText: "\$ ",
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => recalcularCambio(),
                    ),
                    const SizedBox(height: 12),
                    // Quick cash shortcuts
                    Wrap(
                      spacing: 8.0,
                      children: [
                        ActionChip(
                          label: const Text("Pago Exacto"),
                          onPressed: () {
                            pagoConController.text = total.toStringAsFixed(2);
                            recalcularCambio();
                          },
                        ),
                        ...[50, 100, 200, 300, 500].where((d) => d >= total || (d < total && (total - d) < 100)).map((denom) {
                          return ActionChip(
                            label: Text("\$$denom"),
                            onPressed: () {
                              pagoConController.text = denom.toDouble().toStringAsFixed(2);
                              recalcularCambio();
                            },
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Cambio a entregar:", style: TextStyle(fontSize: 16)),
                        Text(
                          "\$${cambioVal.toStringAsFixed(2)}",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: cambioVal > 0 ? Colors.green : Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancelar", style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: (metodoPago == 'efectivo' && pagoConVal < total)
                      ? null
                      : () async {
                          Navigator.pop(context);
                          
                          // Procede a guardar la venta con la información de pago
                          final ok = await ApiService.guardarVenta(
                            carrito: carrito,
                            total: total,
                            metodoPago: metodoPago,
                            pagoCon: metodoPago == 'efectivo' ? pagoConVal : total,
                            cambio: metodoPago == 'efectivo' ? cambioVal : 0.0,
                          );

                          if (ok) {
                            if (mounted) {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  icon: const Icon(Icons.check_circle, color: Colors.green, size: 60),
                                  title: const Text("¡Venta Exitosa!", textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold)),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text("Total cobrado: \$${total.toStringAsFixed(2)}", textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                                      const SizedBox(height: 8),
                                      Text("Método de Pago: ${metodoPago.toUpperCase()}", textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                                      if (metodoPago == 'efectivo') ...[
                                        const SizedBox(height: 8),
                                        Text("Cambio a entregar: \$${cambioVal.toStringAsFixed(2)}", textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                                      ],
                                    ],
                                  ),
                                  actions: [
                                    Center(
                                      child: ElevatedButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          setState(() {
                                            carrito.clear();
                                            resultados.clear();
                                            buscarController.clear();
                                          });
                                        },
                                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, minimumSize: const Size(120, 45)),
                                        child: const Text("Aceptar"),
                                      ),
                                    )
                                  ],
                                ),
                              );
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Error al guardar venta"), backgroundColor: Colors.redAccent,)
                              );
                            }
                          }
                        },
                  child: const Text("Confirmar Pago"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _mostrarCarritoModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Stack(
                children: [
                  // WATERMARK LOGO
                  if (StoreConfig.instance.logoBase64 != null && StoreConfig.instance.logoBase64!.isNotEmpty)
                    Positioned.fill(
                      child: Center(
                        child: Opacity(
                          opacity: 0.05,
                          child: Image.memory(
                            base64Decode(StoreConfig.instance.logoBase64!.contains(',') ? StoreConfig.instance.logoBase64!.split(',')[1] : StoreConfig.instance.logoBase64!),
                            width: 250,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Carrito de Compras", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                            IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                          ]
                        )
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: carrito.isEmpty 
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey[300]),
                                  const SizedBox(height: 16),
                                  Text("El carrito está vacío", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
                                ],
                              ),
                            )
                          : ListView.separated(
                              itemCount: carrito.length,
                              separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[200]),
                              itemBuilder: (context, index) {
                                final item = carrito[index];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                                  child: ListTile(
                                    leading: GestureDetector(
                                      onTap: () {
                                        if (item.producto.imagen != null && item.producto.imagen!.isNotEmpty) {
                                          mostrarImagenGrande(
                                            context,
                                            imageUrl: "${ApiService.baseUrl}${item.producto.imagen}",
                                            nombre: item.producto.nombre,
                                          );
                                        }
                                      },
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: item.producto.imagen != null && item.producto.imagen!.isNotEmpty
                                            ? Image.network(
                                                "${ApiService.baseUrl}${item.producto.imagen}",
                                                width: 40,
                                                height: 40,
                                                fit: BoxFit.cover,
                                                errorBuilder: (context, error, stackTrace) {
                                                  return Container(
                                                    width: 40,
                                                    height: 40,
                                                    color: Colors.grey.withOpacity(0.1),
                                                    child: const Icon(Icons.broken_image_outlined, size: 20, color: Colors.grey),
                                                  );
                                                },
                                              )
                                            : Container(
                                                width: 40,
                                                height: 40,
                                                color: Colors.grey.withOpacity(0.1),
                                                child: Icon(
                                                  Icons.image_outlined,
                                                  size: 20,
                                                  color: Theme.of(context).primaryColor.withOpacity(0.6),
                                                ),
                                              ),
                                      ),
                                    ),
                                    title: Text(item.producto.nombre, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Wrap(
                                          crossAxisAlignment: WrapCrossAlignment.center,
                                          children: [
                                            if (item.variante != null)
                                              Text(
                                                "${item.variante!['nombre']} - ${item.variante!['valor']} | ",
                                                style: TextStyle(color: Colors.grey[600]),
                                              ),
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  if (item.cantidad > 1) {
                                                    item.cantidad--;
                                                    actualizarDescuentosCarrito();
                                                  } else {
                                                    eliminarProducto(index);
                                                  }
                                                });
                                                setModalState((){});
                                              },
                                              child: Icon(Icons.remove_circle_outline, size: 22, color: Colors.grey[600]),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 10),
                                              child: Text(
                                                "${item.cantidad}",
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () {
                                                setState(() {
                                                  item.cantidad++;
                                                  actualizarDescuentosCarrito();
                                                });
                                                setModalState((){});
                                              },
                                              child: Icon(Icons.add_circle_outline, size: 22, color: Colors.grey[600]),
                                            ),
                                            Text(
                                              "  x \$${item.precio_base}",
                                              style: TextStyle(color: Colors.grey[600]),
                                            ),
                                          ],
                                        ),
                                        if (item.descuento > 0)
                                          Container(
                                            margin: const EdgeInsets.only(top: 4),
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                                            child: Text(
                                              "${item.nombreDescuento ?? 'Dto'}: " + (item.esDescuentoMonto ? "-\$${item.descuento.toStringAsFixed(2)}" : "${item.descuento.toStringAsFixed(0)}%"),
                                              style: const TextStyle(color: Colors.orange, fontSize: 12, fontWeight: FontWeight.w600),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          )
                                      ],
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text("\$${item.subtotal.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                        ),
                                        const SizedBox(width: 4),
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          tooltip: "Descuento",
                                          icon: const Icon(Icons.local_offer_outlined, color: Colors.blue, size: 20),
                                          style: IconButton.styleFrom(backgroundColor: Colors.blue.withOpacity(0.1), padding: const EdgeInsets.all(4)),
                                          onPressed: () => descuentoItem(index, () => setModalState((){})),
                                        ),
                                        const SizedBox(width: 4),
                                        IconButton(
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(),
                                          tooltip: "Eliminar",
                                          icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                          style: IconButton.styleFrom(backgroundColor: Colors.red.withOpacity(0.1), padding: const EdgeInsets.all(4)),
                                          onPressed: () {
                                            eliminarProducto(index);
                                            setModalState((){});
                                          },
                                        )
                                      ],
                                    ),
                                  ),
                                );
                              },
                          )
                      ),
                      // PANEL DE CHECKOUT
                      Container(
                        padding: EdgeInsets.only(
                          left: 16, right: 16, top: 16,
                          bottom: MediaQuery.of(context).padding.bottom + 16,
                        ),
                        decoration: BoxDecoration(
                           color: Theme.of(context).colorScheme.primaryContainer,
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                Text("\$${total.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 24, color: Colors.green)),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: OutlinedButton(
                                    onPressed: () {
                                      descuentoGlobal(() => setModalState((){}));
                                    },
                                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                                    child: const Icon(Icons.local_offer),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 3,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      Navigator.pop(context); // Close modal
                                      cobrarVenta();          // Initiate charging
                                    },
                                    icon: const Icon(Icons.payment),
                                    label: const Text("COBRAR", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Theme.of(context).colorScheme.secondary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          ]
                        )
                      )
                    ]
                  )
                ]
              )
            );
          }
        );
      }
    );
  }

  Widget _buildMainPanel(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // SEARCH BAR
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8E3E0),
              borderRadius: BorderRadius.circular(12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: buscarController,
                    decoration: InputDecoration(
                      hintText: "Escanear o buscar producto...",
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      filled: false,
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.qr_code_scanner, color: Color(0xFF006EAD)),
                        tooltip: 'Escanear Código',
                        onPressed: () async {
                          final codigo = await Navigator.push(context, MaterialPageRoute(builder: (context) => const ScannerScreen()));
                          if (codigo != null) {
                            buscarController.text = codigo;
                            buscarProducto();
                          }
                        },
                      ),
                    ),
                    onSubmitted: (value) => buscarProducto(),
                  ),
                ),
                const SizedBox(width: 8),
                cargando 
                  ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)))
                  : ElevatedButton(
                      onPressed: buscarProducto,
                      style: ElevatedButton.styleFrom(
                        elevation: 0,
                        backgroundColor: const Color(0xFFFDEEEA),
                        foregroundColor: Theme.of(context).colorScheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Icon(Icons.search),
                    )
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // RESULTS LIST (Only visible if searching)
          if(resultados.isNotEmpty)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Theme.of(context).colorScheme.primary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 16, top: 12, bottom: 4),
                      child: Text("Resultados", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    ),
                    Expanded(
                      child: ListView.builder(
                      itemCount: resultados.length,
                      itemBuilder: (context, index){
                        final producto = resultados[index];
                        return ListTile(
                          leading: GestureDetector(
                            onTap: () {
                              if (producto.imagen != null && producto.imagen!.isNotEmpty) {
                                mostrarImagenGrande(
                                  context,
                                  imageUrl: "${ApiService.baseUrl}${producto.imagen}",
                                  nombre: producto.nombre,
                                );
                              }
                            },
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: producto.imagen != null && producto.imagen!.isNotEmpty
                                  ? Image.network(
                                      "${ApiService.baseUrl}${producto.imagen}",
                                      width: 40,
                                      height: 40,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          width: 40,
                                          height: 40,
                                          color: Colors.grey.withOpacity(0.1),
                                          child: const Icon(Icons.broken_image_outlined, size: 20, color: Colors.grey),
                                        );
                                      },
                                    )
                                  : Container(
                                      width: 40,
                                      height: 40,
                                      color: Colors.grey.withOpacity(0.1),
                                      child: Icon(
                                        Icons.image_outlined,
                                        size: 20,
                                        color: Theme.of(context).colorScheme.primary.withOpacity(0.6),
                                      ),
                                    ),
                            ),
                          ),
                          title: Text(producto.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text("Precio: \$${producto.precioVenta}"),
                          trailing: ElevatedButton.icon(
                            icon: const Icon(Icons.add_shopping_cart, size: 18),
                            label: const Text("Añadir"),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              elevation: 0,
                              backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                              foregroundColor: Theme.of(context).colorScheme.primary,
                            ),
                            onPressed: () => seleccionarVariante(producto),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
    ],
      ),
    );
  }

 Widget _buildDesktopCheckoutPanel(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 8))
        ]
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // PARTE SUPERIOR: Total y Artículos
            Column(
              children: [
                const Icon(Icons.receipt, size: 48, color: Color(0xFFF8B4A8)),
                const SizedBox(height: 16),
                const Text("TOTAL A PAGAR", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  color: Colors.black.withOpacity(0.08),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      "\$${total.toStringAsFixed(2)}",
                      style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Artículos:", style: TextStyle(color: Colors.white70)),
                    Text("${carrito.length}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ],
                ),
                const Divider(color: Colors.white24, height: 32),
              ],
            ),

            // PARTE CENTRAL: LOGO DE LA TIENDA
            if (StoreConfig.instance.logoBase64 != null && StoreConfig.instance.logoBase64!.isNotEmpty)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Image.memory(
                    base64Decode(StoreConfig.instance.logoBase64!.contains(',') 
                        ? StoreConfig.instance.logoBase64!.split(',')[1] 
                        : StoreConfig.instance.logoBase64!),
                    fit: BoxFit.contain, // Ajusta el logo para que no se deforme
                  ),
                ),
              )
            else
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Image.asset('assets/images/logo_app2.png', fit: BoxFit.contain),
                ),
              ),

            // PARTE INFERIOR: Botones de Descuento y Cobro
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _mostrarCarritoModal(context),
                    icon: const Icon(Icons.shopping_cart_outlined, size: 22),
                    label: const Text("VER CARRITO", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF006EAD),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
 Widget _buildMobileCheckoutPanel(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, -5))
        ]
      ),
      clipBehavior: Clip.antiAlias, // Evita que el logo de fondo se salga de los bordes redondeados
      child: Stack(
        children: [
          // 1. LOGO DE FONDO (Marca de Agua)
          if (StoreConfig.instance.logoBase64 != null && StoreConfig.instance.logoBase64!.isNotEmpty)
            Positioned.fill(
              child: Center(
                child: Opacity(
                  opacity: 0.5, // Opacidad baja para no interferir con la lectura
                  child: Image.memory(
                    base64Decode(StoreConfig.instance.logoBase64!.contains(',') 
                        ? StoreConfig.instance.logoBase64!.split(',')[1] 
                        : StoreConfig.instance.logoBase64!),
                    width: double.infinity, 
                    height: double.infinity,   
                    fit: BoxFit.fitWidth, 
                    alignment: Alignment.center,
                  ),
                ),
              ),
            ),

          // 2. ELEMENTOS SOBRE EL LOGO
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("TOTAL A PAGAR", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                          Text(
                            "\$${total.toStringAsFixed(2)}",
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      Text("Items: ${carrito.length}", style: const TextStyle(color: Colors.white70, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _mostrarCarritoModal(context),
                          icon: const Icon(Icons.shopping_cart_checkout),
                          label: const Text("VER CARRITO", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: AppBar(
        title: AnimatedBuilder(
          animation: StoreConfig.instance,
          builder: (context, _) {
            return Text(
              StoreConfig.instance.nombre,
              style: const TextStyle(fontWeight: FontWeight.w600, letterSpacing: 0.5),
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: 'Agregar Producto',
            icon: const Icon(Icons.add_box),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context)=>const AgregarProductoScreen())),
          ),
          IconButton(
            tooltip: 'Historial de Ventas',
            icon: const Icon(Icons.receipt_long),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder:(context)=>const VentasListScreen())),
          ),
          if (UsuarioActual.isAdmin) ...[
            IconButton(
              tooltip: 'Estadísticas / Dashboard',
              icon: const Icon(Icons.bar_chart),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder:(context)=>const EstadisticasScreen())),
            ),
            IconButton(
              tooltip: 'Corte de Caja',
              icon: const Icon(Icons.point_of_sale),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder:(context)=>const ReporteCorteScreen())),
            ),
          ],
          IconButton(
            tooltip: 'Inventario',
            icon: const Icon(Icons.inventory),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context)=>const ProductosScreen())),
          ),
          IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (context)=>const AjustesScreen()));
              cargarDescuentos();
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth < 800;

          if (isMobile) {
            // Diseño para Celular
            return Column(
              children: [
                Expanded(child: _buildMainPanel(context)),
                _buildMobileCheckoutPanel(context),
              ],
            );
          } else {
            // Diseño para Tablet/Escritorio
            return Row(
              children: [
                Expanded(flex: 3, child: _buildMainPanel(context)),
                Expanded(flex: 1, child: _buildDesktopCheckoutPanel(context)),
              ],
            );
          }
        },
      ),
    );
  }
}