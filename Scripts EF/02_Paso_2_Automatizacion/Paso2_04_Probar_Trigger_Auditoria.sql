-- PASO 2 | Paso2_04_Probar_Trigger_Auditoria.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
BEGIN TRANSACTION;
UPDATE dbo.Productos
SET PrecioVenta = PrecioVenta + 0.01
WHERE ID_Producto = (
    SELECT MIN(ID_Producto)
    FROM dbo.Productos
);
SELECT TOP (5) *
FROM dbo.Auditoria_Productos
ORDER BY ID_Auditoria DESC;
ROLLBACK TRANSACTION;
GO
