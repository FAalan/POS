const express = require('express');
const router = express.Router();
const Etiquetas = require('../models/etiquetas.model');

router.get('/', (req, res) => {
    Etiquetas.getAll((err, data) => {
        if (err) return res.status(500).json(err);
        res.json(data.map(d => d.nombre));
    });
});

module.exports = router;
