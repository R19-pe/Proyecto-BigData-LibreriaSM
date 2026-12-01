-- PASO 3 | Paso3_02_Diagnostico_Tablas_Indices_y_Relaciones.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
/* Conteo actual de registros por tabla */
SELECT
    T.name AS Tabla,
    SUM(PS.row_count) AS TotalRegistros
FROM sys.dm_db_partition_stats PS
INNER JOIN sys.tables T
    ON PS.object_id = T.object_id
WHERE PS.index_id IN (0, 1)
GROUP BY T.name
ORDER BY T.name;
GO
/* Índices existentes en tablas seleccionadas */
SELECT
    T.name AS Tabla,
    I.name AS NombreIndice,
    I.type_desc AS TipoIndice,
    I.is_primary_key AS EsPK,
    I.is_unique AS EsUnico,
    C.name AS Columna,
    IC.key_ordinal AS OrdenClave,
    IC.is_included_column AS Incluida
FROM sys.indexes I
INNER JOIN sys.tables T
    ON I.object_id = T.object_id
INNER JOIN sys.index_columns IC
    ON I.object_id = IC.object_id
    AND I.index_id = IC.index_id
INNER JOIN sys.columns C
    ON IC.object_id = C.object_id
    AND IC.column_id = C.column_id
WHERE I.index_id > 0
  AND T.name IN (
    'Productos', 'Inventario_Stock',
    'Movimientos_Inventario', 'Ventas',
    'Detalle_Venta', 'Clientes', 'Creditos_Fiados'
  )
ORDER BY T.name, I.name, IC.key_ordinal;
GO
/* Relaciones de clave foránea */
SELECT
    FK.name AS NombreRelacion,
    OBJECT_NAME(FKC.parent_object_id) AS TablaOrigen,
    COL_NAME(FKC.parent_object_id, FKC.parent_column_id)
        AS ColumnaOrigen,
    OBJECT_NAME(FKC.referenced_object_id) AS TablaDestino,
    COL_NAME(FKC.referenced_object_id, FKC.referenced_column_id)
        AS ColumnaDestino
FROM sys.foreign_key_columns FKC
INNER JOIN sys.foreign_keys FK
    ON FKC.constraint_object_id = FK.object_id
ORDER BY TablaOrigen, NombreRelacion;
GO
/* Columnas de Movimientos_Inventario */
SELECT
    COLUMN_NAME AS Columna,
    DATA_TYPE AS TipoDato,
    IS_NULLABLE AS PermiteNulos
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'Movimientos_Inventario'
ORDER BY ORDINAL_POSITION;
GO
