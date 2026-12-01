-- PASO 3 | Paso3_04_Usuarios_Prueba_y_Verificacion_Permisos.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE LibreriaEstand01;
GO
/* Crear usuarios de prueba sin LOGIN */
IF DATABASE_PRINCIPAL_ID('prueba_Administrador') IS NULL
    CREATE USER prueba_Administrador WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('prueba_Analista') IS NULL
    CREATE USER prueba_Analista WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID('prueba_Auditor') IS NULL
    CREATE USER prueba_Auditor WITHOUT LOGIN;
GO
/* Asignar cada usuario a su rol, evitando duplicar membresias */
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID('rol_Administrador')
      AND member_principal_id = DATABASE_PRINCIPAL_ID('prueba_Administrador')
)
    ALTER ROLE rol_Administrador ADD MEMBER prueba_Administrador;
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID('rol_AnalistaDatos')
      AND member_principal_id = DATABASE_PRINCIPAL_ID('prueba_Analista')
)
    ALTER ROLE rol_AnalistaDatos ADD MEMBER prueba_Analista;
IF NOT EXISTS (
    SELECT 1 FROM sys.database_role_members
    WHERE role_principal_id = DATABASE_PRINCIPAL_ID('rol_Auditor')
      AND member_principal_id = DATABASE_PRINCIPAL_ID('prueba_Auditor')
)
    ALTER ROLE rol_Auditor ADD MEMBER prueba_Auditor;
GO
/* Prueba del administrador */
EXECUTE AS USER = 'prueba_Administrador';
SELECT 'Administrador' AS UsuarioPrueba,
    HAS_PERMS_BY_NAME(DB_NAME(), 'DATABASE', 'CONTROL')
    AS ControlTotalBaseDatos;
REVERT;
GO
/* Prueba del analista */
EXECUTE AS USER = 'prueba_Analista';
SELECT 'Analista' AS UsuarioPrueba,
    HAS_PERMS_BY_NAME('dbo.Productos', 'OBJECT', 'SELECT') AS LeerProductos,
    HAS_PERMS_BY_NAME('dbo.Clientes', 'OBJECT', 'SELECT') AS LeerClientes,
    HAS_PERMS_BY_NAME('dbo.Productos', 'OBJECT', 'UPDATE') AS ModificarProductos,
    HAS_PERMS_BY_NAME('dbo.Ventas', 'OBJECT', 'SELECT',
        'MontoTotal', 'COLUMN') AS LeerMontoVenta,
    HAS_PERMS_BY_NAME('dbo.Ventas', 'OBJECT', 'SELECT',
        'ID_Cliente', 'COLUMN') AS LeerIDCliente;
REVERT;
GO
/* Prueba del auditor */
EXECUTE AS USER = 'prueba_Auditor';
SELECT 'Auditor' AS UsuarioPrueba,
    HAS_PERMS_BY_NAME('dbo.Auditoria_Productos', 'OBJECT', 'SELECT')
        AS LeerAuditoriaProductos,
    HAS_PERMS_BY_NAME('dbo.Log_Procedimientos', 'OBJECT', 'SELECT')
        AS LeerLogProcedimientos,
    HAS_PERMS_BY_NAME('dbo.Clientes', 'OBJECT', 'SELECT') AS LeerClientes,
    HAS_PERMS_BY_NAME('dbo.Auditoria_Productos', 'OBJECT', 'UPDATE')
        AS ModificarAuditoria;
REVERT;
GO
/* Verificar pertenencia a roles */
SELECT R.name AS Rol, U.name AS UsuarioPrueba
FROM sys.database_role_members RM
INNER JOIN sys.database_principals R
    ON RM.role_principal_id = R.principal_id
INNER JOIN sys.database_principals U
    ON RM.member_principal_id = U.principal_id
WHERE U.name LIKE 'prueba_%'
ORDER BY R.name;
GO
