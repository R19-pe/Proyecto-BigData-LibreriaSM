-- PASO 3 | Paso3_13_Medicion_Despues_Indice.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT
    M.ID_Movimiento,
    M.ID_Producto,
    M.TipoMovimiento,
    M.Cantidad,
    M.Fecha,
    M.ID_UbicacionOrigen,
    M.ID_UbicacionDestino
FROM dbo.Movimientos_Inventario AS M
WHERE M.ID_Producto = 133
  AND M.Fecha >= '20260601'
  AND M.Fecha < '20260701'
ORDER BY M.Fecha DESC, M.ID_Movimiento DESC;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
