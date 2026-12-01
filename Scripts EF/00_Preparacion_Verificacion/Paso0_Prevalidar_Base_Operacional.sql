-- PASO 0 | Prevalidacion de la base operacional LibreriaEstand01.
-- Solo consulta metadatos y datos de referencia; NO crea, modifica ni elimina objetos.
-- La carpeta 00_Creacion_Base_Operacional contiene el instalador no destructivo
-- derivado del script principal proporcionado para este repositorio.
-- Ejecutar antes de los pasos 1 a 5 para comprobar que la base reutilizada existe.

USE master;
GO
SET NOCOUNT ON;

IF DB_ID(N'LibreriaEstand01') IS NULL
BEGIN
    ;THROW 51900,
          N'No existe LibreriaEstand01 en esta instancia. Restaure o cree la base original antes de continuar.',
          1;
END;
GO

USE LibreriaEstand01;
GO

DECLARE @TablasRequeridas TABLE (Nombre SYSNAME PRIMARY KEY);
INSERT INTO @TablasRequeridas (Nombre)
VALUES
    (N'Categorias'),
    (N'Proveedores'),
    (N'Productos'),
    (N'Ubicaciones'),
    (N'Inventario'),
    (N'Inventario_Stock'),
    (N'Clientes'),
    (N'Usuarios_Empleados'),
    (N'Ventas'),
    (N'Detalle_Venta'),
    (N'Movimientos_Inventario'),
    (N'Creditos_Fiados'),
    (N'Detalle_Credito');

SELECT
    T.Nombre AS TablaRequerida,
    CASE WHEN O.object_id IS NULL THEN N'FALTA' ELSE N'OK' END AS Estado
FROM @TablasRequeridas AS T
LEFT JOIN sys.objects AS O
    ON O.name = T.Nombre
   AND O.type = N'U'
   AND SCHEMA_NAME(O.schema_id) = N'dbo'
ORDER BY T.Nombre;

IF EXISTS
(
    SELECT 1
    FROM @TablasRequeridas AS T
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM sys.tables AS ST
        WHERE ST.name = T.Nombre
          AND SCHEMA_NAME(ST.schema_id) = N'dbo'
    )
)
BEGIN
    ;THROW 51901,
          N'Faltan tablas operacionales. Detenga la ejecucion y restaure la base de datos correcta.',
          1;
END;

DECLARE @ColumnasRequeridas TABLE
(
    Tabla SYSNAME NOT NULL,
    Columna SYSNAME NOT NULL,
    PRIMARY KEY (Tabla, Columna)
);
INSERT INTO @ColumnasRequeridas (Tabla, Columna)
VALUES
    (N'Productos', N'ID_Producto'),
    (N'Productos', N'Codigo'),
    (N'Productos', N'NombreProducto'),
    (N'Productos', N'PrecioVenta'),
    (N'Ubicaciones', N'ID_Ubicacion'),
    (N'Ubicaciones', N'NombreUbicacion'),
    (N'Inventario_Stock', N'ID_Producto'),
    (N'Inventario_Stock', N'ID_Ubicacion'),
    (N'Inventario_Stock', N'Stock'),
    (N'Usuarios_Empleados', N'ID_Empleado'),
    (N'Usuarios_Empleados', N'Nombres'),
    (N'Usuarios_Empleados', N'Apellidos'),
    (N'Usuarios_Empleados', N'Estado'),
    (N'Clientes', N'ID_Cliente'),
    (N'Ventas', N'Fecha'),
    (N'Ventas', N'Dia'),
    (N'Ventas', N'HoraAprox'),
    (N'Ventas', N'ID_Cliente'),
    (N'Ventas', N'CanalVenta'),
    (N'Ventas', N'ID_Empleado'),
    (N'Ventas', N'MontoTotal'),
    (N'Detalle_Venta', N'ID_Venta'),
    (N'Detalle_Venta', N'ID_Producto'),
    (N'Detalle_Venta', N'Cantidad'),
    (N'Detalle_Venta', N'PrecioUnitario'),
    (N'Detalle_Venta', N'Descuento'),
    (N'Detalle_Venta', N'SubTotal'),
    (N'Movimientos_Inventario', N'ID_Producto'),
    (N'Movimientos_Inventario', N'TipoMovimiento'),
    (N'Movimientos_Inventario', N'Cantidad'),
    (N'Movimientos_Inventario', N'Fecha'),
    (N'Movimientos_Inventario', N'ID_UbicacionOrigen'),
    (N'Movimientos_Inventario', N'ID_UbicacionDestino'),
    (N'Movimientos_Inventario', N'ID_Empleado'),
    (N'Movimientos_Inventario', N'Motivo');

SELECT
    R.Tabla,
    R.Columna,
    CASE WHEN C.column_id IS NULL THEN N'FALTA' ELSE N'OK' END AS Estado
FROM @ColumnasRequeridas AS R
LEFT JOIN sys.tables AS T
    ON T.name = R.Tabla
   AND SCHEMA_NAME(T.schema_id) = N'dbo'
LEFT JOIN sys.columns AS C
    ON C.object_id = T.object_id
   AND C.name = R.Columna
ORDER BY R.Tabla, R.Columna;

IF EXISTS
(
    SELECT 1
    FROM @ColumnasRequeridas AS R
    INNER JOIN sys.tables AS T
        ON T.name = R.Tabla
       AND SCHEMA_NAME(T.schema_id) = N'dbo'
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM sys.columns AS C
        WHERE C.object_id = T.object_id
          AND C.name = R.Columna
    )
)
BEGIN
    ;THROW 51902,
          N'Faltan columnas requeridas por los scripts del repositorio. No ejecute los pasos dependientes hasta corregir el esquema.',
          1;
END;

-- Elementos adicionales descritos en el informe. Se reportan, no se reconstruyen.
SELECT
    N'dbo.Inventario_Resumen' AS Objeto,
    CASE WHEN OBJECT_ID(N'dbo.Inventario_Resumen', N'V') IS NULL
         THEN N'NO ENCONTRADO: revisar el DDL/DML original del ciclo anterior'
         ELSE N'OK' END AS Estado;

SELECT
    T.name AS Tabla,
    I.name AS Indice,
    I.type_desc AS Tipo,
    I.is_unique AS EsUnico,
    I.is_primary_key AS EsClavePrimaria
FROM sys.indexes AS I
INNER JOIN sys.tables AS T
    ON T.object_id = I.object_id
WHERE I.index_id > 0
  AND I.is_primary_key = 0
  AND I.is_unique_constraint = 0
ORDER BY T.name, I.name;

-- Confirmar los identificadores asumidos por las pruebas del informe.
SELECT ID_Ubicacion, NombreUbicacion
FROM dbo.Ubicaciones
ORDER BY ID_Ubicacion;

SELECT ID_Producto, Codigo, NombreProducto, PrecioVenta
FROM dbo.Productos
WHERE ID_Producto = 133;

-- Correspondencia de los cuatro productos usados en la prueba MongoDB.
SELECT ID_Producto, Codigo, NombreProducto
FROM dbo.Productos
WHERE ID_Producto IN (8, 123, 132, 135)
ORDER BY ID_Producto;

SELECT ID_Producto, ID_Ubicacion, Stock
FROM dbo.Inventario_Stock
WHERE ID_Producto = 133
ORDER BY ID_Ubicacion;

SELECT ID_Empleado, Nombres, Apellidos, Estado
FROM dbo.Usuarios_Empleados
WHERE ID_Empleado = 2;

PRINT N'Prevalidacion terminada. Revise todos los resultados antes de ejecutar otros scripts.';
GO
