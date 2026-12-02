exports.productosMasVendidos = (req,res)=>{

db.all(`
SELECT 
p.nombre,
SUM(dv.cantidad) as vendidos
FROM detalle_venta dv
JOIN productos p
ON p.id = dv.producto_id
GROUP BY p.id
ORDER BY vendidos DESC
LIMIT 10
`,(err,rows)=>{

if(err) return res.status(500).json(err);

res.json(rows);

});

};