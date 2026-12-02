import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../services/store_config.dart';

class ConfiguracionTiendaScreen extends StatefulWidget {
  const ConfiguracionTiendaScreen({super.key});

  @override
  State<ConfiguracionTiendaScreen> createState() => _ConfiguracionTiendaScreenState();
}

class _ConfiguracionTiendaScreenState extends State<ConfiguracionTiendaScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _domicilioController = TextEditingController();
  String? _logoBase64;
  bool _usarColorLogo = false;
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarConfiguracion();
  }

  Future<void> cargarConfiguracion() async {
    final nombre = await ApiService.obtenerConfiguracion("nombre_tienda");
    final domicilio = await ApiService.obtenerConfiguracion("domicilio_tienda");
    final logo = await ApiService.obtenerConfiguracion("logo_base64");
    final usarColor = await ApiService.obtenerConfiguracion("usar_color_logo");

    if (mounted) {
      setState(() {
        _nombreController.text = nombre ?? "MI NEGOCIO";
        _domicilioController.text = domicilio ?? "";
        _logoBase64 = logo;
        _usarColorLogo = usarColor == "true";
        cargando = false;
      });
    }
  }

  Future<void> seleccionarLogo() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 500, // Limitar tamaño para que el base64 no sea gigante
    );

    if (image != null) {
      final bytes = await image.readAsBytes();
      final base64String = base64Encode(bytes);
      setState(() {
        _logoBase64 = base64String;
      });
    }
  }

  Future<void> guardarCambios() async {
    setState(() => cargando = true);
    
    final nOk = await ApiService.guardarConfiguracion("nombre_tienda", _nombreController.text.trim());
    final dOk = await ApiService.guardarConfiguracion("domicilio_tienda", _domicilioController.text.trim());
    final uOk = await ApiService.guardarConfiguracion("usar_color_logo", _usarColorLogo.toString());
    
    bool lOk = true;
    if (_logoBase64 != null) {
      lOk = await ApiService.guardarConfiguracion("logo_base64", _logoBase64!);
    } else {
      // Si eliminó el logo, mandamos vacío
      lOk = await ApiService.guardarConfiguracion("logo_base64", "");
    }

    if (mounted) {
      setState(() => cargando = false);
      if (nOk && dOk && lOk && uOk) {
        await StoreConfig.instance.updateConfig(
          nombre: _nombreController.text.trim(),
          logoBase64: _logoBase64 != null && _logoBase64!.isNotEmpty ? _logoBase64 : null,
          usarColorLogo: _usarColorLogo,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Configuración guardada correctamente"), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error al guardar la configuración"), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Configuración de Tienda"),
      ),
      body: cargando 
        ? const Center(child: CircularProgressIndicator())
        : Padding(
            padding: const EdgeInsets.all(24.0),
            child: ListView(
              children: [
                const Text("Logo para Ticket (Blanco y Negro)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey[400]!),
                    ),
                    child: _logoBase64 != null && _logoBase64!.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(
                            base64Decode(_logoBase64!),
                            fit: BoxFit.contain,
                          ),
                        )
                      : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.store, size: 64, color: Colors.grey),
                            SizedBox(height: 8),
                            Text("Sin Logo", style: TextStyle(color: Colors.grey)),
                          ],
                        ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.image),
                      label: const Text("Seleccionar Logo"),
                      onPressed: seleccionarLogo,
                    ),
                    const SizedBox(width: 8),
                    if (_logoBase64 != null && _logoBase64!.isNotEmpty)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text("Eliminar", style: TextStyle(color: Colors.red)),
                        onPressed: () => setState(() => _logoBase64 = null),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text("Usar color del logo para la interfaz"),
                  subtitle: const Text("La paleta de la aplicación se adaptará al logo"),
                  value: _usarColorLogo,
                  activeColor: const Color(0xFF1E3A8A),
                  onChanged: (val) {
                    setState(() {
                      _usarColorLogo = val;
                    });
                  },
                ),
                const SizedBox(height: 40),
                const Text("Datos de la Tienda (Para Tickets)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(
                  controller: _nombreController,
                  decoration: const InputDecoration(
                    labelText: "Nombre de la Tienda",
                    hintText: "Ej. MI NEGOCIO",
                    prefixIcon: Icon(Icons.storefront),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _domicilioController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: "Domicilio / Dirección",
                    hintText: "Ej. Av. Principal #123, Centro",
                    prefixIcon: Icon(Icons.location_on),
                  ),
                ),
                const SizedBox(height: 40),
                ElevatedButton.icon(
                  icon: const Icon(Icons.save),
                  label: const Text("Guardar Configuración"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  onPressed: guardarCambios,
                )
              ],
            ),
          ),
    );
  }
}
