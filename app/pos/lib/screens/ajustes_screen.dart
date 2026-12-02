import 'package:flutter/material.dart';
import '../widgets/servidor_dialog.dart';
import 'impresora_screen.dart';
import 'descuentos_screen.dart';
import 'usuarios_screen.dart';
import 'configuracion_tienda_screen.dart';
import '../models/usuario_actual.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';

class AjustesScreen extends StatelessWidget {
  const AjustesScreen({super.key});

  Widget _opcion(BuildContext context, IconData icono, String titulo, String subtitulo, Widget destino) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
          leading: Icon(icono, size: 40, color: const Color(0xFF222222)),
          title: Text(titulo, style: const TextStyle(fontSize: 16)),
          subtitle: Text(subtitulo, style: const TextStyle(color: Color(0xFF555555))),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => destino)),
        ),
        const Divider(height: 1, thickness: 1, color: Color(0xFFBDBDBD)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("Ajustes")),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Text("Configuración", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFBDBDBD)),
          _opcion(context, Icons.print, "Impresora Térmica", "Conectar o cambiar impresora", const ImpresoraScreen()),
          if (UsuarioActual.isAdmin) ...[
            _opcion(context, Icons.storefront, "Configuración de tienda", "Nombre de la tienda y logo para tickets", const ConfiguracionTiendaScreen()),
            _opcion(context, Icons.groups, "Gestión de Usuarios", "Administrar cuentas y roles", const UsuariosScreen()),
            _opcion(context, Icons.local_offer, "Descuentos Programados", "Crear y administrar descuentos", const DescuentosScreen()),
          ],
          Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                leading: const Icon(Icons.wifi, size: 40, color: Color(0xFF222222)),
                title: const Text("Servidor", style: TextStyle(fontSize: 16)),
                subtitle: const Text("Dirección de la PC donde corre el POS", style: TextStyle(color: Color(0xFF555555))),
                onTap: () => mostrarDialogoServidor(context),
              ),
              const Divider(height: 1, thickness: 1, color: Color(0xFFBDBDBD)),
            ],
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            leading: const Icon(Icons.logout, size: 40, color: Color(0xFFF22A0A)),
            title: const Text("Cerrar Sesión", style: TextStyle(color: Color(0xFFF22A0A), fontWeight: FontWeight.bold)),
            onTap: () async {
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('usuario_actual');
              UsuarioActual.usuario = null;
              if (context.mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
