exports.corteCaja = (req,res)=>{

db.get(`
SELECT
COUNT(*) as total_ventas,
SUM(total) as total_dinero
FROM ventas
WHERE cancelada = 0
AND DATE(fecha, 'localtime') = DATE('now', 'localtime')
`,(err,row)=>{

if(err) return res.status(500).json(err);

res.json(row);

});

};