const db = require('../database/db');
const Producto = require('../models/producto.model');
const { saveBase64Image } = require('../utils/imageHelper');

exports.crearProductoCompleto = (req, res) => {

  const { 
    nombre,
    codigo_barras,
    descripcion,
    precio_compra,
    precio_venta,
    precio_mayoreo,
    stock,
    activo,
    etiquetas,
    variantes,
    imagen
  } = req.body;

  const imagenUrl = saveBase64Image(imagen);

  db.serialize(() => {

    db.run("BEGIN TRANSACTION");

    db.run(
      `INSERT INTO productos
      (nombre, codigo_barras, descripcion, precio_compra, precio_venta, precio_mayoreo, stock, activo, imagen)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        nombre,
        codigo_barras,
        descripcion,
        precio_compra,
        precio_venta,
        precio_mayoreo,
        stock,
        activo ?? 1,
        imagenUrl
      ],
      function (err) {

        if (err) {
          db.run("ROLLBACK");
          return res.status(500).json(err);
        }

        const producto_id = this.lastID;

        // ETIQUETAS
        if (etiquetas && etiquetas.length > 0) {

          etiquetas.forEach((nombreEtiqueta) => {

            db.run(
              `INSERT OR IGNORE INTO etiquetas (nombre) VALUES (?)`,
              [nombreEtiqueta],
              function () {

                db.get(
                  `SELECT id FROM etiquetas WHERE nombre=?`,
                  [nombreEtiqueta],
                  (err, row) => {

                    if (row) {
                      db.run(
                        `INSERT INTO producto_etiquetas (producto_id, etiqueta_id)
                         VALUES (?, ?)`,
                        [producto_id, row.id]
                      );
                    }

                  }
                );

              }
            );

          });

        }

        // VARIANTES
        if (variantes && variantes.length > 0) {

          variantes.forEach((v) => {

            db.run(
              `INSERT INTO variantes (producto_id, nombre, valor, precio, precio_compra, stock)
               VALUES (?, ?, ?, ?, ?, ?)`,
              [
                producto_id,
                v.nombre,
                v.valor,
                v.precio,
                v.precio_compra || 0,
                v.stock
              ]
            );

          });

        }

        db.run("COMMIT");

        res.json({
          mensaje: "Producto completo guardado",
          producto_id
        });

      }
    );

  });

};

exports.getProductoCompleto = (req,res)=>{

  const id = req.params.id;

  db.get(
    `SELECT * FROM productos WHERE id=?`,
    [id],
    (err,producto)=>{

      if(err) return res.status(500).json(err);

      db.all(
        `SELECT e.nombre
         FROM etiquetas e
         JOIN producto_etiquetas pe ON pe.etiqueta_id = e.id
         WHERE pe.producto_id=?`,
        [id],
        (err,etiquetas)=>{

          db.all(
            `SELECT * FROM variantes WHERE producto_id=?`,
            [id],
            (err,variantes)=>{

              res.json({
                ...producto,
                etiquetas: etiquetas.map(e=>e.nombre),
                variantes
              });

            }
          );

        }
      );

    }
  );

};

exports.getProductos = (req,res)=>{

  Producto.getAll((err,data)=>{
  
  if(err) return res.status(500).json(err);
  
  res.json(data);
  
  });
  
  };
  
  exports.getProductoBarcode = (req,res)=>{
  
  const codigo = req.params.codigo;
  
  Producto.getByBarcode(codigo,(err,data)=>{
  
  if(err) return res.status(500).json(err);
  
  res.json(data);
  
  });
  
  };
  
  exports.createProducto = (req,res)=>{
  
  if (req.body.imagen) {
    req.body.imagen = saveBase64Image(req.body.imagen);
  }

  Producto.create(req.body,(err,data)=>{
  
  if(err) return res.status(400).json(err);
  
  res.json(data);
  
  });
  
  };
  
exports.updateProducto = (req, res) => {

  const id = req.params.id;

  const {
    nombre,
    descripcion,
    precio_compra,
    precio_venta,
    precio_mayoreo,
    stock,
    etiquetas,
    variantes,
    imagen
  } = req.body;

  const imagenUrl = saveBase64Image(imagen);

  db.serialize(() => {

    db.run("BEGIN TRANSACTION");

    // actualizar producto
    db.run(
      `UPDATE productos
       SET nombre=?, descripcion=?, precio_compra=?, precio_venta=?, precio_mayoreo=?, stock=?, imagen=?
       WHERE id=?`,
      [
        nombre,
        descripcion,
        precio_compra,
        precio_venta,
        precio_mayoreo,
        stock,
        imagenUrl,
        id
      ],
      function(err){

        if(err){
          db.run("ROLLBACK");
          return res.status(500).json(err);
        }

        // eliminar etiquetas anteriores
        db.run(
          `DELETE FROM producto_etiquetas WHERE producto_id=?`,
          [id]
        );

        // insertar etiquetas nuevas
        if(etiquetas && etiquetas.length > 0){

          etiquetas.forEach((nombreEtiqueta)=>{

            db.run(
              `INSERT OR IGNORE INTO etiquetas (nombre) VALUES (?)`,
              [nombreEtiqueta],
              function(){

                db.get(
                  `SELECT id FROM etiquetas WHERE nombre=?`,
                  [nombreEtiqueta],
                  (err,row)=>{

                    if(row){

                      db.run(
                        `INSERT INTO producto_etiquetas (producto_id, etiqueta_id)
                         VALUES (?,?)`,
                        [id,row.id]
                      );

                    }

                  }
                );

              }
            );

          });

        }

        // eliminar variantes anteriores
        db.run(
          `DELETE FROM variantes WHERE producto_id=?`,
          [id]
        );

        // insertar nuevas variantes
        if(variantes && variantes.length > 0){

          variantes.forEach((v)=>{

            db.run(
              `INSERT INTO variantes
               (producto_id,nombre,valor,precio,precio_compra,stock)
               VALUES (?,?,?,?,?,?)`,
              [
                id,
                v.nombre,
                v.valor,
                v.precio,
                v.precio_compra || 0,
                v.stock
              ]
            );

          });

        }

        db.run("COMMIT");

        res.json({
          mensaje:"Producto actualizado correctamente"
        });

      }

    );

  });

};
  
  exports.buscarProductos = (req, res) => {
  
    const q = req.query.q;
  
    if (!q) {
      return res.json([]);
    }
  
    Producto.buscar(q, (err, data) => {
  
      if (err) return res.status(500).json(err);
  
      res.json(data);
  
    });
  
  };

  exports.eliminarProducto = (req, res) => {
    const { id } = req.params;
    
    db.run("BEGIN TRANSACTION");
    
    db.run("DELETE FROM producto_etiquetas WHERE producto_id = ?", [id]);
    db.run("DELETE FROM variantes WHERE producto_id = ?", [id]);
    db.run("DELETE FROM productos WHERE id = ?", [id], function(err) {
      if (err) {
        db.run("ROLLBACK");
        return res.status(500).json(err);
      }
      db.run("COMMIT");
      res.json({ mensaje: "Producto eliminado correctamente" });
    });
  };