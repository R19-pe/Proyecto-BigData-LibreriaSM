-- PASO 2 | Paso2_05_Trigger_Actualizar_Inventario.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
CREATE OR ALTER TRIGGER dbo.TR_Actualizar_Inventario_Movimientos
ON dbo.Movimientos_Inventario
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    -- 1. Validar cantidades y ubicaciones
    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE
            (TipoMovimiento = N'Entrada por compra'
                AND (Cantidad <= 0 OR ID_UbicacionDestino IS NULL))
            OR
            (TipoMovimiento = N'Salida por venta'
                AND (Cantidad <= 0 OR ID_UbicacionOrigen IS NULL))
            OR
            (TipoMovimiento = N'Traslado'
                AND (Cantidad <= 0
                     OR ID_UbicacionOrigen IS NULL
                     OR ID_UbicacionDestino IS NULL
                     OR ID_UbicacionOrigen = ID_UbicacionDestino))
            OR
            (TipoMovimiento = N'Ajuste'
                AND (Cantidad = 0 OR ID_UbicacionOrigen IS NULL))
            OR
            (TipoMovimiento = N'Pérdida'
                AND (Cantidad >= 0 OR ID_UbicacionOrigen IS NULL))
    )
    BEGIN
        THROW 50001,
        N'Cantidad o ubicación inválida para el tipo de movimiento.',
        1;
    END;
    -- 2. Calcular variaciones del stock
    DECLARE @Cambios TABLE
    (
        ID_Producto INT,
        ID_Ubicacion INT,
        Variacion INT,
        PRIMARY KEY (ID_Producto, ID_Ubicacion)
    );
    INSERT INTO @Cambios
        (ID_Producto, ID_Ubicacion, Variacion)
    SELECT
        ID_Producto,
        ID_Ubicacion,
        SUM(Variacion)
    FROM
    (
        -- Entrada por compra
        SELECT
            ID_Producto,
            ID_UbicacionDestino AS ID_Ubicacion,
            Cantidad AS Variacion
        FROM inserted
        WHERE TipoMovimiento = N'Entrada por compra'
        UNION ALL
        -- Salida por venta
        SELECT
            ID_Producto,
            ID_UbicacionOrigen,
            -Cantidad
        FROM inserted
        WHERE TipoMovimiento = N'Salida por venta'
        UNION ALL
        -- Salida del origen por traslado
        SELECT
            ID_Producto,
            ID_UbicacionOrigen,
            -Cantidad
        FROM inserted
        WHERE TipoMovimiento = N'Traslado'
        UNION ALL
        -- Entrada al destino por traslado
        SELECT
            ID_Producto,
            ID_UbicacionDestino,
            Cantidad
        FROM inserted
        WHERE TipoMovimiento = N'Traslado'
        UNION ALL
        -- Ajuste: cantidad positiva o negativa
        SELECT
            ID_Producto,
            ID_UbicacionOrigen,
            Cantidad
        FROM inserted
        WHERE TipoMovimiento = N'Ajuste'
        UNION ALL
        -- Pérdida: cantidad negativa
        SELECT
            ID_Producto,
            ID_UbicacionOrigen,
            Cantidad
        FROM inserted
        WHERE TipoMovimiento = N'Pérdida'
    ) AS Operaciones
    GROUP BY ID_Producto, ID_Ubicacion;
    -- 3. Verificar que no se produzca stock negativo
    IF EXISTS
    (
        SELECT 1
        FROM @Cambios C
        LEFT JOIN dbo.Inventario_Stock S
            WITH (UPDLOCK, HOLDLOCK)
            ON S.ID_Producto = C.ID_Producto
            AND S.ID_Ubicacion = C.ID_Ubicacion
        WHERE ISNULL(S.Stock, 0) + C.Variacion < 0
    )
    BEGIN
        THROW 50002,
        N'Operación cancelada: stock insuficiente.',
        1;
    END;
    -- 4. Crear registros de stock que no existan
    INSERT INTO dbo.Inventario_Stock
        (ID_Producto, ID_Ubicacion, Stock)
    SELECT
        C.ID_Producto,
        C.ID_Ubicacion,
        0
    FROM @Cambios C
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM dbo.Inventario_Stock S
        WHERE S.ID_Producto = C.ID_Producto
          AND S.ID_Ubicacion = C.ID_Ubicacion
    );
    -- 5. Actualizar los registros existentes
    UPDATE S
    SET S.Stock = S.Stock + C.Variacion
    FROM dbo.Inventario_Stock S
    INNER JOIN @Cambios C
        ON S.ID_Producto = C.ID_Producto
        AND S.ID_Ubicacion = C.ID_Ubicacion;
END;
GO
