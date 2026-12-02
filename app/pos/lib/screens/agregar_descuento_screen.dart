import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/producto.dart';
import '../screens/scanner_screen.dart';

class AgregarDescuentoScreen extends StatefulWidget {
  const AgregarDescuentoScreen({super.key});

  @override
  State<AgregarDescuentoScreen> createState() => _AgregarDescuentoScreenState();
}

class _AgregarDescuentoScreenState extends State<AgregarDescuentoScreen> {
  final nombreController = TextEditingController();
  final porcController = TextEditingController();
  final buscarController = TextEditingController();
  
  final compraXController = TextEditingController();
  final pagaYController = TextEditingController();

  bool act = true;
  String tipoDescuento = 'porcentaje'; // 'porcentaje', '3x2', '4x2', '2x1_5', 'personalizado'
  String aplicaATipo = 'todos'; // 'todos', 'productos', 'etiquetas'
  
  List<Producto> productosSeleccionados = [];
  List<Producto> resultadosBusqueda = [];
  bool buscando = false;

  List<String> etiquetasDisponibles = [];
  final etiquetasSeleccionadas = <String>{};
  bool cargandoEtiquetas = false;

  final diasSeleccionados = <String>{};
  final List<String> diasDisponibles = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"];

  @override
  void initState() {
    super.initState();
    cargarEtiquetas();
  }

  void cargarEtiquetas() async {
    setState(() => cargandoEtiquetas = true);
    final tags = await ApiService.obtenerEtiquetas();
    setState(() {
      etiquetasDisponibles = tags;
      cargandoEtiquetas = false;
    });
  }

  Future<void> buscarProducto() async {
    final texto = buscarController.text.trim();
    if (texto.isEmpty) return;

    setState(() => buscando = true);
    final productos = await ApiService.buscarProductos(texto);
    
    // Si la búsqueda retorna exactamente un producto por código de barras, añadirlo directamente
    if (productos.length == 1 && texto == productos[0].codigoBarras) {
      final p = productos[0];
      if (!productosSeleccionados.any((prod) => prod.id == p.id)) {
        productosSeleccionados.add(p);
      }
      buscarController.clear();
      resultadosBusqueda = [];
      buscando = false;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Producto '${p.nombre}' añadido correctamente"), duration: const Duration(seconds: 1)),
      );
      return;
    }

