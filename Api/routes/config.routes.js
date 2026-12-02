const express = require('express');
const router = express.Router();
const configController = require('../controllers/config.controller');

router.get('/:clave', configController.obtenerConfiguracion);
router.post('/', configController.guardarConfiguracion);

module.exports = router;
