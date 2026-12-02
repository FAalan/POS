import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  // 1. Creamos una bandera para evitar leer el mismo código varias veces
  bool _yaEscaneado = false; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Escanear código")),
      body: MobileScanner(
        onDetect: (barcodeCapture) {
          // 2. Si ya escaneamos, ignoramos los siguientes fotogramas
          if (_yaEscaneado) return; 

          final barcode = barcodeCapture.barcodes.first;
          final String? codigo = barcode.rawValue;

          if (codigo != null) {
            // 3. Marcamos como escaneado ANTES de hacer el pop
            setState(() {
              _yaEscaneado = true;
            });
            
            Navigator.pop(context, codigo);
          }
        },
      ),
    );
  }
}