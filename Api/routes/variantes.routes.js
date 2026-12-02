const express = require('express');
const router = express.Router();
const controller = require('../controllers/variantes.controller');

router.get('/producto/:producto_id', controller.getByProducto);
router.post('/', controller.create);
router.put('/:id', controller.update);
router.delete('/:id', controller.delete);

module.exports = router;