-- PASO 2 | Paso2_08_Probar_Salida_y_Traslado.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
BEGIN TRANSACTION;
-- PRUEBA 1: SALIDA POR VENTA DE 2 UNIDADES
INSERT INTO dbo.Movimientos_Inventario
(
    ID_Producto,
    TipoMovimiento,
    Cantidad,
    Fecha,
    ID_UbicacionOrigen,
    ID_Empleado,
    Motivo
)
VALUES
(
    133,
    N'Salida por venta',
    2,
    GETDATE(),
    1,
    2,
    N'Prueba de salida automática'
);
-- Verificar resultado de la venta
SELECT
    U.NombreUbicacion,
    S.Stock
FROM dbo.Inventario_Stock S
INNER JOIN dbo.Ubicaciones U
    ON S.ID_Ubicacion = U.ID_Ubicacion
WHERE S.ID_Producto = 133;
-- PRUEBA 2: TRASLADO DE 3 UNIDADES
INSERT INTO dbo.Movimientos_Inventario
(
    ID_Producto,
    TipoMovimiento,
    Cantidad,
    Fecha,
    ID_UbicacionOrigen,
    ID_UbicacionDestino,
    ID_Empleado,
    Motivo
)
VALUES
(
    133,
    N'Traslado',
    3,
    GETDATE(),
    2,
    1,
    2,
    N'Prueba de traslado automático'
);
-- Verificar resultado del traslado
SELECT
    U.NombreUbicacion,
    S.Stock
FROM dbo.Inventario_Stock S
INNER JOIN dbo.Ubicaciones U
    ON S.ID_Ubicacion = U.ID_Ubicacion
WHERE S.ID_Producto = 133;
-- Revertir las pruebas
ROLLBACK TRANSACTION;
GO
