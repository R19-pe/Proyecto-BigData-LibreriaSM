-- PASO 2 | Paso2_17_Verificar_Procedimientos_y_Log.sql
-- Comprueba la existencia de los procedimientos, el tipo TVP y la bitacora.

USE LibreriaEstand01;
GO

SELECT
    name AS NombreProcedimiento,
    type_desc AS TipoObjeto,
    create_date AS FechaCreacion,
    modify_date AS FechaModificacion
FROM sys.procedures
WHERE name IN
(
    N'usp_RegistrarVentaConInventario',
    N'usp_RegistrarTrasladoReposicion'
)
ORDER BY name;
GO

SELECT
    SCHEMA_NAME(schema_id) AS Esquema,
    name AS NombreTipo,
    is_table_type AS EsTipoTabla
FROM sys.types
WHERE name = N'TVP_DetalleVenta';
GO

SELECT
    OBJECT_SCHEMA_NAME(object_id) AS Esquema,
    name AS NombreTabla
FROM sys.tables
WHERE name = N'Log_Procedimientos';
GO

SELECT TOP (20)
    ID_Log,
    NombreProcedimiento,
    Estado,
    CodigoError,
    MensajeError,
    UsuarioBD,
    FechaEjecucion
FROM dbo.Log_Procedimientos
ORDER BY ID_Log DESC;
GO
