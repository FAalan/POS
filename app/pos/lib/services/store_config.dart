import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:palette_generator/palette_generator.dart';
import 'api_service.dart';

class StoreConfig extends ChangeNotifier {
  static final StoreConfig instance = StoreConfig._internal();
  StoreConfig._internal();

  String _nombre = "Plaza San Antonio";
  String? _logoBase64;
  bool _usarColorLogo = false;
  Color? _colorLogo;
  Color? _colorSecundario;
  Color? _colorFondo;

  String get nombre => _nombre;
  String? get logoBase64 => _logoBase64;
  bool get usarColorLogo => _usarColorLogo;
  Color? get colorLogo => _colorLogo;
  Color? get colorSecundario => _colorSecundario;
  Color? get colorFondo => _colorFondo;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    // Carga inicial rápida desde caché
    _nombre = prefs.getString('store_nombre') ?? "Plaza San Antonio";
    _logoBase64 = prefs.getString('store_logo_base64');
    _usarColorLogo = prefs.getBool('store_usar_color_logo') ?? false;
    
    if (_logoBase64 != null && _usarColorLogo) {
      _extraerColorLogo(_logoBase64!);
    }
    notifyListeners();

    // Actualización asíncrona desde la API
    try {
      final apiNombre = await ApiService.obtenerConfiguracion("nombre_tienda");
      final apiLogo = await ApiService.obtenerConfiguracion("logo_base64");
      final apiUsarColor = await ApiService.obtenerConfiguracion("usar_color_logo");
      
      bool changed = false;
      if (apiNombre != null && apiNombre.isNotEmpty && apiNombre != _nombre) {
        _nombre = apiNombre;
        await prefs.setString('store_nombre', apiNombre);
        changed = true;
      }

      if (apiUsarColor != null) {
        bool newValue = apiUsarColor == "true";
        if (newValue != _usarColorLogo) {
          _usarColorLogo = newValue;
          await prefs.setBool('store_usar_color_logo', newValue);
          changed = true;
        }
      }

      if (apiLogo != _logoBase64) {
        _logoBase64 = apiLogo;
        if (apiLogo != null && apiLogo.isNotEmpty) {
          await prefs.setString('store_logo_base64', apiLogo);
        } else {
          await prefs.remove('store_logo_base64');
        }
        changed = true;
      }
      
      if (changed) {
        if (_logoBase64 != null && _usarColorLogo) {
          await _extraerColorLogo(_logoBase64!);
        } else if (!_usarColorLogo) {
           _colorLogo = null;
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error al cargar la configuración de la tienda desde la API: \$e");
    }
  }

  Future<void> updateConfig({required String nombre, String? logoBase64, bool? usarColorLogo}) async {
    _nombre = nombre.isNotEmpty ? nombre : "Plaza San Antonio";
    _logoBase64 = logoBase64;
    if (usarColorLogo != null) _usarColorLogo = usarColorLogo;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_nombre', _nombre);
    await prefs.setBool('store_usar_color_logo', _usarColorLogo);

    if (logoBase64 != null && logoBase64.isNotEmpty) {
      await prefs.setString('store_logo_base64', logoBase64);
    } else {
      await prefs.remove('store_logo_base64');
      _colorLogo = null;
    }
    
    if (!_usarColorLogo) {
      _colorLogo = null;
    } else if (_logoBase64 != null && _logoBase64!.isNotEmpty) {
      await _extraerColorLogo(_logoBase64!);
    }

    notifyListeners();
  }

  Future<void> _extraerColorLogo(String base64String) async {
    try {
      String cleanBase64 = base64String;
      if (base64String.contains(',')) {
        cleanBase64 = base64String.split(',')[1];
      }
      final bytes = base64Decode(cleanBase64);
      final imageProvider = MemoryImage(bytes);
      final paletteGenerator = await PaletteGenerator.fromImageProvider(imageProvider);
      
      _colorLogo = paletteGenerator.vibrantColor?.color ?? 
                   paletteGenerator.dominantColor?.color ?? 
                   paletteGenerator.lightVibrantColor?.color;
                   
      // Extraer más colores para distribuir en la página inteligentemente
      var colors = paletteGenerator.colors.toList();
      _colorSecundario = paletteGenerator.darkVibrantColor?.color ?? 
                         (colors.length > 1 ? colors[1] : paletteGenerator.mutedColor?.color);
                         
      _colorFondo = paletteGenerator.lightMutedColor?.color?.withOpacity(0.2) ?? 
                    paletteGenerator.lightVibrantColor?.color?.withOpacity(0.1);
      
      notifyListeners();
    } catch (e) {
      debugPrint("Error extrayendo color del logo: \$e");
    }
  }
}
