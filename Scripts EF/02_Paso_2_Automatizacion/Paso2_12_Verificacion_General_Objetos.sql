-- PASO 2 | Paso2_12_Verificacion_General_Objetos.sql
-- VERIFICACION PARCIAL: objetos creados hasta el Paso 2.11.
-- Este archivo se ejecuta ANTES de crear Log_Procedimientos y los procedimientos.
-- La verificacion final de esos objetos se realiza en Paso2_17.

USE LibreriaEstand01;
GO

SET NOCOUNT ON;

-- 1. Estado de los dos triggers creados en los pasos anteriores.
SELECT
    T.name AS NombreTrigger,
    OBJECT_NAME(T.parent_id) AS TablaAsociada,
    CASE WHEN T.is_disabled = 0 THEN N'HABILITADO' ELSE N'DESHABILITADO' END AS Estado
FROM sys.triggers AS T
WHERE T.parent_id IN
(
    OBJECT_ID(N'dbo.Productos'),
    OBJECT_ID(N'dbo.Movimientos_Inventario')
)
AND T.name IN
(
    N'TR_Auditoria_Productos',
    N'TR_Actualizar_Inventario_Movimientos'
)
ORDER BY T.name;
GO

-- 2. Existencia de la tabla de auditoria y la funcion de consulta de stock.
SELECT N'dbo.Auditoria_Productos' AS Objeto,
       CASE WHEN OBJECT_ID(N'dbo.Auditoria_Productos', N'U') IS NULL
            THEN N'FALTA' ELSE N'OK' END AS Estado
UNION ALL
SELECT N'dbo.fn_ConsultarStockProducto',
       CASE WHEN OBJECT_ID(N'dbo.fn_ConsultarStockProducto') IS NULL
            THEN N'FALTA' ELSE N'OK' END;
GO

-- 3. Resumen de triggers esperados, sin consultar objetos que aun no se crean.
SELECT V.NombreEsperado,
       CASE WHEN T.object_id IS NULL THEN N'FALTA'
            WHEN T.is_disabled = 1 THEN N'DESHABILITADO'
            ELSE N'OK' END AS Estado
FROM (VALUES
    (N'TR_Auditoria_Productos'),
    (N'TR_Actualizar_Inventario_Movimientos')
) AS V(NombreEsperado)
LEFT JOIN sys.triggers AS T
    ON T.name = V.NombreEsperado
   AND T.parent_id IN
   (
       OBJECT_ID(N'dbo.Productos'),
       OBJECT_ID(N'dbo.Movimientos_Inventario')
   )
ORDER BY V.NombreEsperado;
GO

PRINT N'Verificacion de objetos base del Paso 2 finalizada. Continue con Paso2_13.';
GO
