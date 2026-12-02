const db = require('../database/db');

exports.resumen = (req,res)=>{
  const fecha = req.query.fecha || 'now'; // 'now' o formato 'YYYY-MM-DD'

  db.get(`
  SELECT 
    COUNT(DISTINCT v.id) as total_ventas,
    SUM(v.total) as total_dinero,
    SUM(
      dv.cantidad * (
        (dv.precio * (1 - COALESCE(dv.descuento, 0) / 100)) - 
        COALESCE(NULLIF(var.precio_compra, 0), p.precio_compra, 0)
      )
    ) as total_ganancia
  FROM ventas v
  JOIN detalle_venta dv ON v.id = dv.venta_id
  JOIN productos p ON dv.producto_id = p.id
  LEFT JOIN variantes var ON dv.variante_id = var.id
  WHERE (
    ('${fecha}' = 'now' AND DATE(v.fecha, 'localtime') = DATE('now', 'localtime'))
    OR 
    ('${fecha}' != 'now' AND DATE(v.fecha, 'localtime') = '${fecha}')
  )
  AND v.cancelada = 0
  `,(err,row)=>{
    if(err) return res.status(500).json(err);
    res.json({
      total_ventas: row.total_ventas || 0,
      total_dinero: row.total_dinero || 0,
      total_ganancia: row.total_ganancia || 0
    });
  });
};

exports.productosMasVendidos = (req,res)=>{
  db.all(`
  SELECT p.nombre,
  SUM(dv.cantidad) as vendidos
  FROM detalle_venta dv
  JOIN productos p ON p.id=dv.producto_id
  JOIN ventas v ON v.id = dv.venta_id
  WHERE v.cancelada = 0
  GROUP BY p.id
  ORDER BY vendidos DESC
  LIMIT 10
  `,(err,rows)=>{
    if(err) return res.status(500).json(err);
    res.json(rows);
  });
};

exports.inventarioBajo = (req,res)=>{
  db.all(`
  SELECT id, nombre, stock
  FROM productos
  WHERE stock <= 10 AND activo = 1
  ORDER BY stock ASC
  LIMIT 15
  `,(err,rows)=>{
    if(err) return res.status(500).json(err);
    res.json(rows);
  });
};

exports.ventasYGanancias = (req,res)=>{
  const dias = parseInt(req.query.dias) || 7;
  
  db.all(`
  SELECT 
    DATE(v.fecha, 'localtime') as fecha,
    SUM(v.total) as ventas,
    SUM(
      dv.cantidad * (
        (dv.precio * (1 - COALESCE(dv.descuento, 0) / 100)) - 
        COALESCE(NULLIF(var.precio_compra, 0), p.precio_compra, 0)
      )
    ) as ganancias
  FROM ventas v
  JOIN detalle_venta dv ON v.id = dv.venta_id
  JOIN productos p ON dv.producto_id = p.id
  LEFT JOIN variantes var ON dv.variante_id = var.id
  WHERE DATE(v.fecha, 'localtime') >= DATE('now', '-${dias} days', 'localtime')
  AND v.cancelada = 0
  GROUP BY DATE(v.fecha, 'localtime')
  ORDER BY fecha ASC
  `,(err,rows)=>{
    if(err) return res.status(500).json(err);
    res.json(rows);
  });
};

exports.ventasYGananciasMensuales = (req,res)=>{
  const meses = parseInt(req.query.meses) || 6;
  
  db.all(`
  SELECT 
    STRFTIME('%Y-%m', v.fecha, 'localtime') as mes,
    SUM(v.total) as ventas,
    SUM(
      dv.cantidad * (
        (dv.precio * (1 - COALESCE(dv.descuento, 0) / 100)) - 
        COALESCE(NULLIF(var.precio_compra, 0), p.precio_compra, 0)
      )
    ) as ganancias
  FROM ventas v
  JOIN detalle_venta dv ON v.id = dv.venta_id
  JOIN productos p ON dv.producto_id = p.id
  LEFT JOIN variantes var ON dv.variante_id = var.id
  WHERE DATE(v.fecha, 'localtime') >= DATE('now', '-${meses} months', 'start of month', 'localtime')
  AND v.cancelada = 0
  GROUP BY STRFTIME('%Y-%m', v.fecha, 'localtime')
  ORDER BY mes ASC
  `,(err,rows)=>{
    if(err) return res.status(500).json(err);
    res.json(rows);
  });
};

exports.reporteDetallado = (req, res) => {
  let fecha = req.query.fecha;
  if (!fecha || fecha === 'now') {
    fecha = new Date().toISOString().split('T')[0];
  }
  
  const isMonth = fecha.length === 7;
  const dateSql = isMonth ? "STRFTIME('%Y-%m', v.fecha, 'localtime')" : "DATE(v.fecha, 'localtime')";

  const salesQuery = `
    SELECT 
      v.id, 
      strftime('%Y-%m-%dT%H:%M:%SZ', v.fecha) as fecha, 
      v.total, 
      v.usuario_id, 
      v.estado, 
      v.metodo_pago,
      v.pago_con,
      v.cambio,
      u.usuario as vendedor_nombre
    FROM ventas v
    LEFT JOIN usuarios u ON u.id = v.usuario_id
    WHERE ${dateSql} = ?
    ORDER BY v.fecha DESC
  `;

  const itemsQuery = `
    SELECT 
      dv.venta_id,
      dv.producto_id,
      dv.cantidad,
      dv.precio,
      dv.descuento,
      p.nombre as producto_nombre,
      GROUP_CONCAT(e.nombre) as etiquetas
    FROM detalle_venta dv
    JOIN productos p ON dv.producto_id = p.id
    JOIN ventas v ON dv.venta_id = v.id
    LEFT JOIN producto_etiquetas pe ON pe.producto_id = p.id
    LEFT JOIN etiquetas e ON e.id = pe.etiqueta_id
    WHERE ${dateSql} = ?
    GROUP BY dv.id
  `;

  db.all(salesQuery, [fecha], (err, sales) => {
    if (err) return res.status(500).json({ error: err.message });

    db.all(itemsQuery, [fecha], (err, items) => {
      if (err) return res.status(500).json({ error: err.message });

      const itemsBySale = {};
      items.forEach(item => {
        if (!itemsBySale[item.venta_id]) {
          itemsBySale[item.venta_id] = [];
        }
        const tagsList = item.etiquetas ? item.etiquetas.split(',') : [];
        itemsBySale[item.venta_id].push({
          producto_id: item.producto_id,
          producto_nombre: item.producto_nombre,
          cantidad: item.cantidad,
          precio: item.precio,
          descuento: item.descuento,
          etiquetas: tagsList
        });
      });

      const result = sales.map(sale => {
        return {
          ...sale,
          items: itemsBySale[sale.id] || []
        };
      });

      res.json(result);
    });
  });
};