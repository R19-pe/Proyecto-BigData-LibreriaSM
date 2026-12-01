-- PASO 3 | Paso3_05_Diagnostico_Ruta_Backup_y_Servicio.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

/* Ruta predeterminada de BACKUP */
SELECT CAST(
    SERVERPROPERTY('InstanceDefaultBackupPath')
    AS NVARCHAR(4000)
) AS RutaPredeterminadaBackup;
GO
/* Servicio y cuenta de ejecución */
SELECT
    servicename AS ServicioSQL,
    service_account AS CuentaServicio,
    status_desc AS EstadoServicio
FROM sys.dm_server_services
WHERE servicename = 'SQL Server (SQLEXPRESS)';
GO
/* Archivos físicos de la base */
USE LibreriaEstand01;
GO
SELECT
    name AS NombreLogico,
    physical_name AS RutaFisica,
    type_desc AS TipoArchivo
FROM sys.database_files;
GO
