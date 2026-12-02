const db = require('./database/db');


db.serialize(() => {
    db.run("ALTER TABLE ventas ADD COLUMN usuario_id INTEGER", (err) => {
        if (err) console.log("ventas.usuario_id ya existe o error:", err.message);
        else console.log("Columna 'usuario_id' añadida a 'ventas'");
    });

    db.run("ALTER TABLE ventas ADD COLUMN usuario_cancelo_id INTEGER", (err) => {
        if (err) console.log("ventas.usuario_cancelo_id ya existe o error:", err.message);
        else console.log("Columna 'usuario_cancelo_id' añadida a 'ventas'");

        db.close(() => {
            console.log("Migración finalizada.");
            process.exit(0);
        });
    });
});
