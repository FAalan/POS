import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'reporte_corte_screen.dart';

class EstadisticasScreen extends StatefulWidget {
  const EstadisticasScreen({super.key});

  @override
  State<EstadisticasScreen> createState() => _EstadisticasScreenState();
}

class _EstadisticasScreenState extends State<EstadisticasScreen> {
  bool cargando = true;

  Map<String, dynamic> resumen = {};
  List<dynamic> masVendidos = [];
  List<dynamic> inventarioBajo = [];
  List<dynamic> ventasGrafica = [];

  // Filtros
  DateTime fechaSeleccionada = DateTime.now();
  String tipoGrafica = 'dias'; // 'dias' o 'meses'

  @override
  void initState() {
    super.initState();
    cargarDatos();
  }

  Future<void> cargarDatos() async {
    setState(() => cargando = true);

    String fechaStr = DateFormat('yyyy-MM-dd').format(fechaSeleccionada);
    
    // Si la fecha seleccionada es hoy, usamos 'now' para optimizar, o la enviamos igual
    final isHoy = fechaSeleccionada.year == DateTime.now().year && 
                  fechaSeleccionada.month == DateTime.now().month && 
                  fechaSeleccionada.day == DateTime.now().day;
                  
    final res = await ApiService.obtenerResumen(fecha: isHoy ? 'now' : fechaStr);
    final resVendidos = await ApiService.obtenerProductosMasVendidos();
    final resBajo = await ApiService.obtenerInventarioBajo();
    
    final resGrafica = tipoGrafica == 'dias' 
        ? await ApiService.obtenerVentasYGanancias(dias: 7)
        : await ApiService.obtenerVentasYGananciasMensuales(meses: 6);

    if (mounted) {
      setState(() {
        resumen = res;
        masVendidos = resVendidos;
        inventarioBajo = resBajo;
        ventasGrafica = resGrafica;
        cargando = false;
      });
    }
  }

