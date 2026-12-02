const sqlite3 = require('sqlite3').verbose();
const path = require('path');

// Allow overriding the DB path via environment variable for Docker deployments
const dbPath = process.env.DB_PATH || path.resolve(__dirname, '../pos.db');

const db = new sqlite3.Database(dbPath, (err) => {
    if (err) {
        console.error("Error conectando DB", err);
    } else {
        console.log(`SQLite conectado en: ${dbPath}`);
    }
});

module.exports = db;