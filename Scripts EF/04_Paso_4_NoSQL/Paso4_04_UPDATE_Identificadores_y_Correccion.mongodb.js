// PASO 4 | UPDATE en MongoDB - correspondencia logica con SQL Server.
// Ejecutar despues de Paso4_00 y antes del DELETE del documento temporal.
// id_sql es una referencia de negocio; MongoDB no crea una FK hacia SQL Server.

// 1. Vincular los tres productos que en el documento inicial no tenian id_sql.
db.catalogo_productos.updateOne(
  { codigo: "UTE-ESC-001" },
  { $set: { id_sql: 123 } }
);

db.catalogo_productos.updateOne(
  { codigo: "UTE-ESC-010" },
  { $set: { id_sql: 132 } }
);

db.catalogo_productos.updateOne(
  { codigo: "PIB-JUE-001" },
  { $set: { id_sql: 135 } }
);

// 2. Prueba de actualizacion temporal mostrada en la evidencia del informe.
// El documento se eliminara posteriormente con Paso4_05.
db.catalogo_productos.updateOne(
  { codigo: "TEMP-CRUD-001" },
  { $set: { id_sql: 999, estado_prueba: "temporal" } }
);

// 3. Limpieza del atributo temporal: el informe muestra $unset sobre estado_prueba.
db.catalogo_productos.updateOne(
  { codigo: "TEMP-CRUD-001" },
  { $unset: { estado_prueba: "" } }
);

// 4. Comprobar los cuatro documentos permanentes y sus identificadores SQL.
db.catalogo_productos.find(
  { codigo: { $in: ["UTE-ESC-001", "UTE-ESC-010", "PIB-JUE-001", "PAP-MIC-008"] } },
  { _id: 0, codigo: 1, producto: 1, id_sql: 1 }
).sort({ id_sql: 1 });
