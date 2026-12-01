-- PASO 2 | Paso2_15_Crear_SP_RegistrarVentaConInventario.sql
-- Implementa dbo.usp_RegistrarVentaConInventario descrito en el informe.
--
-- DISENO DE PARAMETROS (el informe no especifica una firma original):
--   @Detalles: conjunto de productos, cantidades y descuentos monetarios.
--   @ID_Empleado: empleado que registra la venta.
--   @CanalVenta: 'Presencial' o 'WhatsApp'.
--   @ID_Cliente: opcional; NULL permite una venta no identificada.
--   @ID_UbicacionVenta: por defecto 1 (Estand 01, segun las evidencias del proyecto).
--   @Fecha y @HoraAprox: opcionales; por defecto toman la fecha/hora local.
--
-- El precio unitario se obtiene de dbo.Productos.PrecioVenta para evitar que
-- el cliente de la aplicacion envie un precio distinto al registrado.
-- El trigger TR_Actualizar_Inventario_Movimientos realiza la actualizacion real
-- del stock al insertar las salidas por venta.

USE LibreriaEstand01;
GO

CREATE OR ALTER PROCEDURE dbo.usp_RegistrarVentaConInventario
    @Detalles dbo.TVP_DetalleVenta READONLY,
    @ID_Empleado INT,
    @CanalVenta NVARCHAR(20) = N'Presencial',
    @ID_Cliente INT = NULL,
    @ID_UbicacionVenta INT = 1,
    @Fecha DATE = NULL,
    @HoraAprox TIME(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT OFF;

    DECLARE
        @PropietariaTransaccion BIT = 0,
        @SavepointInicio BIT = 0,
        @SavepointDetalle BIT = 0,
        @ID_Venta INT = NULL,
        @FechaOperacion DATE,
        @HoraOperacion TIME(0),
        @Dia NVARCHAR(15),
        @MontoTotal DECIMAL(10,2),
        @CodigoError INT,
        @MensajeError NVARCHAR(2048);

    BEGIN TRY
        -- La rutina puede ejecutarse sola o dentro de una transaccion del llamador.
        IF @@TRANCOUNT = 0
        BEGIN
            BEGIN TRANSACTION;
            SET @PropietariaTransaccion = 1;
        END
        ELSE
        BEGIN
            SAVE TRANSACTION sp_InicioVenta;
            SET @SavepointInicio = 1;
        END;

        SET @FechaOperacion = COALESCE(@Fecha, CONVERT(DATE, SYSDATETIME()));
        SET @HoraOperacion = COALESCE(@HoraAprox, CONVERT(TIME(0), SYSDATETIME()));

        -- Obtener el dia en espanol sin depender de SET LANGUAGE / DATEFIRST.
        SET @Dia = CASE (DATEDIFF(DAY, CONVERT(DATE, '19000101', 112), @FechaOperacion) % 7)
            WHEN 0 THEN N'Lunes'
            WHEN 1 THEN N'Martes'
            WHEN 2 THEN N'Miércoles'
            WHEN 3 THEN N'Jueves'
            WHEN 4 THEN N'Viernes'
            WHEN 5 THEN N'Sabado'
            ELSE N'Domingo'
        END;

        IF NOT EXISTS (SELECT 1 FROM @Detalles)
        BEGIN
            ;THROW 51001, N'La venta debe contener al menos un producto.', 1;
        END;

        IF @CanalVenta IS NULL OR @CanalVenta NOT IN (N'Presencial', N'WhatsApp')
        BEGIN
            ;THROW 51002, N'Canal de venta no valido. Use Presencial o WhatsApp.', 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1 FROM dbo.Usuarios_Empleados
            WHERE ID_Empleado = @ID_Empleado
        )
        BEGIN
            ;THROW 51003, N'El empleado indicado no existe.', 1;
        END;

        IF @ID_Cliente IS NOT NULL
           AND NOT EXISTS (SELECT 1 FROM dbo.Clientes WHERE ID_Cliente = @ID_Cliente)
        BEGIN
            ;THROW 51004, N'El cliente indicado no existe.', 1;
        END;

        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.Ubicaciones
            WHERE ID_Ubicacion = @ID_UbicacionVenta
              AND NombreUbicacion LIKE N'%Estand 01%'
        )
        BEGIN
            ;THROW 51005, N'La ubicacion de venta no corresponde al Estand 01. Revise @ID_UbicacionVenta.', 1;
        END;

        IF EXISTS
        (
            SELECT 1
            FROM @Detalles AS D
            LEFT JOIN dbo.Productos AS P WITH (UPDLOCK, HOLDLOCK)
                ON P.ID_Producto = D.ID_Producto
            WHERE P.ID_Producto IS NULL
        )
        BEGIN
            ;THROW 51006, N'Uno o mas productos de la venta no existen.', 1;
        END;

        IF EXISTS
        (
            SELECT 1
            FROM @Detalles AS D
            INNER JOIN dbo.Productos AS P WITH (UPDLOCK, HOLDLOCK)
                ON P.ID_Producto = D.ID_Producto
            WHERE D.Descuento > (D.Cantidad * P.PrecioVenta)
        )
        BEGIN
            ;THROW 51007, N'El descuento de una linea no puede superar su importe bruto.', 1;
        END;

        -- Validacion previa para dar un mensaje claro. El trigger vuelve a validar
        -- el stock al insertar los movimientos, protegiendo tambien la integridad.
        IF EXISTS
        (
            SELECT 1
            FROM @Detalles AS D
            LEFT JOIN dbo.Inventario_Stock AS S WITH (UPDLOCK, HOLDLOCK)
                ON S.ID_Producto = D.ID_Producto
               AND S.ID_Ubicacion = @ID_UbicacionVenta
            WHERE ISNULL(S.Stock, 0) < D.Cantidad
        )
        BEGIN
            ;THROW 51008, N'Stock insuficiente en el Estand 01 para uno o mas productos.', 1;
        END;

        SELECT @MontoTotal = CONVERT(DECIMAL(10,2), SUM(
            CONVERT(DECIMAL(18,2), (D.Cantidad * P.PrecioVenta) - D.Descuento)
        ))
        FROM @Detalles AS D
        INNER JOIN dbo.Productos AS P
            ON P.ID_Producto = D.ID_Producto;

        -- Cabecera de venta. Se inserta antes del punto de guardado documentado.
        INSERT INTO dbo.Ventas
        (
            Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal
        )
        VALUES
        (
            @FechaOperacion, @Dia, @HoraOperacion, @ID_Cliente,
            @CanalVenta, @ID_Empleado, @MontoTotal
        );

        SET @ID_Venta = CONVERT(INT, SCOPE_IDENTITY());

        -- Si falla el detalle o el movimiento y existe una transaccion externa,
        -- el CATCH vuelve a este punto y elimina despues la cabecera creada.
        SAVE TRANSACTION sp_AntesDetalleVenta;
        SET @SavepointDetalle = 1;

        INSERT INTO dbo.Detalle_Venta
        (
            ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal
        )
        SELECT
            @ID_Venta,
            D.ID_Producto,
            D.Cantidad,
            P.PrecioVenta,
            D.Descuento,
            CONVERT(DECIMAL(10,2), (D.Cantidad * P.PrecioVenta) - D.Descuento)
        FROM @Detalles AS D
        INNER JOIN dbo.Productos AS P
            ON P.ID_Producto = D.ID_Producto;

        -- Una salida por producto. El trigger descuenta el stock por ubicacion.
        INSERT INTO dbo.Movimientos_Inventario
        (
            ID_Producto, TipoMovimiento, Cantidad, Fecha,
            ID_UbicacionOrigen, ID_Empleado, Motivo
        )
        SELECT
            D.ID_Producto,
            N'Salida por venta',
            D.Cantidad,
            @FechaOperacion,
            @ID_UbicacionVenta,
            @ID_Empleado,
            LEFT(CONCAT(N'Venta #', @ID_Venta, N' registrada por procedimiento almacenado'), 200)
        FROM @Detalles AS D;

        INSERT INTO dbo.Log_Procedimientos
        (
            NombreProcedimiento, Estado, CodigoError, MensajeError, UsuarioBD, FechaEjecucion
        )
        VALUES
        (
            N'usp_RegistrarVentaConInventario', N'EXITO', NULL,
            CONCAT(N'Venta registrada. ID_Venta=', @ID_Venta,
                   N'; lineas=', (SELECT COUNT(*) FROM @Detalles)),
            USER_NAME(), SYSDATETIME()
        );

        IF @PropietariaTransaccion = 1
            COMMIT TRANSACTION;

        SELECT
            @ID_Venta AS ID_Venta,
            @MontoTotal AS MontoTotal,
            (SELECT COUNT(*) FROM @Detalles) AS LineasRegistradas,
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
                -- Si la rutina inicio la transaccion, deshace toda la venta.
                ROLLBACK TRANSACTION;
            END
            ELSE IF @SavepointDetalle = 1
            BEGIN
                ROLLBACK TRANSACTION sp_AntesDetalleVenta;
                IF @ID_Venta IS NOT NULL
                    DELETE FROM dbo.Ventas WHERE ID_Venta = @ID_Venta;
            END
            ELSE IF @SavepointInicio = 1
            BEGIN
                ROLLBACK TRANSACTION sp_InicioVenta;
            END;
        END
        ELSE IF XACT_STATE() = -1 AND @PropietariaTransaccion = 1
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        -- En una transaccion externa que quede no confirmable (XACT_STATE=-1),
        -- SQL Server no permite insertar el log: el llamador debe hacer ROLLBACK.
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
                    N'usp_RegistrarVentaConInventario', N'ERROR',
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

PRINT N'Procedimiento dbo.usp_RegistrarVentaConInventario creado o actualizado.';
GO
