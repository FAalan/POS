import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AgregarUsuarioScreen extends StatefulWidget {
  const AgregarUsuarioScreen({super.key});

  @override
  State<AgregarUsuarioScreen> createState() => _AgregarUsuarioScreenState();
}

class _AgregarUsuarioScreenState extends State<AgregarUsuarioScreen> {
  final usuarioController = TextEditingController();
  final passwordController = TextEditingController();
  String rolSleccionado = 'empleado';
  bool guardando = false;

  void guardarUsuario() async {
    if (usuarioController.text.isEmpty || passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Completa todos los campos")),
      );
      return;
    }

    setState(() => guardando = true);
    
    try {
      final ok = await ApiService.crearUsuario(
        usuarioController.text,
        passwordController.text,
        rolSleccionado
      );

      if (ok) {
        if(mounted) {
           ScaffoldMessenger.of(context).showSnackBar(
             const SnackBar(content: Text("Usuario creado")),
           );
           Navigator.pop(context);
        }
      } else {
        if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Error al crear usuario")),
          );
        }
      }
    } catch(e) {
      if(mounted) {
         ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text("Error: ${e.toString()}")),
         );
      }
    } finally {
      if(mounted) {
        setState(() => guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Agregar Usuario")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: usuarioController,
              decoration: const InputDecoration(labelText: "Usuario"),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: passwordController,
              decoration: const InputDecoration(labelText: "Contraseña"),
              obscureText: true,
            ),
            const SizedBox(height: 15),
            DropdownButtonFormField<String>(
              value: rolSleccionado,
              decoration: const InputDecoration(labelText: "Rol"),
              items: const [
                DropdownMenuItem(value: 'empleado', child: Text("Empleado")),
                DropdownMenuItem(value: 'admin', child: Text("Administrador")),
              ],
              onChanged: (val) {
                if (val != null) setState(() => rolSleccionado = val);
              },
            ),
            const SizedBox(height: 30),
            guardando
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: guardarUsuario,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text("Guardar Usuario"),
                  )
          ],
        ),
      ),
    );
  }
}
