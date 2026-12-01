-- PASO 7 | Consulta SQL Server equivalente para benchmark contra PySpark.

/* PASO 7 - CONSULTA DE REFERENCIA EN SQL SERVER
   Base: DW_LibreriaSM
   La misma agregacion se ejecuta en SQL Server, PySpark DataFrame y Spark SQL.
*/
USE DW_LibreriaSM;
GO
SET NOCOUNT ON;
SET STATISTICS TIME ON;
SET STATISTICS IO ON;
GO
/* Volumen que sera procesado por la prueba */
SELECT
    COUNT(*) AS FilasDetalle,
    COUNT(DISTINCT ID_Venta) AS VentasDistintas,
    SUM(Cantidad) AS UnidadesVendidas,
    CAST(SUM(SubTotal) AS DECIMAL(18,2)) AS IngresosTotales
FROM dbo.FactVenta;
GO
/* Agregacion por categoria: consulta de referencia para Spark */
SELECT
    COALESCE(P.NombreCategoria, N'Sin categoria') AS NombreCategoria,
    SUM(F.Cantidad) AS UnidadesVendidas,
    CAST(SUM(F.SubTotal) AS DECIMAL(18,2)) AS Ingresos,
    COUNT(DISTINCT F.ID_Venta) AS CantidadVentas
FROM dbo.FactVenta AS F
INNER JOIN dbo.DimProducto AS P
    ON P.ProductoKey = F.ProductoKey
GROUP BY COALESCE(P.NombreCategoria, N'Sin categoria')
ORDER BY NombreCategoria;
GO
SET STATISTICS TIME OFF;
SET STATISTICS IO OFF;
GO