  Future<void> seleccionarFecha(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != fechaSeleccionada) {
      setState(() {
        fechaSeleccionada = picked;
      });
      cargarDatos();
    }
  }

  Widget _buildKpiCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildChart() {
    if (ventasGrafica.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(24.0),
        child: Text("No hay suficientes datos para la gráfica"),
      ));
    }

    double maxY = 0;
    List<BarChartGroupData> barGroups = [];
    
    for (int i = 0; i < ventasGrafica.length; i++) {
      double ventas = (ventasGrafica[i]['ventas'] as num).toDouble();
      double ganancias = (ventasGrafica[i]['ganancias'] as num).toDouble();
      
      if (ventas > maxY) maxY = ventas;

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(toY: ventas, color: Colors.blue, width: 12, borderRadius: BorderRadius.circular(4)),
            BarChartRodData(toY: ganancias, color: Colors.green, width: 12, borderRadius: BorderRadius.circular(4)),
          ],
        )
      );
    }

    return Container(
      height: 300,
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
                  Icon(Icons.bar_chart, color: Colors.blueGrey),
                  SizedBox(width: 8),
                  Text("Ventas vs Ganancias", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              DropdownButton<String>(
                value: tipoGrafica,
                items: const [
                  DropdownMenuItem(value: 'dias', child: Text("Últimos 7 días")),
                  DropdownMenuItem(value: 'meses', child: Text("Por Meses")),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      tipoGrafica = val;
                    });
                    cargarDatos();
                  }
                },
              )
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: BarChart(
              BarChartData(
                maxY: maxY * 1.2,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        int index = value.toInt();
                        if (index < 0 || index >= ventasGrafica.length) return const Text("");
                        
                        String label = '';
                        if (tipoGrafica == 'dias') {
                          String fechaRaw = ventasGrafica[index]['fecha'];
                          DateTime date = DateTime.parse(fechaRaw);
                          label = DateFormat('dd/MM').format(date);
                        } else {
                          String mesRaw = ventasGrafica[index]['mes']; // YYYY-MM
                          DateTime date = DateTime.parse('$mesRaw-01');
                          label = DateFormat('MMM yy', 'es').format(date); // ej. 'May 26'
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(label, style: const TextStyle(fontSize: 10)),
                        );
                      },
                      reservedSize: 30,
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: maxY > 0 ? (maxY / 4) : 10),
                barGroups: barGroups,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(width: 12, height: 12, color: Colors.blue),
              const SizedBox(width: 4),
              const Text("Ventas", style: TextStyle(fontSize: 12)),
              const SizedBox(width: 16),
              Container(width: 12, height: 12, color: Colors.green),
              const SizedBox(width: 4),
              const Text("Ganancias", style: TextStyle(fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildListSection(String title, IconData icon, Color color, List items, Widget Function(dynamic) itemBuilder) {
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
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
          ),
          const Divider(height: 1),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(child: Text("No hay datos disponibles")),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) => itemBuilder(items[index]),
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
        title: const Text("Dashboard de Estadísticas", style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Corte de Caja / Reporte Detallado',
            icon: const Icon(Icons.point_of_sale),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ReporteCorteScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              cargarDatos();
            },
          )
        ],
      ),
      body: cargando 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: cargarDatos,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16.0),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  bool isMobile = constraints.maxWidth < 600;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // SELECCIÓN DE FECHA
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Resumen Diario", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          TextButton.icon(
                            onPressed: () => seleccionarFecha(context),
                            icon: const Icon(Icons.calendar_month),
                            label: Text(DateFormat('dd MMM yyyy', 'es').format(fechaSeleccionada)),
                            style: TextButton.styleFrom(backgroundColor: Colors.blue.withOpacity(0.1)),
                          )
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // KPI CARDS RESPONSIVE
                      if (isMobile)
                        Column(
                          children: [
                            _buildKpiCard("Ventas (${DateFormat('dd/MM').format(fechaSeleccionada)})", resumen['total_ventas'].toString(), Icons.receipt_long, Colors.blue),
                            const SizedBox(height: 12),
                            _buildKpiCard("Ingresos", "\$${(resumen['total_dinero'] as num).toStringAsFixed(2)}", Icons.monetization_on, Colors.green),
                            const SizedBox(height: 12),
                            _buildKpiCard("Ganancia Neta", "\$${(resumen['total_ganancia'] as num).toStringAsFixed(2)}", Icons.trending_up, Colors.orange),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(child: _buildKpiCard("Ventas (${DateFormat('dd/MM').format(fechaSeleccionada)})", resumen['total_ventas'].toString(), Icons.receipt_long, Colors.blue)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildKpiCard("Ingresos", "\$${(resumen['total_dinero'] as num).toStringAsFixed(2)}", Icons.monetization_on, Colors.green)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildKpiCard("Ganancia Neta", "\$${(resumen['total_ganancia'] as num).toStringAsFixed(2)}", Icons.trending_up, Colors.orange)),
                          ],
                        ),
                      
                      const SizedBox(height: 24),

                      // GRÁFICO
                      _buildChart(),
                      const SizedBox(height: 24),

                      // LISTAS RESPONSIVE
                      if (isMobile)
                        Column(
                          children: [
                            _buildListSection(
                              "Top 10 Más Vendidos", 
                              Icons.star, 
                              Colors.amber, 
                              masVendidos, 
                              (item) => ListTile(
                                leading: const CircleAvatar(backgroundColor: Colors.amberAccent, child: Icon(Icons.inventory_2, color: Colors.white, size: 18)),
                                title: Text(item['nombre'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                trailing: Text("${item['vendidos']} uds", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                              )
                            ),
                            const SizedBox(height: 24),
                            _buildListSection(
                              "Alerta: Inventario Bajo", 
                              Icons.warning_amber_rounded, 
                              Colors.red, 
                              inventarioBajo, 
                              (item) => ListTile(
                                leading: const CircleAvatar(backgroundColor: Colors.redAccent, child: Icon(Icons.error_outline, color: Colors.white, size: 18)),
                                title: Text(item['nombre'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                  child: Text("Quedan ${item['stock']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 12)),
                                ),
                              )
                            ),
                          ],
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildListSection(
                                "Top 10 Más Vendidos", 
                                Icons.star, 
                                Colors.amber, 
                                masVendidos, 
                                (item) => ListTile(
                                  leading: const CircleAvatar(backgroundColor: Colors.amberAccent, child: Icon(Icons.inventory_2, color: Colors.white, size: 18)),
                                  title: Text(item['nombre'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  trailing: Text("${item['vendidos']} uds", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                                )
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildListSection(
                                "Alerta: Inventario Bajo", 
                                Icons.warning_amber_rounded, 
                                Colors.red, 
                                inventarioBajo, 
                                (item) => ListTile(
                                  leading: const CircleAvatar(backgroundColor: Colors.redAccent, child: Icon(Icons.error_outline, color: Colors.white, size: 18)),
                                  title: Text(item['nombre'], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                    child: Text("Quedan ${item['stock']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 12)),
                                  ),
                                )
                              ),
                            ),
                          ],
                        )

                    ],
                  );
                }
              ),
            ),
          ),
    );
  }
}
