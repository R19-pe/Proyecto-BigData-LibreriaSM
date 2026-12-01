-- PASO 3 | Paso3_09_Restaurar_Base_Prueba.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE master;
GO
SET NOCOUNT ON;
DECLARE @DiffID INT, @FullID INT;
DECLARE @DiffMediaID INT, @FullMediaID INT;
DECLARE @DiffBaseLSN NUMERIC(25,0);
DECLARE @DiffBaseGUID UNIQUEIDENTIFIER;
DECLARE @DiffFecha DATETIME;
DECLARE @FullPath NVARCHAR(4000), @DiffPath NVARCHAR(4000);
DECLARE @Moves NVARCHAR(MAX) = N'';
DECLARE @SQL NVARCHAR(MAX);
DECLARE @LogicalName NVARCHAR(128);
DECLARE @OriginalPhysical NVARCHAR(4000);
DECLARE @TargetPhysical NVARCHAR(4000);
DECLARE @Directory NVARCHAR(4000);
DECLARE @Extension NVARCHAR(30);
DECLARE @FileNumber INT;
DECLARE @Stamp CHAR(14);
DECLARE @PosSlash INT, @PosDot INT;
/* No sobrescribir una base de prueba existente */
IF DB_ID(N'LibreriaEstand01_PruebaRestore') IS NOT NULL
    THROW 52001, 'La base de prueba ya existe. No se sobrescribira.', 1;
/* Localizar el diferencial mas reciente */
SELECT TOP (1)
    @DiffID = backup_set_id,
    @DiffMediaID = media_set_id,
    @DiffBaseLSN = differential_base_lsn,
    @DiffBaseGUID = differential_base_guid,
    @DiffFecha = backup_start_date
FROM msdb.dbo.backupset
WHERE database_name = 'LibreriaEstand01'
  AND type = 'I'
ORDER BY backup_finish_date DESC;
IF @DiffID IS NULL
    THROW 52002, 'No se encontro un diferencial.', 1;
/* Localizar el FULL compatible */
SELECT TOP (1)
    @FullID = backup_set_id,
    @FullMediaID = media_set_id
FROM msdb.dbo.backupset
WHERE database_name = 'LibreriaEstand01'
  AND type = 'D'
  AND is_copy_only = 0
  AND checkpoint_lsn = @DiffBaseLSN
  AND backup_set_uuid = @DiffBaseGUID
  AND backup_finish_date < @DiffFecha
ORDER BY backup_finish_date DESC;
IF @FullID IS NULL
    THROW 52003, 'No se encontro el FULL compatible.', 1;
/* Obtener rutas de respaldo */
SELECT TOP (1) @FullPath = physical_device_name
FROM msdb.dbo.backupmediafamily
WHERE media_set_id = @FullMediaID
ORDER BY family_sequence_number;
SELECT TOP (1) @DiffPath = physical_device_name
FROM msdb.dbo.backupmediafamily
WHERE media_set_id = @DiffMediaID
ORDER BY family_sequence_number;
IF @FullPath IS NULL OR @DiffPath IS NULL
    THROW 52004, 'No se encontraron las rutas de respaldo.', 1;
SET @Stamp = CONVERT(CHAR(8), GETDATE(), 112)
    + REPLACE(CONVERT(CHAR(8), GETDATE(), 108), ':', '');
/* Crear MOVE para cada archivo logico del FULL */
DECLARE CursorArchivos CURSOR LOCAL FAST_FORWARD FOR
SELECT logical_name, physical_name, file_number
FROM msdb.dbo.backupfile
WHERE backup_set_id = @FullID
ORDER BY file_number;
OPEN CursorArchivos;
FETCH NEXT FROM CursorArchivos
INTO @LogicalName, @OriginalPhysical, @FileNumber;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @PosSlash = CHARINDEX('\', REVERSE(@OriginalPhysical));
    SET @PosDot = CHARINDEX('.', REVERSE(@OriginalPhysical));
    IF @PosSlash = 0 OR @PosDot = 0
        THROW 52005, 'No se pudo determinar la ruta del archivo.', 1;
    SET @Directory = LEFT(
        @OriginalPhysical,
        LEN(@OriginalPhysical) - @PosSlash + 1
    );
    SET @Extension = RIGHT(@OriginalPhysical, @PosDot);
    SET @TargetPhysical = @Directory
        + N'LibreriaEstand01_PruebaRestore_'
        + CONVERT(NVARCHAR(10), @FileNumber)
        + N'_' + @Stamp + @Extension;
    SET @Moves = @Moves + N', MOVE N'''
        + REPLACE(@LogicalName, '''', '''''')
        + N''' TO N'''
        + REPLACE(@TargetPhysical, '''', '''''') + N'''';
    FETCH NEXT FROM CursorArchivos
    INTO @LogicalName, @OriginalPhysical, @FileNumber;
END;
CLOSE CursorArchivos;
DEALLOCATE CursorArchivos;
IF @Moves = N''
    THROW 52006, 'No se encontraron archivos para restaurar.', 1;
/* Restaurar FULL en estado NORECOVERY */
SET @SQL = N'RESTORE DATABASE [LibreriaEstand01_PruebaRestore]
FROM DISK = N''' + REPLACE(@FullPath, '''', '''''')
    + N''' WITH ' + STUFF(@Moves, 1, 2, N'')
    + N', NORECOVERY, CHECKSUM, STATS = 10;';
EXEC sys.sp_executesql @SQL;
PRINT 'RESTAURACION FULL COMPLETADA.';
/* Aplicar diferencial y recuperar la base */
SET @SQL = N'RESTORE DATABASE [LibreriaEstand01_PruebaRestore]
FROM DISK = N''' + REPLACE(@DiffPath, '''', '''''')
    + N''' WITH RECOVERY, CHECKSUM, STATS = 10;';
EXEC sys.sp_executesql @SQL;
PRINT 'RESTAURACION DIFERENCIAL COMPLETADA.';
GO
/* Comprobar estado */
SELECT name AS BaseDatos, state_desc AS Estado,
       recovery_model_desc AS ModeloRecuperacion
FROM sys.databases
WHERE name = 'LibreriaEstand01_PruebaRestore';
GO
/* Comprobar registros recuperados */
SELECT 'Productos' AS Tabla, COUNT_BIG(*) AS Registros
FROM LibreriaEstand01_PruebaRestore.dbo.Productos
UNION ALL
SELECT 'Ventas', COUNT_BIG(*)
FROM LibreriaEstand01_PruebaRestore.dbo.Ventas
UNION ALL
SELECT 'Inventario_Stock', COUNT_BIG(*)
FROM LibreriaEstand01_PruebaRestore.dbo.Inventario_Stock
UNION ALL
SELECT 'Movimientos_Inventario', COUNT_BIG(*)
FROM LibreriaEstand01_PruebaRestore.dbo.Movimientos_Inventario;
GO
