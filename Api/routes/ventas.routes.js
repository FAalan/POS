const express = require('express');
const router = express.Router();
const controller = require('../controllers/ventas.controller');

router.post('/', controller.crearVenta);
router.get('/', controller.getVentas);
router.get('/:id', controller.getDetalleVenta);
router.post('/:id/cancelar', controller.cancelarVenta);

module.exports = router;