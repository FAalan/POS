const express = require('express');
const router = express.Router();
const controller = require('../controllers/estadisticas.controller');

router.get('/resumen', controller.resumen);
router.get('/mas-vendidos', controller.productosMasVendidos);
router.get('/inventario-bajo', controller.inventarioBajo);
router.get('/ventas-ganancias', controller.ventasYGanancias);
router.get('/ventas-ganancias-mensuales', controller.ventasYGananciasMensuales);
router.get('/reporte-detallado', controller.reporteDetallado);

module.exports = router;