-- PASO 4 | Consulta de correspondencia de productos en SQL Server.

USE LibreriaEstand01;
GO

SELECT
    ID_Producto,
    Codigo,
    NombreProducto,
    ID_Categoria
FROM dbo.Productos
WHERE Codigo IN (
    'UTE-ESC-001',
    'UTE-ESC-010',
    'PIB-JUE-001',
    'PAP-MIC-008'
)
ORDER BY ID_Producto;
GO
