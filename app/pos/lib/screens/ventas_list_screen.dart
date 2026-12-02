import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import 'detalle_venta_screen.dart';

class VentasListScreen extends StatefulWidget {
  const VentasListScreen({super.key});

  @override
  State<VentasListScreen> createState() => _VentasListScreenState();
}

class _VentasListScreenState extends State<VentasListScreen> {

  List ventas = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarVentas();
  }

  Future<void> cargarVentas() async {

    final data = await ApiService.obtenerVentas();

    setState(() {
      ventas = data;
      cargando = false;
    });

  }

  @override
  Widget build(BuildContext context){

    return Scaffold(

      appBar: AppBar(
        title: const Text("Ventas"),
      ),

      body: cargando
      ? const Center(child: CircularProgressIndicator())
      : ListView.builder(

        itemCount: ventas.length,

        itemBuilder:(context,index){

          final venta = ventas[index];

          final fecha = DateTime.parse(venta['fecha']).toLocal();
          final fechaFormateada =
              DateFormat('dd/MM/yyyy HH:mm').format(fecha);

          return Card(
            elevation: 0,
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: const BorderSide(color: Color(0xFFD0D0D0)),
            ),

            child: ListTile(

              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: Icon(
                Icons.receipt,
                size: 48,
                color: venta['estado'] == 'cancelada' ? const Color(0xFFF22A0A) : Colors.grey[600],
              ),

              title: Text("Venta #${venta['id']}", style: const TextStyle(fontSize: 17)),

              subtitle: Text(
                "Fecha $fechaFormateada\nCajero ${venta['vendedor_nombre'] ?? 'N/A'}\nEstado: ${(venta['estado'] ?? 'completada').toUpperCase()}",
                style: TextStyle(
                  fontSize: 12,
                  height: 1.5,
                  color: venta['estado'] == 'cancelada' ? const Color(0xFFF22A0A) : Colors.black54
                ),
              ),

              trailing: Text("\$${venta['total']}", style: const TextStyle(fontWeight: FontWeight.w600)),

              onTap: (){
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context)=>DetalleVentaScreen(
                      ventaId: venta['id']
                    )
                  )
                );
              },

            ),

          );

        }

      )

    );

  }

}