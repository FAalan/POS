const Variantes = require('../models/variantes.model');

exports.getByProducto = (req, res) => {
    const { producto_id } = req.params;

    Variantes.getByProducto(producto_id, (err, rows) => {
        if (err) return res.status(500).json(err);
        res.json(rows);
    });
};

exports.create = (req, res) => {
    Variantes.create(req.body, (err, variante) => {
        if (err) return res.status(500).json(err);
        res.json(variante);
    });
};

exports.update = (req, res) => {
    const { id } = req.params;

    Variantes.update(id, req.body, (err) => {
        if (err) return res.status(500).json(err);
        res.json({ mensaje: "Variante actualizada" });
    });
};

exports.delete = (req, res) => {
    const { id } = req.params;

    Variantes.delete(id, (err) => {
        if (err) return res.status(500).json(err);
        res.json({ mensaje: "Variante eliminada" });
    });
};