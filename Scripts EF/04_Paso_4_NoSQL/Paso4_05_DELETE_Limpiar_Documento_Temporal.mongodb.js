// PASO 4 | Prueba de concepto MongoDB - LibreriaSM_NoSQL.catalogo_productos
// Ejecutar en mongosh. Se asume que la base y los documentos iniciales ya existen.

db.catalogo_productos.deleteOne({
  codigo: "TEMP-CRUD-001"
})

// Limpieza adicional del mismo código temporal,
// si aún aparece en la colección:
db.catalogo_productos.deleteMany({
  codigo: "TEMP-CRUD-001"
})
