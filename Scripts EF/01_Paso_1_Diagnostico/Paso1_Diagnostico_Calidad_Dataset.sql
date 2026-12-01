-- PASO 1 | Diagnóstico de calidad de datos de LibreriaEstand01
-- Fuente: código transcrito del informe original.

/* PASO 1 - DIAGNOSTICO DE CALIDAD DEL DATASET DE LIBRERIA S&M */
USE LibreriaEstand01;
GO
/* 1. Volumen por tabla */
SELECT 'Categorias' AS Tabla, COUNT_BIG(*) AS Registros FROM dbo.Categorias UNION ALL
SELECT 'Proveedores', COUNT_BIG(*) FROM dbo.Proveedores UNION ALL
SELECT 'Productos', COUNT_BIG(*) FROM dbo.Productos UNION ALL
SELECT 'Ubicaciones', COUNT_BIG(*) FROM dbo.Ubicaciones UNION ALL
SELECT 'Inventario', COUNT_BIG(*) FROM dbo.Inventario UNION ALL
SELECT 'Inventario_Stock', COUNT_BIG(*) FROM dbo.Inventario_Stock UNION ALL
SELECT 'Clientes', COUNT_BIG(*) FROM dbo.Clientes UNION ALL
SELECT 'Usuarios_Empleados', COUNT_BIG(*) FROM dbo.Usuarios_Empleados UNION ALL
SELECT 'Ventas', COUNT_BIG(*) FROM dbo.Ventas UNION ALL
SELECT 'Detalle_Venta', COUNT_BIG(*) FROM dbo.Detalle_Venta UNION ALL
SELECT 'Movimientos_Inventario', COUNT_BIG(*) FROM dbo.Movimientos_Inventario UNION ALL
SELECT 'Creditos_Fiados', COUNT_BIG(*) FROM dbo.Creditos_Fiados UNION ALL
SELECT 'Detalle_Credito', COUNT_BIG(*) FROM dbo.Detalle_Credito;
GO
/* 2. Pares repetidos de producto dentro de una misma venta.
   La restriccion UQ_DetVenta exige una sola fila por (ID_Venta, ID_Producto). */
SELECT ID_Venta, ID_Producto, COUNT(*) AS Filas,
       SUM(Cantidad) AS CantidadConsolidada, SUM(SubTotal) AS SubTotalConsolidado
FROM dbo.Detalle_Venta
GROUP BY ID_Venta, ID_Producto
HAVING COUNT(*) > 1;
GO
/* 3. Datos opcionales incompletos en clientes */
SELECT
  SUM(CASE WHEN DNI IS NULL OR LTRIM(RTRIM(DNI)) = '' THEN 1 ELSE 0 END) AS ClientesSinDNI,
  SUM(CASE WHEN FechaRegistro IS NULL THEN 1 ELSE 0 END) AS ClientesSinFechaRegistro
FROM dbo.Clientes;
GO
/* 4. RUC de proveedores pendientes de validacion.
   No se debe inventar un RUC: completar solo contra comprobante/fuente oficial. */
SELECT COUNT(*) AS ProveedoresConRUCNoVerificado
FROM dbo.Proveedores
WHERE RUC IS NULL OR TRY_CONVERT(BIGINT, REPLACE(RUC, '-', '')) IS NULL;
GO
/* 5. Validacion de totales de venta contra sus detalles */
WITH D AS (
  SELECT ID_Venta, SUM(SubTotal) AS TotalDetalle
  FROM dbo.Detalle_Venta GROUP BY ID_Venta
)
SELECT v.ID_Venta, v.MontoTotal, COALESCE(d.TotalDetalle,0) AS TotalDetalle,
       v.MontoTotal - COALESCE(d.TotalDetalle,0) AS Diferencia
FROM dbo.Ventas v LEFT JOIN D d ON d.ID_Venta = v.ID_Venta
WHERE ABS(v.MontoTotal - COALESCE(d.TotalDetalle,0)) > 0.01;
GO
/* 6. Nulos en movimientos: evaluar por tipo; algunos son correctos por regla de negocio. */
SELECT TipoMovimiento, COUNT(*) AS Registros,
       SUM(CASE WHEN ID_UbicacionOrigen IS NULL THEN 1 ELSE 0 END) AS SinOrigen,
       SUM(CASE WHEN ID_UbicacionDestino IS NULL THEN 1 ELSE 0 END) AS SinDestino,
       SUM(CASE WHEN ID_ProveedorOrigen IS NULL THEN 1 ELSE 0 END) AS SinProveedor
FROM dbo.Movimientos_Inventario
GROUP BY TipoMovimiento ORDER BY TipoMovimiento;
GO
/* 7. Integridad referencial logica: referencias huérfanas (deben devolver cero). */
SELECT 'Detalle_Venta -> Ventas' AS Validacion, COUNT(*) AS Huerfanos
FROM dbo.Detalle_Venta d LEFT JOIN dbo.Ventas v ON v.ID_Venta=d.ID_Venta WHERE v.ID_Venta IS NULL
UNION ALL
SELECT 'Detalle_Venta -> Productos', COUNT(*)
FROM dbo.Detalle_Venta d LEFT JOIN dbo.Productos p ON p.ID_Producto=d.ID_Producto WHERE p.ID_Producto IS NULL
UNION ALL
SELECT 'Inventario_Stock -> Productos', COUNT(*)
FROM dbo.Inventario_Stock s LEFT JOIN dbo.Productos p ON p.ID_Producto=s.ID_Producto WHERE p.ID_Producto IS NULL
UNION ALL
SELECT 'Inventario_Stock -> Ubicaciones', COUNT(*)
FROM dbo.Inventario_Stock s LEFT JOIN dbo.Ubicaciones u ON u.ID_Ubicacion=s.ID_Ubicacion WHERE u.ID_Ubicacion IS NULL;
GO