    setState(() {
      buscando = false;
      resultadosBusqueda = productos;
    });
  }

  void guardar() async {
    if(nombreController.text.isEmpty || diasSeleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Llena el nombre y selecciona los días")));
      return;
    }

    double porcentaje = 0.0;
    if (tipoDescuento == 'porcentaje') {
      porcentaje = double.tryParse(porcController.text) ?? 0.0;
      if (porcentaje <= 0 || porcentaje > 100) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("El porcentaje debe estar entre 1 y 100")));
        return;
      }
    }

    int compraX = 0;
    double pagaY = 0.0;
    if (tipoDescuento == 'personalizado') {
      compraX = int.tryParse(compraXController.text) ?? 0;
      pagaY = double.tryParse(pagaYController.text) ?? 0.0;
      if (compraX <= 0 || pagaY <= 0 || pagaY >= compraX) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Valores incorrectos. El valor a pagar debe ser menor que la cantidad a llevar.")));
        return;
      }
    } else if (tipoDescuento == '3x2') {
      compraX = 3;
      pagaY = 2;
    } else if (tipoDescuento == '4x2') {
      compraX = 4;
      pagaY = 2;
    } else if (tipoDescuento == '2x1_5') {
      compraX = 2;
      pagaY = 1.5;
    }

    if(aplicaATipo == 'productos' && productosSeleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Selecciona al menos un producto")));
      return;
    }

    if(aplicaATipo == 'etiquetas' && etiquetasSeleccionadas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Selecciona al menos una etiqueta de categoría")));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Guardando...")));

    final diasTxt = diasSeleccionados.join(',');
    
    String aplicaA = "todos";
    if (aplicaATipo == 'productos') {
      aplicaA = productosSeleccionados.map((p) => p.id).join(',');
    } else if (aplicaATipo == 'etiquetas') {
      aplicaA = etiquetasSeleccionadas.join(',');
    }

    final ok = await ApiService.crearDescuento(
      nombre: nombreController.text,
      porcentaje: porcentaje,
      aplicaA: aplicaA,
      dias: diasTxt,
      activo: act,
      tipo: tipoDescuento,
      compraX: compraX,
      pagaY: pagaY,
      aplicaATipo: aplicaATipo,
    );

    if (ok && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Crear Descuento / Cupón")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: nombreController, 
              decoration: const InputDecoration(
                labelText: "Nombre de la promoción (ej: Promoción de Verano)",
                border: OutlineInputBorder(),
              )
            ),
            const SizedBox(height: 16),
            
            DropdownButtonFormField<String>(
              value: tipoDescuento,
              decoration: const InputDecoration(
                labelText: "Tipo de Descuento",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'porcentaje', child: Text("Porcentaje fijo (%)")),
                DropdownMenuItem(value: '3x2', child: Text("Promoción 3x2")),
                DropdownMenuItem(value: '4x2', child: Text("Promoción 4x2")),
                DropdownMenuItem(value: '2x1_5', child: Text("2x1 y medio (Segunda al 50%)")),
                DropdownMenuItem(value: 'personalizado', child: Text("Cantidad personalizada (Lleva X, paga Y)")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    tipoDescuento = val;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            if (tipoDescuento == 'porcentaje') ...[
              TextField(
                controller: porcController, 
                keyboardType: TextInputType.number, 
                decoration: const InputDecoration(
                  labelText: "Porcentaje de descuento (1-100)",
                  border: OutlineInputBorder(),
                )
              ),
              const SizedBox(height: 16),
            ],

            if (tipoDescuento == 'personalizado') ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: compraXController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Lleva (Cantidad X)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: pagaYController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Paga (Cantidad Y)",
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            DropdownButtonFormField<String>(
              value: aplicaATipo,
              decoration: const InputDecoration(
                labelText: "Aplica a",
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'todos', child: Text("Todo el catálogo de productos")),
                DropdownMenuItem(value: 'productos', child: Text("Productos específicos")),
                DropdownMenuItem(value: 'etiquetas', child: Text("Categorías / Etiquetas")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    aplicaATipo = val;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            
            if (aplicaATipo == 'productos') ...[
              const Text("Seleccionar productos:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: buscarController,
                      decoration: const InputDecoration(
                        labelText: "Buscar por nombre o escanear código...",
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => buscarProducto(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Escanear con cámara',
                    icon: const Icon(Icons.qr_code_scanner, color: Colors.blueAccent),
                    onPressed: () async {
                      final codigo = await Navigator.push(context, MaterialPageRoute(builder: (context) => const ScannerScreen()));
                      if (codigo != null) {
                        buscarController.text = codigo;
                        buscarProducto();
                      }
                    },
                  ),
                  ElevatedButton(
                    onPressed: buscarProducto,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    ),
                    child: const Text("Buscar"),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (buscando) const Center(child: CircularProgressIndicator()),
              if (!buscando && resultadosBusqueda.isNotEmpty)
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListView.builder(
                    itemCount: resultadosBusqueda.length,
                    itemBuilder: (context, i) {
                      final p = resultadosBusqueda[i];
                      return ListTile(
                        title: Text(p.nombre),
                        subtitle: Text(p.codigoBarras != null ? "Código: ${p.codigoBarras} | \$${p.precioVenta}" : "\$${p.precioVenta}"),
                        trailing: IconButton(
                          icon: const Icon(Icons.add_circle, color: Colors.green),
                          onPressed: () {
                            if (!productosSeleccionados.any((prod) => prod.id == p.id)) {
                              setState(() => productosSeleccionados.add(p));
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 10),
              if (productosSeleccionados.isNotEmpty) ...[
                const Text("Productos seleccionados:", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: productosSeleccionados.map((p) {
                    return Chip(
                      label: Text(p.nombre),
                      backgroundColor: Colors.blue[50],
                      deleteIconColor: Colors.red,
                      onDeleted: () => setState(() => productosSeleccionados.remove(p)),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),
            ],

            if (aplicaATipo == 'etiquetas') ...[
              const Text("Seleccionar categorías / etiquetas:", style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (cargandoEtiquetas)
                const Center(child: CircularProgressIndicator())
              else if (etiquetasDisponibles.isEmpty)
                const Text("No hay etiquetas creadas en el inventario de productos.", style: TextStyle(color: Colors.grey))
              else
                Wrap(
                  spacing: 8.0,
                  runSpacing: 4.0,
                  children: etiquetasDisponibles.map((tag) {
                    final isSelected = etiquetasSeleccionadas.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: isSelected,
                      selectedColor: Colors.blue[100],
                      checkmarkColor: Colors.blue[900],
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            etiquetasSeleccionadas.add(tag);
                          } else {
                            etiquetasSeleccionadas.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),
            ],

            const Text("Días válidos:", style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8.0,
              runSpacing: 4.0,
              children: diasDisponibles.map((dia) {
                return FilterChip(
                  label: Text(dia),
                  selected: diasSeleccionados.contains(dia),
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        diasSeleccionados.add(dia);
                      } else {
                        diasSeleccionados.remove(dia);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            
            SwitchListTile(
              title: const Text("Promoción Activa", style: TextStyle(fontWeight: FontWeight.bold)),
              value: act,
              onChanged: (v) => setState(() => act = v),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),
            
            ElevatedButton(
              onPressed: guardar,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text("Guardar Descuento / Promoción", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }
}
