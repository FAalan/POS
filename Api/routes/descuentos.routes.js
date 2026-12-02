const express = require('express');
const router = express.Router();
const controller = require('../controllers/descuentos.controller');

router.get('/', controller.obtenerDescuentos);
router.get('/activos', controller.obtenerDescuentosActivosHoy);
router.post('/', controller.crearDescuento);
router.delete('/:id', controller.eliminarDescuento);
router.put('/:id/toggle', controller.toggleActivo);

module.exports = router;
