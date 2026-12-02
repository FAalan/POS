import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'detalle_venta_screen.dart';

class ReporteCorteScreen extends StatefulWidget {
  const ReporteCorteScreen({super.key});

  @override
  State<ReporteCorteScreen> createState() => _ReporteCorteScreenState();
}

class _ReporteCorteScreenState extends State<ReporteCorteScreen> {
  bool cargando = true;
  String modoVista = 'dia'; // 'dia' o 'mes'
  DateTime fechaSeleccionada = DateTime.now();

  List<dynamic> ventasApi = [];
  List<dynamic> ventasFiltradas = [];

  List<String> todasEtiquetas = [];
  Set<String> etiquetasSeleccionadas = {};

  double totalVentasDinero = 0;
  double totalEfectivo = 0;
  double totalTarjeta = 0;
  int numeroVentas = 0;

  Map<String, double> cajerosTotales = {};
  Map<String, int> cajerosVentas = {};

  Map<String, double> etiquetasTotales = {};
  Map<String, int> etiquetasCantidades = {};

  @override
  void initState() {
    super.initState();
    _cargarInicial();
  }

  Future<void> _cargarInicial() async {
    final etiquetas = await ApiService.obtenerEtiquetas();
    todasEtiquetas = List<String>.from(etiquetas);
    todasEtiquetas.add('Sin etiqueta'); // Para los que no tienen
    etiquetasSeleccionadas = Set<String>.from(todasEtiquetas); // Seleccionar todas por defecto

    await _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => cargando = true);

    String fechaStr;
    if (modoVista == 'dia') {
      fechaStr = DateFormat('yyyy-MM-dd').format(fechaSeleccionada);
    } else {
      fechaStr = DateFormat('yyyy-MM').format(fechaSeleccionada);
    }

    final data = await ApiService.obtenerReporteDetallado(fecha: fechaStr);
    
