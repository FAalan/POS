import 'package:flutter/material.dart';
import '../widgets/servidor_dialog.dart';
import '../services/api_service.dart';
import '../models/usuario_actual.dart';
import '../services/store_config.dart';
import 'ventas_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final usuarioController = TextEditingController();
  final passController = TextEditingController();

  bool cargando = false;

  void login() async {
    setState(() {
      cargando = true;
    });

    try {
      // Agregamos un timeout de 7 segundos para no esperar indefinidamente en caso de mala conexión
      final user = await ApiService.login(
        usuarioController.text,
        passController.text,
      ).timeout(const Duration(seconds: 7));

      setState(() {
        cargando = false;
      });

      if (user != null) {
        UsuarioActual.usuario = user;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('usuario_actual', jsonEncode(user));

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const VentasScreen()),
        );
      } else {
        if(mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Usuario o contraseña incorrectos"),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        cargando = false;
      });
      
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error de conexión: No se pudo conectar con el servidor. Verifica tu conexión de red o si la API está encendida."),
            backgroundColor: Colors.orangeAccent,
            duration: Duration(seconds: 5),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: AnimatedBuilder(
              animation: StoreConfig.instance,
              builder: (context, child) {
                final logoBase64 = StoreConfig.instance.logoBase64;
                final storeNombre = StoreConfig.instance.nombre;

                return Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo Image/Icon
                    logoBase64 != null && logoBase64.isNotEmpty
                        ? SizedBox(
                            width: 260,
                            height: 120,
                            child: Image.memory(
                              base64Decode(logoBase64.contains(',') ? logoBase64.split(',')[1] : logoBase64),
                              fit: BoxFit.contain,
                            ),
                          )
                        : Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.1),
                            ),
                            child: const Icon(
                              Icons.point_of_sale_rounded,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                    const SizedBox(height: 24),
                    // Title
                    Text(
                      storeNombre,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Inicia sesión para continuar",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white.withOpacity(0.8),
                      ),
                    ),
                    const SizedBox(height: 48),
                    child!,
                  ],
                );
              },
              child: Card(
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      TextField(
                        controller: usuarioController,
                        decoration: const InputDecoration(
                          labelText: "Usuario",
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        controller: passController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: "Contraseña",
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: cargando
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                onPressed: login,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: const Text(
                                  "INGRESAR",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => mostrarDialogoServidor(context),
                        icon: const Icon(Icons.wifi, size: 18),
                        label: const Text("Configurar servidor"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
