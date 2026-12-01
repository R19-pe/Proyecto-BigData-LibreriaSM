/*
  PASO 0B - CONCILIACION DE DATOS DEL SCRIPT BASE FRENTE AL CORTE DEL INFORME
  Solo lectura. Ejecutar despues de crear LibreriaEstand01 y antes del Paso 1.
  No modifica tablas ni registros.

  Los conteos del informe se muestran como referencia documental. Si no coinciden,
  no significa que la consulta este mal: indica que el script base y el corte usado
  para calcular resultados en el informe corresponden a versiones distintas.
*/
USE LibreriaEstand01;
GO
SET NOCOUNT ON;

DECLARE @Conteos TABLE
(
    Tabla SYSNAME NOT NULL,
    FilasActuales BIGINT NOT NULL,
    FilasInforme BIGINT NOT NULL
);

INSERT INTO @Conteos (Tabla, FilasActuales, FilasInforme)
SELECT N'Categorias', COUNT_BIG(*), 5 FROM dbo.Categorias
UNION ALL SELECT N'Proveedores', COUNT_BIG(*), 7 FROM dbo.Proveedores
UNION ALL SELECT N'Productos', COUNT_BIG(*), 212 FROM dbo.Productos
UNION ALL SELECT N'Ubicaciones', COUNT_BIG(*), 2 FROM dbo.Ubicaciones
UNION ALL SELECT N'Inventario', COUNT_BIG(*), 212 FROM dbo.Inventario
UNION ALL SELECT N'Inventario_Stock', COUNT_BIG(*), 424 FROM dbo.Inventario_Stock
UNION ALL SELECT N'Clientes', COUNT_BIG(*), 15 FROM dbo.Clientes
UNION ALL SELECT N'Usuarios_Empleados', COUNT_BIG(*), 3 FROM dbo.Usuarios_Empleados
UNION ALL SELECT N'Ventas', COUNT_BIG(*), 35 FROM dbo.Ventas
UNION ALL SELECT N'Detalle_Venta', COUNT_BIG(*), 138 FROM dbo.Detalle_Venta
UNION ALL SELECT N'Movimientos_Inventario', COUNT_BIG(*), 19 FROM dbo.Movimientos_Inventario
UNION ALL SELECT N'Creditos_Fiados', COUNT_BIG(*), 10 FROM dbo.Creditos_Fiados
UNION ALL SELECT N'Detalle_Credito', COUNT_BIG(*), 28 FROM dbo.Detalle_Credito;

SELECT
    Tabla,
    FilasActuales,
    FilasInforme,
    FilasActuales - FilasInforme AS Diferencia,
    CASE WHEN FilasActuales = FilasInforme THEN N'COINCIDE' ELSE N'DIFIERE' END AS Estado
FROM @Conteos
ORDER BY Tabla;

/* Totales que producira el ETL al usar este script base. */
SELECT
    COUNT_BIG(*) AS FilasDetalleVenta,
    SUM(Cantidad) AS UnidadesVendidas,
    CAST(SUM(SubTotal) AS DECIMAL(12,2)) AS IngresosDetalle,
    COUNT(DISTINCT ID_Venta) AS VentasDistintas
FROM dbo.Detalle_Venta;

/* Comparar cabecera vs detalle sin corregir automaticamente los importes. */
WITH TotalesDetalle AS
(
    SELECT ID_Venta, CAST(SUM(SubTotal) AS DECIMAL(12,2)) AS TotalDetalle
    FROM dbo.Detalle_Venta
    GROUP BY ID_Venta
)
SELECT
    V.ID_Venta,
    V.MontoTotal AS TotalCabecera,
    ISNULL(D.TotalDetalle, 0) AS TotalDetalle,
    CAST(V.MontoTotal - ISNULL(D.TotalDetalle, 0) AS DECIMAL(12,2)) AS Diferencia
FROM dbo.Ventas AS V
LEFT JOIN TotalesDetalle AS D ON D.ID_Venta = V.ID_Venta
WHERE V.MontoTotal <> ISNULL(D.TotalDetalle, 0)
ORDER BY V.ID_Venta;
GO
