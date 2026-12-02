const db = require('../database/db');
const bcrypt = require('bcrypt');

exports.login = (req, res) => {

    const { usuario, password } = req.body;

    db.get(
        `SELECT * FROM usuarios WHERE usuario=?`,
        [usuario],
        async (err, row) => {

            if (err) return res.status(500).json(err);

            if (!row) {
                return res.status(401).json({
                    mensaje: "Usuario incorrecto"
                });
            }

            const valido = await bcrypt.compare(password, row.password);

            if (!valido) {
                return res.status(401).json({
                    mensaje: "Contraseña incorrecta"
                });
            }

            res.json({
                id: row.id,
                usuario: row.usuario,
                rol: row.rol
            });

        });

};


exports.crearUsuario = async (req, res) => {

    const { usuario, password, rol } = req.body;

    try {

        const hash = await bcrypt.hash(password, 10);

        db.run(
            `INSERT INTO usuarios (usuario, password, rol)
VALUES (?, ?, ?)`,
            [usuario, hash, rol],
            function (err) {

                if (err) {
                    return res.status(500).json(err);
                }

                res.json({
                    mensaje: "Usuario creado correctamente",
                    id: this.lastID
                });

            });

    } catch (error) {

        res.status(500).json({
            mensaje: "Error al crear usuario",
            error: error.message
        });

    }

};

exports.obtenerUsuarios = (req, res) => {
    db.all(`SELECT id, usuario, rol FROM usuarios`, [], (err, rows) => {
        if (err) {
            return res.status(500).json(err);
        }
        res.json(rows);
    });
};