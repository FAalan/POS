const db = require('../database/db');

exports.crearVenta = (req, res) => {

  const { items, total, usuario_id, metodo_pago, pago_con, cambio } = req.body;

  db.serialize(() => {

    db.run("BEGIN TRANSACTION");

    db.run(
      `INSERT INTO ventas (total, usuario_id, metodo_pago, pago_con, cambio) VALUES (?, ?, ?, ?, ?)`,
      [total, usuario_id, metodo_pago || 'efectivo', pago_con || 0, cambio || 0],
      function (err) {

        if (err) {
          db.run("ROLLBACK");
          return res.status(500).json(err);
        }

        const venta_id = this.lastID;

        items.forEach((item) => {

          db.run(
            `INSERT INTO detalle_venta
             (venta_id, producto_id, variante_id, cantidad, precio, descuento, nombre_descuento)
             VALUES (?,?,?,?,?,?,?)`,
            [
              venta_id,
              item.producto_id,
              item.variante_id,
              item.cantidad,
              item.precio,
              item.descuento || 0,
              item.nombre_descuento || null
            ]
          );

          // descontar stock
          if (item.variante_id) {
            db.run(
              `UPDATE variantes
               SET stock = stock - ?
               WHERE id=?`,
              [item.cantidad, item.variante_id]
            );
          } else {
            db.run(
              `UPDATE productos
               SET stock = stock - ?
               WHERE id=?`,
              [item.cantidad, item.producto_id]
            );
          }

        });

        db.run("COMMIT");

        res.json({
          mensaje: "Venta guardada",
          venta_id
        });

      }
    );

  });

};

exports.getVentas = (req, res) => {

  db.all(`
    SELECT 
      v.id, 
      strftime('%Y-%m-%dT%H:%M:%SZ', v.fecha) as fecha, 
      v.total, 
      v.usuario_id, 
      v.cancelada, 
      v.estado, 
      v.usuario_cancelo_id, 
      v.metodo_pago,
      v.pago_con,
      v.cambio,
      u.usuario as vendedor_nombre, 
      u2.usuario as cancelador_nombre
    FROM ventas v
    LEFT JOIN usuarios u ON u.id = v.usuario_id
    LEFT JOIN usuarios u2 ON u2.id = v.usuario_cancelo_id
    ORDER BY v.fecha DESC
  `, (err, rows) => {

    if (err) return res.status(500).json(err);

    res.json(rows);

  });

};

exports.getDetalleVenta = (req, res) => {

  const { id } = req.params;

  db.all(`
    SELECT
      d.*,
      p.nombre,
      strftime('%Y-%m-%dT%H:%M:%SZ', v.fecha) as fecha,
      v.estado,
      v.metodo_pago,
      v.pago_con,
      v.cambio,
      var.nombre as variante_nombre,
      var.valor as variante_valor,
      u.usuario as vendedor_nombre,
      u2.usuario as cancelador_nombre
    FROM detalle_venta d
    LEFT JOIN productos p ON p.id = d.producto_id
    LEFT JOIN ventas v ON v.id = d.venta_id
    LEFT JOIN variantes var ON var.id = d.variante_id
    LEFT JOIN usuarios u ON u.id = v.usuario_id
    LEFT JOIN usuarios u2 ON u2.id = v.usuario_cancelo_id
    WHERE d.venta_id = ?
  `,
    [id],
    (err, rows) => {

      if (err) return res.status(500).json(err);

      res.json(rows);

    });

};

exports.cancelarVenta = (req, res) => {
  const { id } = req.params;
  const { usuario_cancelo_id } = req.body;

  db.serialize(() => {
    db.run("BEGIN TRANSACTION");

    db.get("SELECT estado FROM ventas WHERE id = ?", [id], (err, row) => {
      if (err) {
        db.run("ROLLBACK");
        return res.status(500).json(err);
      }
      if (!row || row.estado === 'cancelada') {
        db.run("ROLLBACK");
        return res.status(400).json({ mensaje: "La venta no existe o ya está cancelada" });
      }

      db.run("UPDATE ventas SET estado = 'cancelada', usuario_cancelo_id = ? WHERE id = ?", [usuario_cancelo_id, id], function (err) {
        if (err) { db.run("ROLLBACK"); return res.status(500).json(err); }

        db.all("SELECT * FROM detalle_venta WHERE venta_id = ?", [id], (err, items) => {
          if (err) { db.run("ROLLBACK"); return res.status(500).json(err); }

          items.forEach(item => {
            if (item.variante_id) {
              db.run("UPDATE variantes SET stock = stock + ? WHERE id = ?", [item.cantidad, item.variante_id]);
            } else {
              db.run("UPDATE productos SET stock = stock + ? WHERE id = ?", [item.cantidad, item.producto_id]);
            }
          });
          db.run("COMMIT", () => res.json({ mensaje: "Venta cancelada y stock devuelto" }));
        });
      });
    });
  });
};