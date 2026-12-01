-- PASO 2 | Paso2_10_Crear_Funcion_Consultar_Stock.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
CREATE OR ALTER FUNCTION dbo.fn_ConsultarStockProducto
(
    @ID_Producto INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        P.ID_Producto,
        P.Codigo,
        P.NombreProducto,
        U.ID_Ubicacion,
        U.NombreUbicacion,
        ISNULL(S.Stock, 0) AS Stock,
        SUM(ISNULL(S.Stock, 0)) OVER (
            PARTITION BY P.ID_Producto
        ) AS StockTotal
    FROM dbo.Productos P
    CROSS JOIN dbo.Ubicaciones U
    LEFT JOIN dbo.Inventario_Stock S
        ON S.ID_Producto = P.ID_Producto
        AND S.ID_Ubicacion = U.ID_Ubicacion
    WHERE P.ID_Producto = @ID_Producto
);
GO
