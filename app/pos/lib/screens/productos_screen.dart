import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../services/api_service.dart';
import '../widgets/visualizar_imagen_dialog.dart';
import 'agregar_producto_screen.dart';
import 'scanner_screen.dart';

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen>{

  List<Producto> productos = [];
  List<Producto> productosFiltrados = [];
  List<String> todasEtiquetas = ["todas"];
  String etiquetaSeleccionada = "todas";

  bool cargando = true;

  final TextEditingController buscarController = TextEditingController();

  String filtro = "todos"; // todos | stock | sin_stock | variantes

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  Future<void> cargarProductos() async {

    final data = await ApiService.obtenerProductos();
    final tags = await ApiService.obtenerEtiquetas();

    setState(() {
      productos = data;
      productosFiltrados = data;
      todasEtiquetas = ["todas", ...tags.cast<String>()];
      cargando = false;
    });

  }

 Future<void> aplicarFiltros() async {

  String texto = buscarController.text.toLowerCase();

  List<Producto> lista = [];

  for (var p in productos) {

    final coincideBusqueda =
        p.nombre.toLowerCase().contains(texto) ||
        (p.descripcion ?? "").toLowerCase().contains(texto) ||
        (p.codigoBarras ?? "").toLowerCase().contains(texto);

    if (!coincideBusqueda) continue;

    if (etiquetaSeleccionada != "todas" && !p.etiquetas.contains(etiquetaSeleccionada)) {
      continue;
    }

    // 🔥 obtener variantes
    final variantes = await ApiService.obtenerVariantes(p.id);
    final tieneVariantes = variantes.isNotEmpty;

    // 🔽 FILTROS
    if (filtro == "stock") {

      // solo sin variantes y con stock
      if (!tieneVariantes && p.stock > 0) {
        lista.add(p);
      }

    } else if (filtro == "sin_stock") {

      // 🔥 ahora es "stock bajo"
      if (!tieneVariantes && p.stock <= 5) {
        lista.add(p);
      }

    } else {

      lista.add(p);

    }

  }

  setState(() {
    productosFiltrados = lista;
  });

}

  @override
  Widget build(BuildContext context){

    return Scaffold(

      appBar: AppBar(
        title: const Text("Inventario"),
      ),

      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: (){
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context)=>const AgregarProductoScreen()
            )
          ).then((value){
            cargarProductos();
          });
        },
      ),

      body: cargando
      ? const Center(child: CircularProgressIndicator())
      : Column(
        children: [

          // 🔍 BUSCADOR
          Padding(
            padding: const EdgeInsets.all(10),
            child: TextField(
              controller: buscarController,
              decoration: InputDecoration(
                labelText: "Buscar producto",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.qr_code_scanner, color: Color(0xFF1E3A8A)),
                  tooltip: 'Escanear Código',
                  onPressed: () async {
                    final codigo = await Navigator.push(context, MaterialPageRoute(builder: (context) => const ScannerScreen()));
                    if (codigo != null) {
                      buscarController.text = codigo;
                      aplicarFiltros();
                    }
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value){
                aplicarFiltros();
              },
            ),
          ),

          // 🔽 FILTROS
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [

                filtroChip("todos", "Todos"),
                filtroChip("stock", "Con stock"),
                filtroChip("sin_stock", "Stock bajo"),

              ],
            ),
          ),
          
          if (todasEtiquetas.length > 1) ...[
            const SizedBox(height: 5),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: todasEtiquetas.map((tag) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: ChoiceChip(
                    label: Text(tag == "todas" ? "Todas las Etiquetas" : tag),
                    selected: etiquetaSeleccionada == tag,
                    onSelected: (selected) {
                      setState(() {
                        etiquetaSeleccionada = tag;
                      });
                      aplicarFiltros();
                    },
                  ),
                )).toList(),
              ),
            ),
          ],

          const SizedBox(height: 10),

          // 📦 LISTA
          Expanded(
            child: ListView.builder(
              itemCount: productosFiltrados.length,
              itemBuilder: (context,index){

                final producto = productosFiltrados[index];

                return Card(
                  child: ListTile(
                    leading: GestureDetector(
                      onTap: () {
                        if (producto.imagen != null && producto.imagen!.isNotEmpty) {
                          mostrarImagenGrande(
                            context,
                            imageUrl: "${ApiService.baseUrl}${producto.imagen}",
                            nombre: producto.nombre,
                          );
                        }
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: producto.imagen != null && producto.imagen!.isNotEmpty
                            ? Image.network(
                                "${ApiService.baseUrl}${producto.imagen}",
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: 50,
                                    height: 50,
                                    color: Colors.grey.withOpacity(0.1),
                                    child: const Icon(Icons.broken_image_outlined, size: 24, color: Colors.grey),
                                  );
                                },
                              )
                            : Container(
                                width: 50,
                                height: 50,
                                color: Colors.grey.withOpacity(0.1),
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 24,
                                  color: Theme.of(context).primaryColor.withOpacity(0.6),
                                ),
                              ),
                      ),
                    ),

                    title: Text(producto.nombre),

                    subtitle: FutureBuilder<List<dynamic>>(
                      future: ApiService.obtenerVariantes(producto.id),
                      builder: (context, snapshot) {

                        if (!snapshot.hasData) {
                          return const Text("Cargando...");
                        }

                        final variantes = snapshot.data!;

                        if (variantes.isNotEmpty) {
                          return Text(
                            "Tiene variantes\nDescripción: ${producto.descripcion ?? ''}"
                          );
                        }

                        return Text(
                          "Stock: ${producto.stock}\nDescripción: ${producto.descripcion ?? ''}"
                        );
                      },
                    ),

                    trailing: Text(
                      "\$${producto.precioVenta}"
                    ),

                    onTap: (){
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context)=>AgregarProductoScreen(
                            producto: producto
                          )
                        )
                      ).then((value){
                        cargarProductos();
                      });
                    },

                  ),
                );

              }
            ),
          )

        ],
      ),

    );

  }

  Widget filtroChip(String valor, String label){

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: ChoiceChip(
        label: Text(label),
        selected: filtro == valor,
        onSelected: (selected){
          setState(() {
            filtro = valor;
          });
          aplicarFiltros();
        },
      ),
    );

  }

}