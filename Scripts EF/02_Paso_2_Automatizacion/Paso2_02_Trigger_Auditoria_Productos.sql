-- PASO 2 | Paso2_02_Trigger_Auditoria_Productos.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
CREATE OR ALTER TRIGGER dbo.TR_Auditoria_Productos
ON dbo.Productos
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Auditoria_Productos
    (
        ID_Producto,
        Codigo,
        TipoOperacion,
        NombreAnterior,
        NombreNuevo,
        PrecioAnterior,
        PrecioNuevo,
        UsuarioSQL,
        Equipo,
        Aplicacion
    )
    SELECT
        COALESCE(i.ID_Producto, d.ID_Producto),
        COALESCE(i.Codigo, d.Codigo),
        CASE
            WHEN d.ID_Producto IS NULL THEN 'INSERT'
            WHEN i.ID_Producto IS NULL THEN 'DELETE'
            ELSE 'UPDATE'
        END,
        d.NombreProducto,
        i.NombreProducto,
        d.PrecioVenta,
        i.PrecioVenta,
        SUSER_SNAME(),
        HOST_NAME(),
        APP_NAME()
    FROM inserted i
    FULL OUTER JOIN deleted d
        ON i.ID_Producto = d.ID_Producto
    WHERE
        d.ID_Producto IS NULL
        OR i.ID_Producto IS NULL
        OR EXISTS
        (
            SELECT i.NombreProducto, i.PrecioVenta
            EXCEPT
            SELECT d.NombreProducto, d.PrecioVenta
        );
END;
GO
