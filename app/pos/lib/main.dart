import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/login_screen.dart';
import 'screens/ventas_screen.dart';
import 'models/usuario_actual.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'package:intl/date_symbol_data_local.dart';
import 'services/store_config.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es', null);
  
  // Inicializar la configuración de la tienda
  await ApiService.cargarServidor();
  await StoreConfig.instance.init();
  
  final prefs = await SharedPreferences.getInstance();
  final userJson = prefs.getString('usuario_actual');
  Widget initialScreen = const LoginScreen();
  
  if (userJson != null) {
    try {
      UsuarioActual.usuario = jsonDecode(userJson);
      initialScreen = const VentasScreen();
    } catch (e) {
      // Fallback a login
    }
  }
  
  runApp(MyApp(initialScreen: initialScreen));
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  final Widget initialScreen;
  const MyApp({super.key, required this.initialScreen});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: StoreConfig.instance,
      builder: (context, child) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: StoreConfig.instance.nombre,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorLogo != null 
                  ? StoreConfig.instance.colorLogo! 
                  : const Color(0xFFF22A0A),
              primary: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorLogo != null 
                  ? StoreConfig.instance.colorLogo! 
                  : const Color(0xFFF22A0A),
              secondary: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorSecundario != null
                  ? StoreConfig.instance.colorSecundario!
                  : const Color(0xFF006EAD),
              background: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorFondo != null
                  ? StoreConfig.instance.colorFondo!
                  : Colors.white,
              surface: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorFondo != null
                  ? StoreConfig.instance.colorFondo!
                  : Colors.white,
            ),
            textTheme: GoogleFonts.openSansTextTheme(
              Theme.of(context).textTheme,
            ).apply(
              bodyColor: const Color(0xFF1F2937),
              displayColor: const Color(0xFF111827),
            ),
            appBarTheme: AppBarTheme(
              backgroundColor: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorLogo != null 
                  ? StoreConfig.instance.colorLogo! 
                  : const Color(0xFFF22A0A),
              foregroundColor: Colors.white,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 52,
              titleTextStyle: GoogleFonts.openSans(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              centerTitle: true,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                elevation: 2,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFF8E3E0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: StoreConfig.instance.usarColorLogo && StoreConfig.instance.colorLogo != null 
                    ? StoreConfig.instance.colorLogo! 
                    : const Color(0xFFF22A0A), 
                  width: 2
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            ),
            cardTheme: CardThemeData(
              elevation: 3,
              shadowColor: Colors.black.withOpacity(0.1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
            ),
          ),
          home: initialScreen,
        );
      },
    );
  }
}