    if (mounted) {
      setState(() {
        ventasApi = data;
        _calcularResultados();
        cargando = false;
      });
    }
  }

  void _calcularResultados() {
    totalVentasDinero = 0;
    totalEfectivo = 0;
    totalTarjeta = 0;
    numeroVentas = 0;
    cajerosTotales.clear();
    cajerosVentas.clear();
    etiquetasTotales.clear();
    etiquetasCantidades.clear();
    ventasFiltradas.clear();

    for (var venta in ventasApi) {
      // Ignorar ventas canceladas en los totales monetarios
      bool esCancelada = (venta['estado'] == 'cancelada' || venta['cancelada'] == 1);
      
      double ventaFiltradaTotal = 0;
      List<dynamic> itemsFiltrados = [];

      for (var item in (venta['items'] ?? [])) {
        List<String> itemTags = [];
        if (item['etiquetas'] != null && item['etiquetas'] is List) {
          itemTags = List<String>.from(item['etiquetas']);
        }
        if (itemTags.isEmpty) itemTags.add('Sin etiqueta');

        // Verificar si el item tiene al menos una etiqueta seleccionada
        bool match = false;
        for (var tag in itemTags) {
          if (etiquetasSeleccionadas.contains(tag)) {
            match = true;
            break;
          }
        }

        if (match) {
          itemsFiltrados.add(item);
          
          double precio = (item['precio'] as num).toDouble();
          double descuento = (item['descuento'] as num?)?.toDouble() ?? 0.0;
          int cantidad = (item['cantidad'] as num).toInt();
          double subtotal = cantidad * precio * (1 - descuento / 100);
          
          if (!esCancelada) {
            ventaFiltradaTotal += subtotal;
            
            // Sumar a desglose por etiquetas
            for (var tag in itemTags) {
              if (etiquetasSeleccionadas.contains(tag)) {
                etiquetasTotales[tag] = (etiquetasTotales[tag] ?? 0) + subtotal;
                etiquetasCantidades[tag] = (etiquetasCantidades[tag] ?? 0) + cantidad;
              }
            }
          }
        }
      }

      if (itemsFiltrados.isNotEmpty) {
        // La venta tiene items válidos bajo el filtro actual
        ventasFiltradas.add({
          ...venta,
          'items_filtrados': itemsFiltrados,
          'total_filtrado': ventaFiltradaTotal
        });

        if (!esCancelada && ventaFiltradaTotal > 0) {
          numeroVentas++;
          totalVentasDinero += ventaFiltradaTotal;
          
          if (venta['metodo_pago'] == 'tarjeta') {
            totalTarjeta += ventaFiltradaTotal;
          } else {
            totalEfectivo += ventaFiltradaTotal;
          }

          String vendedor = venta['vendedor_nombre'] ?? 'Sistema';
          cajerosTotales[vendedor] = (cajerosTotales[vendedor] ?? 0) + ventaFiltradaTotal;
          cajerosVentas[vendedor] = (cajerosVentas[vendedor] ?? 0) + 1;
        }
      }
    }
  }

  void _seleccionarFecha() async {
    if (modoVista == 'dia') {
      final DateTime? picked = await showDatePicker(
        context: context,
        initialDate: fechaSeleccionada,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
      );
      if (picked != null) {
        setState(() => fechaSeleccionada = picked);
        _cargarDatos();
      }
    } else {
      // Selector de mes simple
      await showDialog(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text("Seleccionar Mes"),
            content: SizedBox(
              width: 300,
              height: 300,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.5,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  return InkWell(
                    onTap: () {
                      setState(() {
                        fechaSeleccionada = DateTime(fechaSeleccionada.year, index + 1, 1);
                      });
                      Navigator.pop(context);
                      _cargarDatos();
                    },
                    child: Center(
                      child: Text(
                        DateFormat('MMM').format(DateTime(2022, index + 1, 1)),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () {
                      setState(() {
                        fechaSeleccionada = DateTime(fechaSeleccionada.year - 1, fechaSeleccionada.month, 1);
                      });
                      // Pequeño hack para redibujar el modal
                      Navigator.pop(context);
                      _seleccionarFecha();
                    },
                  ),
                  Text("${fechaSeleccionada.year}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward),
                    onPressed: () {
                      setState(() {
                        fechaSeleccionada = DateTime(fechaSeleccionada.year + 1, fechaSeleccionada.month, 1);
                      });
                      Navigator.pop(context);
                      _seleccionarFecha();
                    },
                  )
                ],
              )
            ],
          );
        }
      );
    }
  }

  void _toggleEtiqueta(String tag) {
    setState(() {
      if (etiquetasSeleccionadas.contains(tag)) {
        etiquetasSeleccionadas.remove(tag);
      } else {
        etiquetasSeleccionadas.add(tag);
      }
      _calcularResultados();
    });
  }

  void _seleccionarTodasEtiquetas(bool seleccionar) {
    setState(() {
      if (seleccionar) {
        etiquetasSeleccionadas = Set<String>.from(todasEtiquetas);
      } else {
        etiquetasSeleccionadas.clear();
      }
      _calcularResultados();
    });
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1E3A8A).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Corte Calculado (Según filtros)", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text("\$${totalVentasDinero.toStringAsFixed(2)}", style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSummaryItem("Efectivo", "\$${totalEfectivo.toStringAsFixed(2)}", Icons.money, Colors.greenAccent),
              _buildSummaryItem("Tarjeta", "\$${totalTarjeta.toStringAsFixed(2)}", Icons.credit_card, Colors.orangeAccent),
              _buildSummaryItem("Ventas", "$numeroVentas", Icons.receipt_long, Colors.white),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String title, String value, IconData icon, Color iconColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(width: 4),
            Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTagsFilter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.label, color: Color(0xFF1E3A8A)),
                  SizedBox(width: 8),
                  Text("Filtrar por Etiquetas", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: () => _seleccionarTodasEtiquetas(true),
                    child: const Text("Todas"),
                  ),
                  TextButton(
                    onPressed: () => _seleccionarTodasEtiquetas(false),
                    child: const Text("Ninguna"),
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: todasEtiquetas.map((tag) {
              final isSelected = etiquetasSeleccionadas.contains(tag);
              return FilterChip(
                label: Text(tag, style: TextStyle(color: isSelected ? Colors.white : Colors.black87)),
                selected: isSelected,
                selectedColor: const Color(0xFF1E3A8A),
                checkmarkColor: Colors.white,
                backgroundColor: Colors.grey[200],
                onSelected: (_) => _toggleEtiqueta(tag),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownList(String title, Map<String, double> totales, Map<String, int> cantidades, IconData icon) {
    if (totales.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: const Center(child: Text("Sin datos para este filtro")),
      );
    }

    var sortedEntries = totales.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(icon, color: const Color(0xFF1E3A8A)),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedEntries.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final key = sortedEntries[index].key;
              final total = sortedEntries[index].value;
              final cant = cantidades[key] ?? 0;
              return ListTile(
                title: Text(key, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text("Operaciones / Items: $cant"),
                trailing: Text("\$${total.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 16)),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSalesList() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text("Historial de Ventas (Filtradas)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          const Divider(height: 1),
          if (ventasFiltradas.isEmpty)
            const Padding(padding: EdgeInsets.all(24.0), child: Center(child: Text("No se encontraron ventas con estas etiquetas.")))
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: ventasFiltradas.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final v = ventasFiltradas[index];
                final isCancelada = (v['estado'] == 'cancelada' || v['cancelada'] == 1);
                final itemsList = v['items_filtrados'] as List;
                
                String itemsSummary = itemsList.take(2).map((i) => "${i['cantidad']}x ${i['producto_nombre']}").join(", ");
                if (itemsList.length > 2) itemsSummary += " ...(+${itemsList.length - 2})";

                final fecha = DateTime.parse(v['fecha']).toLocal();

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isCancelada ? Colors.red.withOpacity(0.1) : (v['metodo_pago'] == 'tarjeta' ? Colors.orange.withOpacity(0.1) : Colors.green.withOpacity(0.1)),
                    child: Icon(
                      isCancelada ? Icons.block : (v['metodo_pago'] == 'tarjeta' ? Icons.credit_card : Icons.money),
                      color: isCancelada ? Colors.red : (v['metodo_pago'] == 'tarjeta' ? Colors.orange : Colors.green),
                    ),
                  ),
                  title: Row(
                    children: [
                      Text("Venta #${v['id']}", style: TextStyle(fontWeight: FontWeight.bold, decoration: isCancelada ? TextDecoration.lineThrough : null)),
                      const SizedBox(width: 8),
                      Text(DateFormat('HH:mm').format(fecha), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(itemsSummary, style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                      Text("Cajero: ${v['vendedor_nombre'] ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
                    ],
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text("\$${(v['total_filtrado'] as num).toStringAsFixed(2)}", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: isCancelada ? Colors.red : Colors.black87)),
                      if (isCancelada) const Text("CANCELADA", style: TextStyle(fontSize: 10, color: Colors.red, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => DetalleVentaScreen(ventaId: v['id'])));
                  },
                );
              },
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
        title: const Text("Corte de Caja Detallado"),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarDatos,
          )
        ],
      ),
      body: Column(
        children: [
          // FILTRO DE FECHA
          Container(
            color: Theme.of(context).appBarTheme.backgroundColor ?? const Color(0xFF1E3A8A),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text("Día"),
                      selected: modoVista == 'dia',
                      onSelected: (val) {
                        if (val) {
                          setState(() => modoVista = 'dia');
                          _cargarDatos();
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text("Mes"),
                      selected: modoVista == 'mes',
                      onSelected: (val) {
                        if (val) {
                          setState(() => modoVista = 'mes');
                          _cargarDatos();
                        }
                      },
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: _seleccionarFecha,
                  icon: const Icon(Icons.calendar_today, color: Colors.white),
                  label: Text(
                    modoVista == 'dia' ? DateFormat('dd MMM yyyy').format(fechaSeleccionada) : DateFormat('MMM yyyy').format(fechaSeleccionada),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                )
              ],
            ),
          ),
          
          Expanded(
            child: cargando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _cargarDatos,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryCard(),
                      const SizedBox(height: 16),
                      _buildTagsFilter(),
                      const SizedBox(height: 16),
                      
                      // BREAKDOWNS
                      LayoutBuilder(
                        builder: (context, constraints) {
                          if (constraints.maxWidth < 600) {
                            return Column(
                              children: [
                                _buildBreakdownList("Por Cajero", cajerosTotales, cajerosVentas, Icons.person),
                                const SizedBox(height: 16),
                                _buildBreakdownList("Por Etiqueta", etiquetasTotales, etiquetasCantidades, Icons.label_important),
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: _buildBreakdownList("Por Cajero", cajerosTotales, cajerosVentas, Icons.person)),
                                const SizedBox(width: 16),
                                Expanded(child: _buildBreakdownList("Por Etiqueta", etiquetasTotales, etiquetasCantidades, Icons.label_important)),
                              ],
                            );
                          }
                        }
                      ),
                      const SizedBox(height: 16),
                      
                      _buildSalesList(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
          ),
        ],
      ),
    );
  }
}
