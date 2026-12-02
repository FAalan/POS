import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';
import '../models/producto.dart';
import '../screens/scanner_screen.dart';
import '../widgets/visualizar_imagen_dialog.dart'; 

class AgregarProductoScreen extends StatefulWidget {
  final Producto? producto;

  const AgregarProductoScreen({super.key, this.producto});

  @override
  State<AgregarProductoScreen> createState() => _AgregarProductoScreenState();
}

class _AgregarProductoScreenState extends State<AgregarProductoScreen> {

  final nombreController = TextEditingController();
  final codigoController = TextEditingController();
  final descripcionController = TextEditingController();
  final precioCompraController = TextEditingController();
  final precioVentaController = TextEditingController();
  final precioMayoreoController = TextEditingController();
  final stockController = TextEditingController();

  List<String> etiquetas = [];
  List<Map<String, dynamic>> variantes = [];
  List<String> etiquetasGuardadas = [];

  XFile? _imagenSeleccionada;
  Uint8List? _imagenBytes;
  String? _imagenUrlExistente;

  final etiquetaController = TextEditingController();

  bool cargando = false;
  bool usaVariantes = false;

  @override
  void initState() {
    super.initState();
    cargarEtiquetasGuardadas();

    if (widget.producto != null) {
      cargarProductoCompleto();
    }
  }

  Future<void> cargarEtiquetasGuardadas() async {
    final etiquetasApi = await ApiService.obtenerEtiquetas();
    if (mounted) {
      setState(() {
        etiquetasGuardadas = etiquetasApi;
      });
    }
  }

  Future<void> guardarEtiquetaLocal(String tag) async {
    if (!etiquetasGuardadas.contains(tag)) {
      etiquetasGuardadas.add(tag);
      if (mounted) setState(() {});
    }
  }

  Future<void> cargarProductoCompleto() async {

    final data = await ApiService.obtenerProductoCompleto(widget.producto!.id);

    setState(() {

      nombreController.text = data["nombre"];
      codigoController.text = data["codigo_barras"] ?? "";
      descripcionController.text = data["descripcion"] ?? "";

      precioCompraController.text =
          data["precio_compra"].toString();

      precioVentaController.text =
          data["precio_venta"].toString();

      precioMayoreoController.text =
          data["precio_mayoreo"].toString();

      stockController.text =
          data["stock"].toString();

      etiquetas = List<String>.from(data["etiquetas"]);
      variantes = List<Map<String, dynamic>>.from(data["variantes"]);

      usaVariantes = variantes.isNotEmpty;
      _imagenUrlExistente = data["imagen"];

    });

  }

  void agregarEtiqueta() {
    final tag = etiquetaController.text.trim();
    if (tag.isEmpty) return;

    if (!etiquetas.contains(tag)) {
      setState(() {
        etiquetas.add(tag);
      });
      guardarEtiquetaLocal(tag);
    }
    etiquetaController.clear();
  }

  void agregarEtiquetaDesdeSugerencia(String tag) {
    if (!etiquetas.contains(tag)) {
      setState(() {
        etiquetas.add(tag);
      });
    }
  }

