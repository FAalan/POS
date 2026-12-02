const db = require('../database/db');

// Obtener una configuración por clave
const obtenerConfiguracion = (req, res) => {
    const { clave } = req.params;
    
    db.get('SELECT * FROM configuracion WHERE clave = ?', [clave], (err, row) => {
        if (err) {
            return res.status(500).json({ error: err.message });
        }
        if (!row) {
            return res.json({ clave, valor: null }); // Retorna null si no existe
        }
        res.json(row);
    });
};

// Guardar o actualizar una configuración
const guardarConfiguracion = (req, res) => {
    const { clave, valor } = req.body;

    db.run(
        'INSERT INTO configuracion (clave, valor) VALUES (?, ?) ON CONFLICT(clave) DO UPDATE SET valor = excluded.valor',
        [clave, valor],
        function(err) {
            if (err) {
                return res.status(500).json({ error: err.message });
            }
            res.json({ message: "Configuración guardada", clave, valor });
        }
    );
};

module.exports = {
    obtenerConfiguracion,
    guardarConfiguracion
};
