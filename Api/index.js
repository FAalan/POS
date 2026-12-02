const express = require('express');
const cors = require('cors');

const initDB = require('./database/initDB');

const productosRoutes = require('./routes/productos.routes');
const ventasRoutes = require('./routes/ventas.routes');
const usuariosRoutes = require('./routes/usuarios.routes');
const estadisticasRoutes = require('./routes/estadisticas.routes');
const variantesRoutes = require('./routes/variantes.routes');
const descuentosRoutes = require('./routes/descuentos.routes');
const configRoutes = require('./routes/config.routes');
const etiquetasRoutes = require('./routes/etiquetas.routes');

const path = require('path');

const app = express();

app.use(cors());
app.use(express.json({ limit: '50mb' }));
app.use(express.urlencoded({ limit: '50mb', extended: true }));
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

initDB();

app.use('/productos', productosRoutes);
app.use('/ventas', ventasRoutes);
app.use('/usuarios', usuariosRoutes);
app.use('/estadisticas', estadisticasRoutes);
app.use('/api/variantes', variantesRoutes);
app.use('/descuentos', descuentosRoutes);
app.use('/configuracion', configRoutes);
app.use('/etiquetas', etiquetasRoutes);

app.get('/', (req, res) => {
    res.send("API POS funcionando");
});

app.listen(3000, '0.0.0.0', () => {
    console.log("Servidor en puerto 3000");
});