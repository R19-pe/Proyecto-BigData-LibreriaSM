-- PASO 3 | Paso3_06_Respaldo_Completo_FULL.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE master;
GO
DECLARE @Directorio NVARCHAR(4000);
DECLARE @Archivo NVARCHAR(4000);
DECLARE @FechaHora NVARCHAR(30);
SET @Directorio = CONVERT(
    NVARCHAR(4000), SERVERPROPERTY('InstanceDefaultBackupPath')
);
IF @Directorio IS NULL
    THROW 51000, 'No se pudo obtener el directorio de respaldos.', 1;
IF RIGHT(@Directorio, 1) <> N'\'
    SET @Directorio = @Directorio + N'\';
SET @FechaHora =
    CONVERT(CHAR(8), GETDATE(), 112) + N'_' +
    REPLACE(CONVERT(CHAR(8), GETDATE(), 108), ':', '');
SET @Archivo = @Directorio +
    N'LibreriaEstand01_FULL_' + @FechaHora + N'.bak';
BEGIN TRY
    BACKUP DATABASE LibreriaEstand01
    TO DISK = @Archivo
    WITH INIT, CHECKSUM, STATS = 10;
    PRINT 'RESPALDO FULL COMPLETADO.';
    RESTORE VERIFYONLY
    FROM DISK = @Archivo
    WITH CHECKSUM;
    PRINT 'VERIFICACION DEL RESPALDO COMPLETADA.';
    SELECT @Archivo AS ArchivoGenerado,
           'FULL' AS TipoRespaldo,
           'Verificado' AS Estado;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS NumeroError,
           ERROR_MESSAGE() AS DescripcionError;
    THROW;
END CATCH;
GO
