const db = require('../database/db');

exports.obtenerDescuentos = (req, res) => {
    db.all("SELECT * FROM descuentos", [], (err, rows) => {
        if (err) return res.status(500).json(err);
        res.json(rows);
    });
};

exports.obtenerDescuentosActivosHoy = (req, res) => {
    // Obtenemos los descuentos y filtramos en javascript por el dia (0 es Domingo, 1 Lunes... 6 Sabado)
    const todayIndex = new Date().getDay();
    let todayString = '';
    switch (todayIndex) {
        case 0: todayString = 'Domingo'; break;
        case 1: todayString = 'Lunes'; break;
        case 2: todayString = 'Martes'; break;
        case 3: todayString = 'Miércoles'; break;
        case 4: todayString = 'Jueves'; break;
        case 5: todayString = 'Viernes'; break;
        case 6: todayString = 'Sábado'; break;
    }

    db.all("SELECT * FROM descuentos WHERE activo = 1", [], (err, rows) => {
        if (err) return res.status(500).json(err);
        const activosHoy = rows.filter(r => r.dias.includes(todayString));
        res.json(activosHoy);
    });
};

exports.crearDescuento = (req, res) => {
    const { nombre, porcentaje, aplica_a, dias, activo, tipo, compra_x, paga_y, aplica_a_tipo } = req.body;
    db.run(
        "INSERT INTO descuentos (nombre, porcentaje, aplica_a, dias, activo, tipo, compra_x, paga_y, aplica_a_tipo) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [
            nombre,
            porcentaje || 0,
            aplica_a,
            dias,
            activo ? 1 : 0,
            tipo || 'porcentaje',
            compra_x || 0,
            paga_y || 0,
            aplica_a_tipo || 'productos'
        ],
        function (err) {
            if (err) return res.status(500).json(err);
            res.json({ id: this.lastID, mensaje: "Descuento creado con éxito" });
        }
    );
};

exports.eliminarDescuento = (req, res) => {
    const { id } = req.params;
    db.run("DELETE FROM descuentos WHERE id = ?", [id], function (err) {
        if (err) return res.status(500).json(err);
        res.json({ mensaje: "Descuento eliminado" });
    });
};

exports.toggleActivo = (req, res) => {
    const { id } = req.params;
    const { activo } = req.body;
    db.run("UPDATE descuentos SET activo = ? WHERE id = ?", [activo ? 1 : 0, id], function (err) {
        if (err) return res.status(500).json(err);
        res.json({ mensaje: "Estado del descuento actualizado" });
    });
};
