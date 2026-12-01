-- PASO 2 | Paso2_14_Crear_Tipo_DetalleVenta.sql
-- Tipo de tabla para enviar varios productos en una sola llamada al procedimiento.
-- Cada producto aparece una sola vez por venta, coherente con la restriccion
-- UNIQUE (ID_Venta, ID_Producto) documentada para dbo.Detalle_Venta.
-- Descuento representa un importe monetario aplicado a la linea, no un porcentaje.

USE LibreriaEstand01;
GO

IF TYPE_ID(N'dbo.TVP_DetalleVenta') IS NULL
BEGIN
    EXEC(N'
        CREATE TYPE dbo.TVP_DetalleVenta AS TABLE
        (
            ID_Producto INT NOT NULL PRIMARY KEY,
            Cantidad INT NOT NULL CHECK (Cantidad > 0),
            Descuento DECIMAL(10,2) NOT NULL CHECK (Descuento >= 0)
        );
    ');
END;
GO

PRINT N'Tipo dbo.TVP_DetalleVenta creado o verificado.';
GO
