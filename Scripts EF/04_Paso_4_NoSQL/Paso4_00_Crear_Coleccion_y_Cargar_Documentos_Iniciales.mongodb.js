// PASO 4 | Preparacion inicial de MongoDB para Libreria S&M.
// Ejecutar primero en mongosh, conectado al servidor local localhost:27017.
// Crea LibreriaSM_NoSQL.catalogo_productos y deja cuatro documentos de prueba.
// Los tres primeros quedan sin id_sql para que Paso4_04 demuestre la vinculacion.
// PAP-MIC-008 conserva id_sql: 8, conforme a la Tabla 44 y a la consulta final
// de la evidencia. La tarjeta de Compass de la misma pagina parece mostrar PAP-MIC-001;
// se prioriza el codigo PAP-MIC-008 porque coincide con la tabla y el id_sql documentado.
// No se incluyen precios ni valores de tipo/cantidad de baraja que el informe no especifica.

const dbLibreria = db.getSiblingDB("LibreriaSM_NoSQL");
const nombreColeccion = "catalogo_productos";

if (!dbLibreria.getCollectionNames().includes(nombreColeccion)) {
  dbLibreria.createCollection(nombreColeccion);
}

const documentos = [
  {
    codigo: "UTE-ESC-001",
    producto: "Cuaderno A4 Cuadriculado 100 hojas",
    categoria: "Útiles escolares",
    especificaciones: {
      formato: "A4",
      cantidad_hojas: 100,
      tipo_papel: "Bond",
      tipo_rayado: "Cuadriculado"
    },
    atributos_comerciales: {
      marca: "Genérica",
      presentacion: "Unidad"
    }
  },
  {
    codigo: "UTE-ESC-010",
    producto: "Plumón Delgado (set 12 colores)",
    categoria: "Útiles escolares",
    especificaciones: {
      cantidad_colores: 12,
      tipo_punta: "Delgada"
    }
  },
  {
    codigo: "PIB-JUE-001",
    producto: "Cartas de Casino",
    categoria: "Juegos",
    // El informe menciona tipo de baraja y numero de cartas, pero no consigna
    // sus valores concretos. Se omiten para no inventar datos de producto.
    especificaciones: {
      familia: "Juego de cartas"
    }
  },
  {
    codigo: "PAP-MIC-008",
    producto: "Microporoso A4 Escarchado - Plateado",
    categoria: "Papelería",
    especificaciones: {
      formato: "A4",
      material: "Goma EVA",
      textura: "Flexible",
      presentacion: "Lámina"
    },
    id_sql: 8
  }
];

// Reemplaza por codigo si ya existe; no duplica documentos al repetir el script.
const operaciones = documentos.map(documento => ({
  replaceOne: {
    filter: { codigo: documento.codigo },
    replacement: documento,
    upsert: true
  }
}));

const resultado = dbLibreria.catalogo_productos.bulkWrite(operaciones, { ordered: true });
print("Resultado de carga inicial:");
printjson(resultado);

print("Documentos cargados:");
printjson(
  dbLibreria.catalogo_productos.find({}, { _id: 0 }).sort({ codigo: 1 }).toArray()
);

print("Total de documentos:");
print(dbLibreria.catalogo_productos.countDocuments({}));