  void mostrarDialogoVariante({Map<String, dynamic>? varianteActual, int? index}) {

    showDialog(
      context: context,
      builder: (context) {

        final nombreCtrl = TextEditingController(text: varianteActual?['nombre']?.toString() ?? '');
        final valorCtrl = TextEditingController(text: varianteActual?['valor']?.toString() ?? '');
        final precioCtrl = TextEditingController(text: varianteActual != null ? varianteActual['precio'].toString() : '');
        final precioCompraCtrl = TextEditingController(text: varianteActual != null ? (varianteActual['precio_compra'] ?? '').toString() : '');
        final stockCtrl = TextEditingController(text: varianteActual != null ? varianteActual['stock'].toString() : '');

        return AlertDialog(
          title: Text(varianteActual == null ? "Agregar Variante" : "Editar Variante"),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: "Tipo (Color, Tamaño)"),
                ),
                TextField(
                  controller: valorCtrl,
                  decoration: const InputDecoration(labelText: "Valor (Rojo, XL)"),
                ),
                TextField(
                  controller: precioCtrl,
                  decoration: const InputDecoration(labelText: "Precio de Venta"),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: precioCompraCtrl, // Para no romper si ya habia algo pero lo definiremos antes
                  decoration: const InputDecoration(labelText: "Precio de Compra"),
                  keyboardType: TextInputType.number,
                ),
                TextField(
                  controller: stockCtrl,
                  decoration: const InputDecoration(labelText: "Stock"),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancelar")
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  final nuevaVariante = {
                    "nombre": nombreCtrl.text,
                    "valor": valorCtrl.text,
                    "precio": double.tryParse(precioCtrl.text) ?? 0,
                    "precio_compra": double.tryParse(precioCompraCtrl.text) ?? 0,
                    "stock": int.tryParse(stockCtrl.text) ?? 0,
                  };
                  if (index != null) {
                    variantes[index] = nuevaVariante;
                  } else {
                    variantes.add(nuevaVariante);
                  }
                });
                Navigator.pop(context);
              },
              child: const Text("Guardar"),
            )
          ],
        );
      },
    );
  }

  Widget buildChips() {
    return Wrap(
      spacing: 8,
      children: etiquetas.map((e) {
        return Chip(
          label: Text(e),
          deleteIcon: const Icon(Icons.close),
          onDeleted: () {
            setState(() {
              etiquetas.remove(e);
            });
          },
        );
      }).toList(),
    );
  }

  Widget buildVariantes() {
    return Column(
      children: variantes.asMap().entries.map((entry) {
        int index = entry.key;
        var v = entry.value;
        return Card(
          child: ListTile(
            title: Text("${v['nombre']} - ${v['valor']}"),
            subtitle: Text("Precio: \$${v['precio']} | Compra: \$${v['precio_compra'] ?? 0} | Stock: ${v['stock']}"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => mostrarDialogoVariante(varianteActual: v, index: index),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      variantes.removeAt(index);
                    });
                  },
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _imagenSeleccionada = pickedFile;
          _imagenBytes = bytes;
        });
      }
    } catch (e) {
      debugPrint("Error al seleccionar imagen: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error al abrir cámara/galería: $e")),
      );
    }
  }

  Future<void> _seleccionarImagen() async {
    if (_imagenBytes != null || _imagenUrlExistente != null) {
      _mostrarOpcionesImagen();
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text("Galería"),
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Cámara"),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ],
          ),
        );
      },
    );

    if (source != null) {
      _pickImage(source);
    }
  }

  void _mostrarOpcionesImagen() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  nombreController.text.isNotEmpty ? nombreController.text : "Opciones de Imagen",
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.fullscreen, color: Colors.blue),
                title: const Text("Ver imagen completa"),
                onTap: () {
                  Navigator.pop(context);
                  _verImagenCompleta();
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.teal),
                title: const Text("Cambiar desde Galería"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.orange),
                title: const Text("Tomar foto con Cámara"),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text("Eliminar imagen", style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _imagenSeleccionada = null;
                    _imagenBytes = null;
                    _imagenUrlExistente = null;
                  });
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _verImagenCompleta() {
    String? fullUrl;
    if (_imagenUrlExistente != null) {
      fullUrl = "${ApiService.baseUrl}$_imagenUrlExistente";
    }
    mostrarImagenGrande(
      context,
      imageUrl: fullUrl,
      imageBytes: _imagenBytes,
      nombre: nombreController.text.isNotEmpty ? nombreController.text : "Producto",
    );
  }

  Widget _buildDeleteButton() {
    return Positioned(
      top: 10,
      right: 10,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _imagenSeleccionada = null;
            _imagenBytes = null;
            _imagenUrlExistente = null;
          });
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.delete_outline,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildEditIcon() {
    return Positioned(
      bottom: 10,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.camera_alt_outlined,
          color: Colors.white,
          size: 18,
        ),
      ),
    );
  }

  Future<void> guardar() async {

    final nombre = nombreController.text;
    final codigo = codigoController.text;
    final descripcion = descripcionController.text;

    final precioCompra =
        usaVariantes ? 0.0 : (double.tryParse(precioCompraController.text) ?? 0.0);

    final precioVenta =
        usaVariantes ? 0.0 : (double.tryParse(precioVentaController.text) ?? 0.0);

    final precioMayoreo =
        usaVariantes ? 0.0 : (double.tryParse(precioMayoreoController.text) ?? 0.0);

    final stock =
        usaVariantes ? 0 : int.tryParse(stockController.text) ?? 0;

    if (codigo.isNotEmpty) {
      setState(() => cargando = true);
      final existe = await ApiService.buscarPorCodigo(codigo);
      setState(() => cargando = false);
      if (existe != null && (widget.producto == null || existe.id != widget.producto!.id)) {
        bool? confirmar = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Código duplicado"),
            content: Text("El código de barras '$codigo' ya está asignado al producto '${existe.nombre}'.\n\n¿Estás seguro de que quieres guardarlo con este mismo código?"),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
              ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text("Continuar")),
            ],
          )
        );
        if (confirmar != true) return;
      }
    }

    setState(() => cargando = true);

    String? base64Image;
    if (_imagenBytes != null) {
      base64Image = 'data:image/png;base64,${base64Encode(_imagenBytes!)}';
    } else if (_imagenUrlExistente != null) {
      base64Image = _imagenUrlExistente;
    }

    bool ok;

    if (widget.producto == null) {

      ok = await ApiService.crearProductoCompleto(
        nombre,
        codigo,
        descripcion,
        precioCompra,
        precioVenta,
        precioMayoreo,
        stock,
        etiquetas,
        variantes,
        base64Image
      );

    } else {

      ok = await ApiService.actualizarProducto(
        widget.producto!.id,
        nombre,
        descripcion,
        precioCompra,
        precioVenta,
        precioMayoreo,
        stock,
        etiquetas,
        variantes,
        base64Image
      );

    }

    setState(() => cargando = false);

    if (ok) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              widget.producto == null
                  ? "Producto creado"
                  : "Producto actualizado"
          ),
        ),
      );

      Navigator.pop(context);

    } else {

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error al guardar"))
      );

    }

  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      appBar: AppBar(
        title: Text(
          widget.producto == null
              ? "Nuevo Producto"
              : "Editar Producto"
        ),
        actions: [
          if (widget.producto != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Eliminar Producto',
              onPressed: () async {
                bool? confirmar = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Eliminar Producto"),
                    content: const Text("¿Estás seguro de que quieres eliminar este producto? Esta acción no se puede deshacer."),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text("Eliminar", style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                
                if (confirmar == true) {
                  setState(() => cargando = true);
                  final ok = await ApiService.eliminarProducto(widget.producto!.id);
                  if (ok) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Producto eliminado")));
                    Navigator.pop(context); // Volver a la pantalla de productos
                  } else {
                    setState(() => cargando = false);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Error al eliminar producto")));
                  }
                }
              },
            )
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text(
              "Imagen del producto",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Center(
              child: GestureDetector(
                onTap: _seleccionarImagen,
                child: Container(
                  width: double.infinity,
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.3),
                      style: BorderStyle.solid,
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _imagenBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(_imagenBytes!, fit: BoxFit.cover),
                              _buildDeleteButton(),
                              _buildEditIcon(),
                            ],
                          )
                        : _imagenUrlExistente != null
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.network(
                                    "${ApiService.baseUrl}$_imagenUrlExistente",
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                          size: 50,
                                          color: Colors.grey,
                                        ),
                                      );
                                    },
                                  ),
                                  _buildDeleteButton(),
                                  _buildEditIcon(),
                                ],
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 48,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "Presiona para agregar una imagen",
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Cámara o galería",
                                    style: TextStyle(
                                      color: Colors.grey[400],
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 25),

            const Text(
              "Información básica",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            TextField(
              controller: nombreController,
              decoration: const InputDecoration(labelText: "Nombre"),
            ),

            // NUEVO CÓDIGO CON BOTÓN DE ESCÁNER:
TextField(
  controller: codigoController,
  decoration: InputDecoration(
    labelText: "Código de barras",
    // Agregamos botones para escáner y generar aleatorio
    suffixIcon: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.autorenew),
          tooltip: 'Generar código aleatorio',
          onPressed: () {
            setState(() {
              codigoController.text = DateTime.now().millisecondsSinceEpoch.toString();
            });
          },
        ),
        IconButton(
          icon: const Icon(Icons.qr_code_scanner),
          tooltip: 'Escanear código',
          onPressed: () async {
            // Navegamos a la pantalla del escáner y esperamos el resultado
            final resultado = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ScannerScreen(),
              ),
            );

            // Si regresó un código (no canceló), actualizamos el TextField
            if (resultado != null && resultado is String) {
              setState(() {
                codigoController.text = resultado;
              });
            }
          },
        ),
      ],
    ),
  ),
),

            TextField(
              controller: descripcionController,
              decoration: const InputDecoration(labelText: "Descripción"),
            ),

            const SizedBox(height: 10),

            SwitchListTile(
              title: const Text("Este producto tiene variantes"),
              value: usaVariantes,
              onChanged: (value) {
                setState(() {
                  usaVariantes = value;
                });
              },
            ),

            if (!usaVariantes) ...[

              TextField(
                controller: precioCompraController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Precio de compra"),
              ),

              TextField(
                controller: precioVentaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Precio de venta"),
              ),

              TextField(
                controller: precioMayoreoController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Precio de mayoreo"),
              ),

              TextField(
                controller: stockController,
                decoration: const InputDecoration(labelText: "Stock"),
              ),
            ],

            const SizedBox(height: 25),

            const Text(
              "Etiquetas",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: etiquetaController,
                    decoration: const InputDecoration(labelText: "Nueva etiqueta"),
                    onSubmitted: (_) => agregarEtiqueta(),
                  ),
                ),
                IconButton(
                    onPressed: agregarEtiqueta,
                    icon: const Icon(Icons.add)
                )
              ],
            ),
            
            const SizedBox(height: 10),
            
            if (etiquetasGuardadas.where((e) => !etiquetas.contains(e)).isNotEmpty) ...[
              const Text("Etiquetas sugeridas (toca para agregar):", style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 5),
              Wrap(
                spacing: 8,
                children: etiquetasGuardadas.where((e) => !etiquetas.contains(e)).map((e) {
                  return ActionChip(
                    label: Text(e, style: const TextStyle(fontSize: 12)),
                    onPressed: () => agregarEtiquetaDesdeSugerencia(e),
                    backgroundColor: Colors.grey.withOpacity(0.1),
                    side: BorderSide.none,
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
            ],

            buildChips(),

            const SizedBox(height: 25),

            if (usaVariantes) ...[

              const Text(
                "Variantes",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              buildVariantes(),

              const SizedBox(height: 10),

              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                onPressed: () => mostrarDialogoVariante(),
                label: const Text("Agregar Variante"),
              ),

            ],

            const SizedBox(height: 30),

            cargando
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(15)
                      ),
                      onPressed: guardar,
                      child: const Text("GUARDAR PRODUCTO"),
                    ),
                  )

          ],
        ),
      ),
    );
  }
}