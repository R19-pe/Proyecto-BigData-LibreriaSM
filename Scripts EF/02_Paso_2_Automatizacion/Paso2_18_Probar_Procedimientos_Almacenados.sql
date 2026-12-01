-- PASO 2 | Paso2_18_Probar_Procedimientos_Almacenados.sql
-- Pruebas controladas de los dos procedimientos almacenados.
-- Las pruebas exitosas se ejecutan dentro de una transaccion externa y luego
-- se revierten, de modo que no dejan ventas ni movimientos permanentes.
-- Las pruebas de error fuerzan stock insuficiente y conservan el registro ERROR
-- de Log_Procedimientos (se confirma solo la transaccion de prueba del error).
-- Requisitos: ejecutar previamente los scripts Paso2_13 al Paso2_16.

USE LibreriaEstand01;
GO

/* ================================================================
   PRUEBA 1: venta exitosa controlada (se revierte al finalizar)
   Producto 133 y empleado 2 corresponden a las evidencias del informe.
   ================================================================ */
DECLARE @DetalleVenta dbo.TVP_DetalleVenta;
INSERT INTO @DetalleVenta (ID_Producto, Cantidad, Descuento)
VALUES (133, 1, 0.00);

BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_RegistrarVentaConInventario
        @Detalles = @DetalleVenta,
        @ID_Empleado = 2,
        @CanalVenta = N'Presencial',
        @ID_Cliente = NULL,
        @ID_UbicacionVenta = 1;

    SELECT N'Stock dentro de la prueba (antes del ROLLBACK)' AS EstadoPrueba,
           ID_Producto, ID_Ubicacion, Stock
    FROM dbo.Inventario_Stock
    WHERE ID_Producto = 133
    ORDER BY ID_Ubicacion;

    ROLLBACK TRANSACTION;
    PRINT N'Prueba de venta exitosa revertida: la base queda sin cambios.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'La prueba de venta exitosa no pudo completarse: ', ERROR_MESSAGE());
END CATCH;
GO

/* ================================================================
   PRUEBA 2: venta con stock insuficiente (debe fallar y dejar log ERROR)
   El numero de unidades es deliberadamente superior al stock del producto.
   ================================================================ */
DECLARE @DetalleVentaError dbo.TVP_DetalleVenta;
INSERT INTO @DetalleVentaError (ID_Producto, Cantidad, Descuento)
VALUES (133, 2147483647, 0.00);

BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_RegistrarVentaConInventario
        @Detalles = @DetalleVentaError,
        @ID_Empleado = 2,
        @CanalVenta = N'Presencial',
        @ID_UbicacionVenta = 1;

    -- Si llegara aqui, se confirma para no dejar una transaccion abierta.
    COMMIT TRANSACTION;
    PRINT N'ADVERTENCIA: la prueba esperaba stock insuficiente, pero la venta se ejecuto.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS CodigoErrorEsperado,
           ERROR_MESSAGE() AS MensajeErrorEsperado;
    IF XACT_STATE() = 1
        COMMIT TRANSACTION; -- conserva el registro ERROR guardado por el procedimiento
    ELSE IF XACT_STATE() = -1
        ROLLBACK TRANSACTION;
END CATCH;
GO

/* ================================================================
   PRUEBA 3: descuento superior al importe bruto (debe fallar)
   El descuento se calcula desde el precio actual del producto 133.
   ================================================================ */
DECLARE @DetalleDescuentoError dbo.TVP_DetalleVenta;
DECLARE @DescuentoInvalido DECIMAL(10,2);

SELECT @DescuentoInvalido = CONVERT(DECIMAL(10,2), PrecioVenta + 1.00)
FROM dbo.Productos
WHERE ID_Producto = 133;

IF @DescuentoInvalido IS NULL
BEGIN
    ;THROW 51201, N'No existe el producto 133 para ejecutar la prueba de descuento.', 1;
END;

INSERT INTO @DetalleDescuentoError (ID_Producto, Cantidad, Descuento)
VALUES (133, 1, @DescuentoInvalido);

BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_RegistrarVentaConInventario
        @Detalles = @DetalleDescuentoError,
        @ID_Empleado = 2,
        @CanalVenta = N'Presencial',
        @ID_UbicacionVenta = 1;

    COMMIT TRANSACTION;
    PRINT N'ADVERTENCIA: la prueba esperaba un descuento invalido, pero la venta se ejecuto.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS CodigoErrorEsperado,
           ERROR_MESSAGE() AS MensajeErrorEsperado;
    IF XACT_STATE() = 1
        COMMIT TRANSACTION; -- conserva el registro ERROR guardado por el procedimiento
    ELSE IF XACT_STATE() = -1
        ROLLBACK TRANSACTION;
END CATCH;
GO

/* ================================================================
   PRUEBA 4: traslado exitoso controlado (se revierte al finalizar)
   Origen 2 = Estand 41; destino 1 = Estand 01 segun la evidencia.
   ================================================================ */
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_RegistrarTrasladoReposicion
        @ID_Producto = 133,
        @Cantidad = 1,
        @ID_Empleado = 2,
        @ID_UbicacionOrigen = 2,
        @ID_UbicacionDestino = 1,
        @Motivo = N'Prueba controlada del procedimiento de reposicion';

    SELECT N'Stock dentro de la prueba (antes del ROLLBACK)' AS EstadoPrueba,
           ID_Producto, ID_Ubicacion, Stock
    FROM dbo.Inventario_Stock
    WHERE ID_Producto = 133
    ORDER BY ID_Ubicacion;

    ROLLBACK TRANSACTION;
    PRINT N'Prueba de traslado exitosa revertida: la base queda sin cambios.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    PRINT CONCAT(N'La prueba de traslado exitoso no pudo completarse: ', ERROR_MESSAGE());
END CATCH;
GO

/* ================================================================
   PRUEBA 5: traslado con stock insuficiente (debe fallar y dejar log ERROR)
   ================================================================ */
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_RegistrarTrasladoReposicion
        @ID_Producto = 133,
        @Cantidad = 2147483647,
        @ID_Empleado = 2,
        @ID_UbicacionOrigen = 2,
        @ID_UbicacionDestino = 1,
        @Motivo = N'Prueba controlada de error por stock insuficiente';

    COMMIT TRANSACTION;
    PRINT N'ADVERTENCIA: la prueba esperaba stock insuficiente, pero el traslado se ejecuto.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS CodigoErrorEsperado,
           ERROR_MESSAGE() AS MensajeErrorEsperado;
    IF XACT_STATE() = 1
        COMMIT TRANSACTION; -- conserva el registro ERROR guardado por el procedimiento
    ELSE IF XACT_STATE() = -1
        ROLLBACK TRANSACTION;
END CATCH;
GO

/* Resultado final: deben aparecer tres registros ERROR: venta por stock insuficiente,
   venta por descuento invalido y traslado por stock insuficiente. Los registros EXITO
   de las pruebas 1 y 4 se revirtieron intencionalmente. */
SELECT TOP (20)
    ID_Log, NombreProcedimiento, Estado, CodigoError,
    MensajeError, UsuarioBD, FechaEjecucion
FROM dbo.Log_Procedimientos
ORDER BY ID_Log DESC;
GO
