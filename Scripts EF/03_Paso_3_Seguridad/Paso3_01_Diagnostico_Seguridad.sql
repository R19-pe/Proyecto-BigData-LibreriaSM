-- PASO 3 | Paso3_01_Diagnostico_Seguridad.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
/* Roles existentes */
SELECT
    name AS NombreRol,
    is_fixed_role AS EsRolDelSistema,
    create_date AS FechaCreacion
FROM sys.database_principals
WHERE type = 'R'
ORDER BY name;
GO
/* Usuarios/principales existentes */
SELECT
    name AS NombreUsuario,
    type_desc AS TipoUsuario,
    default_schema_name AS EsquemaPredeterminado
FROM sys.database_principals
WHERE principal_id > 4
ORDER BY name;
GO
/* Asignaciones de roles */
SELECT
    R.name AS NombreRol,
    U.name AS UsuarioAsignado
FROM sys.database_role_members RM
INNER JOIN sys.database_principals R
    ON RM.role_principal_id = R.principal_id
INNER JOIN sys.database_principals U
    ON RM.member_principal_id = U.principal_id
ORDER BY R.name, U.name;
GO
/* Modelo de recuperacion */
SELECT
    name AS BaseDatos,
    state_desc AS Estado,
    recovery_model_desc AS ModeloRecuperacion
FROM sys.databases
WHERE database_id = DB_ID();
GO
