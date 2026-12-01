-- PASO 2 | Paso2_16_Crear_SP_RegistrarTrasladoReposicion.sql
-- Implementa dbo.usp_RegistrarTrasladoReposicion descrito en el informe.
-- Los valores por defecto de ubicacion siguen la evidencia: origen 2 (Estand 41)
-- y destino 1 (Estand 01). Si los IDs difieren en otra instancia, cambie los parametros.
-- El trigger TR_Actualizar_Inventario_Movimientos actualiza ambas ubicaciones.

USE LibreriaEstand01;
GO

CREATE OR ALTER PROCEDURE dbo.usp_RegistrarTrasladoReposicion
    @ID_Producto INT,
    @Cantidad INT,
    @ID_Empleado INT,
    @ID_UbicacionOrigen INT = 2,
    @ID_UbicacionDestino INT = 1,
    @Fecha DATE = NULL,
    @Motivo NVARCHAR(200) = N'Reposicion desde almacen Estand 41 hacia Estand 01'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE
        @PropietariaTransaccion BIT = 0,
        @SavepointInicio BIT = 0,
        @SavepointTraslado BIT = 0,
        @FechaOperacion DATE,
        @StockOrigen INT,
        @NombreOrigen NVARCHAR(60),
        @NombreDestino NVARCHAR(60),
        @ID_Movimiento INT = NULL,
        @CodigoError INT,
        @MensajeError NVARCHAR(2048);

    BEGIN TRY
        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @PropietariaTransaccion = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_InicioTraslado;
            SET @SavepointInicio = 1;
        END;

        SET @FechaOperacion = COALESCE(@Fecha, CONVERT(DATE, SYSDATETIME()));

        IF @Cantidad IS NULL OR @Cantidad <= 0
        BEGIN
            ;THROW 51101, N'La cantidad del traslado debe ser mayor que cero.', 1;
        END;

        IF @ID_UbicacionOrigen = @ID_UbicacionDestino
        BEGIN
            ;THROW 51102, N'El origen y el destino del traslado deben ser distintos.', 1;
        END;

        IF NOT EXISTS (SELECT 1 FROM dbo.Productos WHERE ID_Producto = @ID_Producto)
        BEGIN
            ;THROW 51103, N'El producto indicado no existe.', 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1 FROM dbo.Usuarios_Empleados
            WHERE ID_Empleado = @ID_Empleado
        )
        BEGIN
            ;THROW 51104, N'El empleado indicado no existe.', 1;
        END;

        SELECT @NombreOrigen = NombreUbicacion
        FROM dbo.Ubicaciones WITH (UPDLOCK, HOLDLOCK)
        WHERE ID_Ubicacion = @ID_UbicacionOrigen;

        SELECT @NombreDestino = NombreUbicacion
        FROM dbo.Ubicaciones WITH (UPDLOCK, HOLDLOCK)
        WHERE ID_Ubicacion = @ID_UbicacionDestino;

        IF @NombreOrigen IS NULL OR @NombreDestino IS NULL
        BEGIN
            ;THROW 51105, N'El origen o el destino no existe en dbo.Ubicaciones.', 1;
        END;

        -- Este procedimiento representa la reposicion definida en el informe:
        -- salida desde Estand 41 y entrada en Estand 01.
        IF @NombreOrigen NOT LIKE N'%Estand 41%'
           OR @NombreDestino NOT LIKE N'%Estand 01%'
        BEGIN
            ;THROW 51107, N'La reposicion debe realizarse desde Estand 41 hacia Estand 01.', 1;
        END;

        SELECT @StockOrigen = Stock
        FROM dbo.Inventario_Stock WITH (UPDLOCK, HOLDLOCK)
        WHERE ID_Producto = @ID_Producto
          AND ID_Ubicacion = @ID_UbicacionOrigen;

        IF ISNULL(@StockOrigen, 0) < @Cantidad
        BEGIN
            ;THROW 51106, N'Stock insuficiente en la ubicacion de origen para realizar el traslado.', 1;
        END;

        -- Punto de control solicitado para la operacion de reposicion.
        SAVE TRANSACTION sp_PuntoControlTraslado;
        SET @SavepointTraslado = 1;

        INSERT INTO dbo.Movimientos_Inventario
        (
            ID_Producto, TipoMovimiento, Cantidad, Fecha,
            ID_UbicacionOrigen, ID_UbicacionDestino, ID_Empleado, Motivo
        )
        VALUES
        (
            @ID_Producto, N'Traslado', @Cantidad, @FechaOperacion,
            @ID_UbicacionOrigen, @ID_UbicacionDestino, @ID_Empleado, @Motivo
        );

        SET @ID_Movimiento = CONVERT(INT, SCOPE_IDENTITY());

        INSERT INTO dbo.Log_Procedimientos
        (
            NombreProcedimiento, Estado, CodigoError, MensajeError, UsuarioBD, FechaEjecucion
        )
        VALUES
        (
            N'usp_RegistrarTrasladoReposicion', N'EXITO', NULL,
            CONCAT(N'Traslado registrado. ID_Movimiento=', @ID_Movimiento,
                   N'; producto=', @ID_Producto,
                   N'; cantidad=', @Cantidad,
                   N'; origen=', @NombreOrigen,
                   N'; destino=', @NombreDestino),
            USER_NAME(), SYSDATETIME()
        );

        IF @PropietariaTransaccion = 1
            COMMIT TRANSACTION;

        SELECT
            @ID_Movimiento AS ID_Movimiento,
            @ID_Producto AS ID_Producto,
            @Cantidad AS Cantidad,
            @NombreOrigen AS UbicacionOrigen,
            @NombreDestino AS UbicacionDestino,
            N'EXITO' AS Estado;
    END TRY
    BEGIN CATCH
        SELECT
            @CodigoError = ERROR_NUMBER(),
            @MensajeError = ERROR_MESSAGE();

        IF XACT_STATE() = 1
        BEGIN
            IF @PropietariaTransaccion = 1
            BEGIN
                ROLLBACK TRANSACTION;
            END
            ELSE IF @SavepointTraslado = 1
            BEGIN
                ROLLBACK TRANSACTION sp_PuntoControlTraslado;
            END
            ELSE IF @SavepointInicio = 1
            BEGIN
                ROLLBACK TRANSACTION sp_InicioTraslado;
            END;
        END
        ELSE IF XACT_STATE() = -1 AND @PropietariaTransaccion = 1
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        IF XACT_STATE() IN (0, 1)
        BEGIN
            BEGIN TRY
                INSERT INTO dbo.Log_Procedimientos
                (
                    NombreProcedimiento, Estado, CodigoError,
                    MensajeError, UsuarioBD, FechaEjecucion
                )
                VALUES
                (
                    N'usp_RegistrarTrasladoReposicion', N'ERROR',
                    @CodigoError, @MensajeError, USER_NAME(), SYSDATETIME()
                );
            END TRY
            BEGIN CATCH
                PRINT N'No fue posible guardar el error en dbo.Log_Procedimientos.';
            END CATCH;
        END;

        THROW;
    END CATCH;
END;
GO

PRINT N'Procedimiento dbo.usp_RegistrarTrasladoReposicion creado o actualizado.';
GO
