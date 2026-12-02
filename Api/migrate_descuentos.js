const db = require('./database/db');


db.serialize(() => {
    db.run("ALTER TABLE ventas ADD COLUMN estado TEXT DEFAULT 'completada'", (err) => {
        if (err) console.log("ventas.estado ya existe o error:", err.message);
        else console.log("Columna 'estado' añadida a 'ventas'");
    });

    db.run("ALTER TABLE detalle_venta ADD COLUMN descuento REAL DEFAULT 0", (err) => {
        if (err) console.log("detalle_venta.descuento ya existe o error:", err.message);
        else console.log("Columna 'descuento' añadida a 'detalle_venta'");
    });

    db.run(`CREATE TABLE IF NOT EXISTS descuentos (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre TEXT,
    porcentaje REAL,
    aplica_a TEXT,
    dias TEXT,
    activo INTEGER DEFAULT 1
  )`, (err) => {
        if (err) console.log("Error creando tabla descuentos:", err.message);
        else console.log("Tabla 'descuentos' comprobada/creada");

        db.close(() => {
            console.log("Migración finalizada.");
            process.exit(0);
        });
    });
});
