import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'agregar_usuario_screen.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  List<dynamic> usuarios = [];
  bool cargando = true;

  @override
  void initState() {
    super.initState();
    cargarUsuarios();
  }

  Future<void> cargarUsuarios() async {
    setState(() => cargando = true);
    try {
      final res = await ApiService.obtenerUsuarios();
      setState(() {
        usuarios = res;
        cargando = false;
      });
    } catch (e) {
      if(mounted){
        setState(() => cargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestión de Usuarios"),
      ),
      body: cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: usuarios.length,
              itemBuilder: (context, index) {
                final u = usuarios[index];
                return ListTile(
                  leading: CircleAvatar(
                    child: Icon(u['rol'] == 'admin' ? Icons.admin_panel_settings : Icons.person),
                  ),
                  title: Text(u['usuario'] ?? ''),
                  subtitle: Text("Rol: ${u['rol'] ?? 'Sin rol'}"),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AgregarUsuarioScreen()),
          );
          cargarUsuarios(); // Recargar tras volver
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
