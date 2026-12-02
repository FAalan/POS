const db = require('./database/db');

db.serialize(() => {
    // Añadir columna precio_compra a la tabla variantes
    db.run(`ALTER TABLE variantes ADD COLUMN precio_compra REAL DEFAULT 0`, (err) => {
        if (err) {
            if (err.message.includes('duplicate column name')) {
                console.log('La columna "precio_compra" ya existe en la tabla "variantes".');
            } else {
                console.error('Error al añadir la columna:', err.message);
            }
        } else {
            console.log('Columna "precio_compra" añadida correctamente a la tabla "variantes".');
        }
    });
});

db.close();
