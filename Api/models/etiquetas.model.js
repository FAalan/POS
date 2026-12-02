const db = require('../database/db');

const Etiquetas = {

    getAll: (callback) => {
        db.all(`SELECT * FROM etiquetas`, callback);
    },

    create: (nombre, callback) => {
        db.run(
            `INSERT INTO etiquetas (nombre) VALUES (?)`,
            [nombre],
            function (err) {
                callback(err, { id: this.lastID, nombre });
            }
        );
    },

    asignarAProducto: (producto_id, etiqueta_id, callback) => {
        db.run(
            `INSERT OR IGNORE INTO producto_etiquetas (producto_id, etiqueta_id)
             VALUES (?, ?)`,
            [producto_id, etiqueta_id],
            callback
        );
    },

    getByProducto: (producto_id, callback) => {
        db.all(
            `
            SELECT e.*
            FROM etiquetas e
            JOIN producto_etiquetas pe ON e.id = pe.etiqueta_id
            WHERE pe.producto_id = ?
            `,
            [producto_id],
            callback
        );
    }

};

module.exports = Etiquetas;