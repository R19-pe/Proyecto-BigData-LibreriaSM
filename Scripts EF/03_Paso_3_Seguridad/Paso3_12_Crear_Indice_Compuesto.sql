-- PASO 3 | Paso3_12_Crear_Indice_Compuesto.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_Movimientos_Producto_Fecha'
      AND object_id = OBJECT_ID('dbo.Movimientos_Inventario')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Movimientos_Producto_Fecha
    ON dbo.Movimientos_Inventario
    (
        ID_Producto ASC,
        Fecha DESC,
        ID_Movimiento DESC
    )
    INCLUDE
    (
        TipoMovimiento,
        Cantidad,
        ID_UbicacionOrigen,
        ID_UbicacionDestino
    );
    PRINT 'Indice creado correctamente.';
END
ELSE
BEGIN
    PRINT 'El indice ya existe.';
END;
GO
