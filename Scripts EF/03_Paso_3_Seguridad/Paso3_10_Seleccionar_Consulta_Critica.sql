-- PASO 3 | Paso3_10_Seleccionar_Consulta_Critica.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
/* Distribucion de movimientos por producto */
SELECT
    ID_Producto,
    COUNT(*) AS TotalMovimientos,
    MIN(Fecha) AS PrimeraFecha,
    MAX(Fecha) AS UltimaFecha
FROM dbo.Movimientos_Inventario
GROUP BY ID_Producto
ORDER BY TotalMovimientos DESC, ID_Producto;
GO
