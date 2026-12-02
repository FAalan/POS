import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/printer_service.dart';

class ImpresoraScreen extends StatefulWidget {
  const ImpresoraScreen({super.key});

  @override
  State<ImpresoraScreen> createState() => _ImpresoraScreenState();
}

class _ImpresoraScreenState extends State<ImpresoraScreen> {
  List<BluetoothDevice> dispositivos = [];
  bool cargando = true;
  String? direccionConectada;
  
  String tipoImpresora = "bluetooth"; // "bluetooth", "lan" o "usb"
  final TextEditingController _ipController = TextEditingController();

  @override
  void initState() {
    super.initState();
    iniciar();
  }

  Future<void> iniciar() async {
    await cargarConfiguracion();
    await cargarDispositivos();
  }

  Future<void> cargarDispositivos() async {
    try {
      dispositivos = await PrinterService.obtenerDispositivos();
    } catch (e) {
      debugPrint("Error obteniendo dispositivos BT: $e");
    }
    setState(() => cargando = false);
  }

  Future<void> cargarConfiguracion() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      tipoImpresora = prefs.getString("printer_type") ?? "bluetooth";
      direccionConectada = prefs.getString("printer_address");
      _ipController.text = prefs.getString("printer_ip") ?? "192.168.1.100";
    });

    if (tipoImpresora == "bluetooth" && direccionConectada != null) {
      try {
        await PrinterService.reconectar(direccionConectada!);
      } catch (e) {
        debugPrint("No se pudo reconectar al BT: $e");
      }
    }
  }

  Future<void> cambiarTipo(String tipo) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("printer_type", tipo);
    setState(() => tipoImpresora = tipo);
  }

  Future<void> guardarIP() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("printer_ip", _ipController.text);
    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("IP de impresora guardada")),
      );
    }
  }

  // MÉTODO UNIVERSAL DE PRUEBA
  Future<void> imprimirPrueba() async {
    try {
      await PrinterService.imprimirTicket(
        items: [
          {
            "nombre": "Producto de Prueba", 
            "cantidad": 1, 
            "precio": 15.50,
            "variante_nombre": "Tipo",
            "variante_valor": tipoImpresora.toUpperCase() // Muestra qué tipo se usó
          }
        ],
        total: 15.50,
        ventaId: 999,
        metodoPago: "Efectivo",
        pagoCon: 20.0,
        cambio: 4.5,
        fecha: DateTime.now().toString().split('.')[0],
      );
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impresión enviada correctamente"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Configuración de Impresora")),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // --- SELECCIÓN DE MODO ---
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SegmentedButton<String>(
                      // AÑADIDO: Segmento USB
                      segments: const [
                        ButtonSegment(value: 'bluetooth', label: Text('BT'), icon: Icon(Icons.bluetooth)),
                        ButtonSegment(value: 'usb', label: Text('USB'), icon: Icon(Icons.usb)),
                        ButtonSegment(value: 'lan', label: Text('LAN'), icon: Icon(Icons.lan)),
                      ],
                      selected: {tipoImpresora},
                      onSelectionChanged: (Set<String> nuevaSeleccion) {
                        cambiarTipo(nuevaSeleccion.first);
                      },
                    ),
                  ),

                  // --- SECCIÓN USB (NUEVA) ---
                  if (tipoImpresora == "usb") ...[
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(Icons.usb, size: 60, color: Colors.blue),
                          const SizedBox(height: 10),
                          const Text(
                            "Conecta la impresora al puerto de tu dispositivo usando un adaptador OTG.",
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          ElevatedButton.icon(
                            icon: const Icon(Icons.print),
                            label: const Text("Imprimir Prueba USB"),
                            onPressed: imprimirPrueba,
                          ),
                        ],
                      ),
                    ),
                  ],

                  // --- SECCIÓN LAN ---
                  if (tipoImpresora == "lan") ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              TextField(
                                controller: _ipController,
                                decoration: const InputDecoration(
                                  labelText: "Dirección IP de la Impresora",
                                  hintText: "Ej: 192.168.1.100",
                                  prefixIcon: Icon(Icons.settings_ethernet),
                                ),
                                keyboardType: TextInputType.number,
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: guardarIP,
                                child: const Text("Guardar IP"),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.network_check),
                                label: const Text("Probar Conexión LAN"),
                                onPressed: imprimirPrueba, // Usa el nuevo método
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],

                  // --- SECCIÓN BLUETOOTH ---
                  if (tipoImpresora == "bluetooth") ...[
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.print),
                        label: const Text("Imprimir prueba BT"),
                        onPressed: imprimirPrueba, // Usa el nuevo método
                      ),
                    ),
                    const Divider(),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: dispositivos.length,
                      itemBuilder: (context, index) {
                        final d = dispositivos[index];
                        final conectado = d.address == direccionConectada;
                        return ListTile(
                          leading: Icon(Icons.print, color: conectado ? Colors.green : Colors.grey),
                          title: Text(d.name ?? "Sin nombre"),
                          subtitle: Text(d.address ?? ""),
                          trailing: ElevatedButton(
                            onPressed: () async {
                              if (conectado) {
                                await PrinterService.desconectar();
                                final prefs = await SharedPreferences.getInstance();
                                await prefs.remove("printer_address");
                                setState(() => direccionConectada = null);
                              } else {
                                await PrinterService.conectar(d);
                                final prefs = await SharedPreferences.getInstance();
                                await prefs.setString("printer_address", d.address!);
                                setState(() => direccionConectada = d.address);
                              }
                            },
                            child: Text(conectado ? "Desconectar" : "Conectar"),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}