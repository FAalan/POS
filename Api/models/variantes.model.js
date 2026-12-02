const db = require('../database/db');

const Variantes = {

    getByProducto: (producto_id, callback) => {
        db.all(
            `SELECT * FROM variantes WHERE producto_id = ?`,
            [producto_id],
            callback
        );
    },

    create: (data, callback) => {
        const { producto_id, nombre, valor, precio, stock } = data;

        db.run(
            `INSERT INTO variantes (producto_id, nombre, valor, precio, stock)
             VALUES (?, ?, ?, ?, ?)`,
            [producto_id, nombre, valor, precio, stock],
            function (err) {
                callback(err, { id: this.lastID, ...data });
            }
        );
    },

    update: (id, data, callback) => {
        const { nombre, valor, precio, stock } = data;

        db.run(
            `UPDATE variantes
             SET nombre=?, valor=?, precio=?, stock=?
             WHERE id=?`,
            [nombre, valor, precio, stock, id],
            callback
        );
    },

    delete: (id, callback) => {
        db.run(`DELETE FROM variantes WHERE id=?`, [id], callback);
    }

};

module.exports = Variantes;