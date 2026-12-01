-- PASO 5 | Validación de carga, integridad, agregados y log ETL.

/* PASO 5 - VALIDACION DEL DATA WAREHOUSE Y DEL PROCESO ETL */
USE DW_LibreriaSM;
GO
/* 1. Comparar las filas fuente con las filas del hecho */
SELECT
    (SELECT COUNT(*) FROM LibreriaEstand01.dbo.Detalle_Venta) AS FilasFuente_DetalleVenta,
    (SELECT COUNT(*) FROM dbo.FactVenta) AS FilasCargadas_FactVenta,
    CASE
       WHEN (SELECT COUNT(*) FROM LibreriaEstand01.dbo.Detalle_Venta) =
            (SELECT COUNT(*) FROM dbo.FactVenta)
       THEN 'COINCIDE' ELSE 'REVISAR'
    END AS Resultado;
GO
/* 2. Revisar duplicados de la clave natural del detalle */
SELECT ID_Detalle, COUNT(*) AS Repeticiones
FROM dbo.FactVenta
GROUP BY ID_Detalle
HAVING COUNT(*) > 1;
GO
/* 3. Verificar integridad y nulos en claves dimensionales */
SELECT
    COUNT(*) AS TotalHechos,
    SUM(CASE WHEN FechaKey IS NULL THEN 1 ELSE 0 END) AS SinFecha,
    SUM(CASE WHEN ProductoKey IS NULL THEN 1 ELSE 0 END) AS SinProducto,
    SUM(CASE WHEN ClienteKey IS NULL THEN 1 ELSE 0 END) AS SinCliente,
    SUM(CASE WHEN CanalKey IS NULL THEN 1 ELSE 0 END) AS SinCanal,
    SUM(CASE WHEN EmpleadoKey IS NULL THEN 1 ELSE 0 END) AS SinEmpleado,
    SUM(CASE WHEN HoraKey IS NULL THEN 1 ELSE 0 END) AS SinHora
FROM dbo.FactVenta;
GO
/* 4. Resumen analítico por categoría */
SELECT
    P.NombreCategoria,
    SUM(F.Cantidad) AS UnidadesVendidas,
    SUM(F.SubTotal) AS Ingresos
FROM dbo.FactVenta F
INNER JOIN dbo.DimProducto P ON P.ProductoKey = F.ProductoKey
GROUP BY P.NombreCategoria
ORDER BY Ingresos DESC;
GO
/* 5. Resumen por día y canal */
SELECT
    D.Fecha,
    C.CanalVenta,
    COUNT(DISTINCT F.ID_Venta) AS CantidadVentas,
    SUM(F.SubTotal) AS Ingresos
FROM dbo.FactVenta F
INNER JOIN dbo.DimFecha D ON D.FechaKey = F.FechaKey
INNER JOIN dbo.DimCanalVenta C ON C.CanalKey = F.CanalKey
GROUP BY D.Fecha, C.CanalVenta
ORDER BY D.Fecha, C.CanalVenta;
GO
/* 6. Últimas ejecuciones ETL */
SELECT TOP (10)
    ETL_ID, Proceso, FechaInicio, FechaFin, Estado,
    FilasExtraidas, FilasCargadas, Mensaje
FROM dbo.ETL_Log
ORDER BY ETL_ID DESC;
GO


SELECT * FROM DW_LibreriaSM.dbo.ETL_Log;