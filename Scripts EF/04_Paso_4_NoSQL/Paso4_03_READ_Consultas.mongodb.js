// PASO 4 | Prueba de concepto MongoDB - LibreriaSM_NoSQL.catalogo_productos
// Ejecutar en mongosh. Se asume que la base y los documentos iniciales ya existen.

db.catalogo_productos.findOne({
  codigo: "UTE-ESC-001"
})

db.catalogo_productos.find({
  "especificaciones.formato": "A4"
})
