-- PASO 2 | Paso2_07_Probar_Entrada_Compra.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
BEGIN TRANSACTION;
INSERT INTO dbo.Movimientos_Inventario
(
    ID_Producto,
    TipoMovimiento,
    Cantidad,
    Fecha,
    ID_UbicacionDestino,
    ID_Empleado,
    Motivo
)
VALUES
(
    133,
    N'Entrada por compra',
    5,
    GETDATE(),
    1,
    2,
    N'Prueba del trigger automático'
);
-- Consultar stock actualizado
SELECT *
FROM dbo.Inventario_Stock
WHERE ID_Producto = 133
  AND ID_Ubicacion = 1;
-- Consultar el movimiento de prueba
SELECT TOP (1) *
FROM dbo.Movimientos_Inventario
WHERE Motivo = N'Prueba del trigger automático'
ORDER BY ID_Movimiento DESC;
ROLLBACK TRANSACTION;
GO
