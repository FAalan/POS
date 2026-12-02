import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'agregar_descuento_screen.dart';

class DescuentosScreen extends StatefulWidget {
  const DescuentosScreen({super.key});

  @override
  State<DescuentosScreen> createState() => _DescuentosScreenState();
}

class _DescuentosScreenState extends State<DescuentosScreen> {
  List<dynamic> descuentos = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    setState(() => cargando = true);
    try {
      final data = await ApiService.obtenerDescuentos();
      setState(() {
        descuentos = data;
        cargando = false;
      });
    } catch (e) {
      if(mounted) setState(() => cargando = false);
    }
  }

  void eliminar(int id) async {
    final conf = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text("Eliminar Descuento"),
      content: const Text("¿Estás seguro de que deseas eliminar este descuento?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text("Eliminar")),
      ],
    ));

    if (conf == true) {
      await ApiService.eliminarDescuento(id);
      cargar();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gestión de Descuentos")),
      body: cargando ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: descuentos.length,
        itemBuilder: (context, i) {
          final d = descuentos[i];
          final activo = d['activo'] == 1;

          String promoLabel = "";
          final tipo = d['tipo']?.toString() ?? 'porcentaje';
          if (tipo == 'porcentaje') {
            promoLabel = "${(d['porcentaje'] as num?)?.toDouble() ?? 0.0}%";
          } else if (tipo == '3x2') {
            promoLabel = "3x2";
          } else if (tipo == '4x2') {
            promoLabel = "4x2";
          } else if (tipo == '2x1_5') {
            promoLabel = "2x1.5 (Segunda al 50%)";
          } else if (tipo == 'personalizado') {
            promoLabel = "Lleva ${d['compra_x']} paga ${d['paga_y']}";
          } else {
            promoLabel = "${d['porcentaje']}%";
          }

          String aplicaALabel = "";
          final aplicaATipo = d['aplica_a_tipo']?.toString() ?? 'productos';
          if (aplicaATipo == 'todos' || d['aplica_a'] == 'todos') {
            aplicaALabel = "Todo el catálogo";
          } else if (aplicaATipo == 'etiquetas') {
            aplicaALabel = "Categorías: ${d['aplica_a']}";
          } else {
            aplicaALabel = "Productos específicos";
          }

          return ListTile(
            leading: Icon(Icons.local_offer, color: activo ? Colors.green : Colors.grey),
            title: Text("${d['nombre']} ($promoLabel)", style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("Días: ${d['dias']}\nAplica a: $aplicaALabel"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: activo,
                  onChanged: (val) async {
                    setState(() {
                      descuentos[i]['activo'] = val ? 1 : 0;
                    });
                    
                    try {
                      final ok = await ApiService.toggleDescuento(d['id'], val);
                      if (!ok && mounted) {
                        setState(() {
                          descuentos[i]['activo'] = val ? 0 : 1;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Error al actualizar estado")),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        setState(() {
                          descuentos[i]['activo'] = val ? 0 : 1;
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Error de conexión")),
                        );
                      }
                    }
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.grey),
                  onPressed: () => eliminar(d['id']),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AgregarDescuentoScreen()));
          cargar();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
