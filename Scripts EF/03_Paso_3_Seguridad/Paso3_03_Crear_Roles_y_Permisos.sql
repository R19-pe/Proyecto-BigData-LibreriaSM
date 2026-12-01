-- PASO 3 | Paso3_03_Crear_Roles_y_Permisos.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
/* 1. Crear los tres roles */
IF DATABASE_PRINCIPAL_ID('rol_Administrador') IS NULL
    CREATE ROLE rol_Administrador;
GO
IF DATABASE_PRINCIPAL_ID('rol_AnalistaDatos') IS NULL
    CREATE ROLE rol_AnalistaDatos;
GO
IF DATABASE_PRINCIPAL_ID('rol_Auditor') IS NULL
    CREATE ROLE rol_Auditor;
GO
/* 2. Permisos del administrador */
GRANT CONTROL ON DATABASE::LibreriaEstand01
TO rol_Administrador;
GO
/* 3. Permisos del analista */
GRANT SELECT ON OBJECT::dbo.Categorias TO rol_AnalistaDatos;
GRANT SELECT ON OBJECT::dbo.Productos TO rol_AnalistaDatos;
GRANT SELECT ON OBJECT::dbo.Ubicaciones TO rol_AnalistaDatos;
GRANT SELECT ON OBJECT::dbo.Inventario TO rol_AnalistaDatos;
GRANT SELECT ON OBJECT::dbo.Inventario_Stock TO rol_AnalistaDatos;
GRANT SELECT ON OBJECT::dbo.Detalle_Venta TO rol_AnalistaDatos;
GRANT SELECT
(
    ID_Venta, Fecha, Dia, HoraAprox, CanalVenta, MontoTotal
)
ON OBJECT::dbo.Ventas TO rol_AnalistaDatos;
GRANT SELECT
(
    ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad,
    Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, Motivo
)
ON OBJECT::dbo.Movimientos_Inventario TO rol_AnalistaDatos;
GO
/* 4. Permisos del auditor */
GRANT SELECT ON OBJECT::dbo.Auditoria_Productos TO rol_Auditor;
-- La bitacora de procedimientos se crea en el Paso 2 y completa la trazabilidad.
GRANT SELECT ON OBJECT::dbo.Log_Procedimientos TO rol_Auditor;
GRANT SELECT ON OBJECT::dbo.Movimientos_Inventario TO rol_Auditor;
GRANT SELECT
(
    ID_Venta, Fecha, Dia, HoraAprox, CanalVenta, MontoTotal
)
ON OBJECT::dbo.Ventas TO rol_Auditor;
GRANT SELECT ON OBJECT::dbo.Detalle_Venta TO rol_Auditor;
GRANT VIEW DEFINITION ON OBJECT::dbo.Auditoria_Productos
TO rol_Auditor;
GRANT VIEW DEFINITION ON OBJECT::dbo.Log_Procedimientos
TO rol_Auditor;
GO
/* 5. Denegar modificaciones al analista y auditor */
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo
TO rol_AnalistaDatos;
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo
TO rol_Auditor;
GO
/* 6. Verificar roles creados */
SELECT name AS NombreRol, type_desc AS Tipo
FROM sys.database_principals
WHERE name IN (
    'rol_Administrador', 'rol_AnalistaDatos', 'rol_Auditor'
);
GO
/* 7. Verificar permisos asignados */
SELECT
    USER_NAME(P.grantee_principal_id) AS NombreRol,
    P.permission_name AS Permiso,
    P.state_desc AS Estado,
    OBJECT_NAME(P.major_id) AS Objeto
FROM sys.database_permissions P
WHERE P.grantee_principal_id IN (
    DATABASE_PRINCIPAL_ID('rol_Administrador'),
    DATABASE_PRINCIPAL_ID('rol_AnalistaDatos'),
    DATABASE_PRINCIPAL_ID('rol_Auditor')
)
ORDER BY NombreRol, Objeto, Permiso;
GO
