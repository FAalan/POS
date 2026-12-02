const db = require('./db');

function initDB() {
  db.serialize(() => {
    db.run(`
CREATE TABLE IF NOT EXISTS productos (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  nombre TEXT NOT NULL,
  codigo_barras TEXT UNIQUE,
  descripcion TEXT,
  precio_compra REAL,
  precio_venta REAL NOT NULL,
  precio_mayoreo REAL,
  stock INTEGER NOT NULL DEFAULT 0,
  activo INTEGER DEFAULT 1,
  fecha_creacion DATETIME DEFAULT CURRENT_TIMESTAMP,
  imagen TEXT
)
`);

  db.run(`ALTER TABLE productos ADD COLUMN imagen TEXT`, (err) => {
    if (err) {
      if (err.message.includes('duplicate column name') || err.message.includes('already exists')) {
        // La columna ya existe
      } else {
        console.error('Error al añadir la columna "imagen" a productos:', err.message);
      }
    } else {
      console.log('Columna "imagen" añadida exitosamente a productos.');
    }
  });

  db.run(`
  CREATE TABLE IF NOT EXISTS ventas (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    fecha DATETIME DEFAULT CURRENT_TIMESTAMP,
    total REAL,
    usuario_id INTEGER,
    cancelada INTEGER DEFAULT 0,
    estado TEXT DEFAULT 'completada',
    usuario_cancelo_id INTEGER
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS detalle_venta (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    venta_id INTEGER,
    producto_id INTEGER,
    variante_id INTEGER,
    cantidad INTEGER,
    precio REAL,
    descuento REAL DEFAULT 0
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS usuarios (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre TEXT,
    usuario TEXT UNIQUE,
    password TEXT,
    rol TEXT
  )
  `, (err) => {
    if (err) {
      console.error("Error al crear tabla usuarios:", err.message);
    } else {
      db.get(`SELECT COUNT(*) as count FROM usuarios`, [], async (err, row) => {
        if (err) {
          console.error("Error al comprobar usuarios existentes:", err.message);
          return;
        }
        if (row && row.count === 0) {
          const bcrypt = require('bcrypt');
          try {
            const hash = await bcrypt.hash('admin', 10);
            db.run(
              `INSERT INTO usuarios (nombre, usuario, password, rol) VALUES (?, ?, ?, ?)`,
              ['Administrador', 'admin', hash, 'admin'],
              (insertErr) => {
                if (insertErr) {
                  console.error("Error al crear usuario administrador por defecto:", insertErr.message);
                } else {
                  console.log("-----------------------------------------------------------------");
                  console.log("Usuario administrador por defecto creado con éxito:");
                  console.log("  Usuario: admin");
                  console.log("  Contraseña: admin");
                  console.log("-----------------------------------------------------------------");
                }
              }
            );
          } catch (hashErr) {
            console.error("Error al hashear contraseña por defecto:", hashErr.message);
          }
        }
      });
    }
  });

  // 🔥 NUEVAS TABLAS
  db.run(`
  CREATE TABLE IF NOT EXISTS etiquetas (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre TEXT UNIQUE
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS descuentos (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre TEXT,
    porcentaje REAL,
    aplica_a TEXT,
    dias TEXT,
    activo INTEGER DEFAULT 1
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS producto_etiquetas (
    producto_id INTEGER,
    etiqueta_id INTEGER,
    PRIMARY KEY (producto_id, etiqueta_id)
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS variantes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    producto_id INTEGER,
    nombre TEXT,
    valor TEXT,
    precio REAL,
    precio_compra REAL DEFAULT 0,
    stock INTEGER
  )
  `);

  db.run(`
  CREATE TABLE IF NOT EXISTS configuracion (
    clave TEXT PRIMARY KEY,
    valor TEXT
  )
  `);

  // Agregar columnas a tabla descuentos si no existen
  const addColumns = [
    "ALTER TABLE descuentos ADD COLUMN tipo TEXT DEFAULT 'porcentaje'",
    "ALTER TABLE descuentos ADD COLUMN compra_x INTEGER DEFAULT 0",
    "ALTER TABLE descuentos ADD COLUMN paga_y REAL DEFAULT 0",
    "ALTER TABLE descuentos ADD COLUMN aplica_a_tipo TEXT DEFAULT 'productos'",
    "ALTER TABLE detalle_venta ADD COLUMN nombre_descuento TEXT",
    "ALTER TABLE ventas ADD COLUMN metodo_pago TEXT DEFAULT 'efectivo'",
    "ALTER TABLE ventas ADD COLUMN pago_con REAL DEFAULT 0",
    "ALTER TABLE ventas ADD COLUMN cambio REAL DEFAULT 0"
  ];
  addColumns.forEach(sql => {
    db.run(sql, (err) => {
      if (err) {
        if (!err.message.includes('duplicate column name') && !err.message.includes('already exists')) {
          console.error(`Error al ejecutar sql: ${sql}`, err.message);
        }
      }
    });
  });

    console.log("Tablas creadas o verificadas");
  });
}


module.exports = initDB;