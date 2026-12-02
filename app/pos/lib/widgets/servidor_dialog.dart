import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/store_config.dart';

/// Diálogo para indicar la dirección del servidor (la PC donde corre la API).
Future<void> mostrarDialogoServidor(BuildContext context) async {
  final controller = TextEditingController(text: ApiService.baseUrl);
  String? estado;
  bool probando = false;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text("Servidor"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              kIsWeb
                  ? "En versión web se usa siempre localhost:3000."
                  : "Escribe la IP de la PC donde corre el POS (misma red Wi-Fi). Ejemplo: 192.168.1.14",
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: "Dirección", hintText: "192.168.1.14:3000"),
            ),
            if (estado != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(estado!, style: TextStyle(color: estado!.startsWith('✔') ? Colors.green[700] : Colors.red)),
              ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
          TextButton(
            onPressed: probando
                ? null
                : () async {
                    setState(() { probando = true; estado = "Probando..."; });
                    final ok = await ApiService.probarServidor(controller.text);
                    setState(() {
                      probando = false;
                      estado = ok ? "✔ Conexión exitosa" : "✖ No se pudo conectar";
                    });
                  },
            child: const Text("Probar"),
          ),
          ElevatedButton(
            onPressed: () async {
              await ApiService.guardarServidor(controller.text);
              await StoreConfig.instance.init(); // recarga nombre y logo desde el nuevo servidor
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text("Guardar"),
          ),
        ],
      ),
    ),
  );
}
