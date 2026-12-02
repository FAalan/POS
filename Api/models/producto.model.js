const db = require('../database/db');

const Producto = {

    

getAll: (callback) => {
    db.all(`
        SELECT p.*, GROUP_CONCAT(e.nombre) as etiquetas
        FROM productos p
        LEFT JOIN producto_etiquetas pe ON pe.producto_id = p.id
        LEFT JOIN etiquetas e ON e.id = pe.etiqueta_id
        GROUP BY p.id
    `, callback);
},

getByBarcode: (codigo, callback) => {
    db.get(`
        SELECT p.*, GROUP_CONCAT(e.nombre) as etiquetas
        FROM productos p
        LEFT JOIN producto_etiquetas pe ON pe.producto_id = p.id
        LEFT JOIN etiquetas e ON e.id = pe.etiqueta_id
        WHERE p.codigo_barras = ?
        GROUP BY p.id
    `,
        [codigo],
        callback
    );
},



create: (producto, callback) => {

const {
nombre,
codigo_barras,
descripcion,
precio_compra,
precio_venta,
precio_mayoreo,
stock,
activo,
imagen
} = producto;

const sql = `
INSERT INTO productos
(nombre, codigo_barras, descripcion, precio_compra, precio_venta, precio_mayoreo, stock, activo, imagen)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
`;

db.run(
sql,
[
nombre,
codigo_barras,
descripcion,
precio_compra,
precio_venta,
precio_mayoreo,
stock,
activo ?? 1,
imagen
],
function(err){

callback(err,{
id:this.lastID,
...producto
});

});

},

update: (id, producto, callback) => {

const {
nombre,
descripcion,
precio_compra,
precio_venta,
precio_mayoreo,
stock,
activo,
imagen
} = producto;

db.run(`
UPDATE productos
SET
nombre=?,
descripcion=?,
precio_compra=?,
precio_venta=?,
precio_mayoreo=?,
stock=?,
activo=?,
imagen=?
WHERE id=?
`,
[
nombre,
descripcion,
precio_compra,
precio_venta,
precio_mayoreo,
stock,
activo,
imagen,
id
],
callback);

}


}

Producto.buscar = (texto, callback) => {

db.all(
`
SELECT p.*, GROUP_CONCAT(e.nombre) as etiquetas
FROM productos p
LEFT JOIN producto_etiquetas pe ON pe.producto_id = p.id
LEFT JOIN etiquetas e ON e.id = pe.etiqueta_id
WHERE
p.nombre LIKE ?
OR p.codigo_barras = ?
OR e.nombre LIKE ?
GROUP BY p.id
`,
[`%${texto}%`, texto, `%${texto}%`],
(err, rows) => {

callback(err, rows);

});

};

module.exports = Producto;