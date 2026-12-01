// PASO 4 | Prueba de concepto MongoDB - LibreriaSM_NoSQL.catalogo_productos
// Ejecutar en mongosh. Se asume que la base y los documentos iniciales ya existen.

db.catalogo_productos.insertOne({
  codigo: "TEMP-CRUD-001",
  producto: "Documento temporal para prueba DELETE",
  tipo: "Prueba de operaciones CRUD"
})
