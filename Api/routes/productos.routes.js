const express = require('express');
const router = express.Router();

const controller = require('../controllers/productos.controller');


router.get('/',controller.getProductos);

router.get('/barcode/:codigo',controller.getProductoBarcode);

router.get('/buscar',controller.buscarProductos);

router.post('/',controller.createProducto);

router.post('/completo', controller.crearProductoCompleto);

router.put('/:id',controller.updateProducto);

router.get('/:id/completo', controller.getProductoCompleto);

router.delete('/:id', controller.eliminarProducto);

module.exports = router;