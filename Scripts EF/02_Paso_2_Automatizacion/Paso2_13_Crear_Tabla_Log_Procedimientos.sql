-- PASO 2 | Paso2_13_Crear_Tabla_Log_Procedimientos.sql
-- Crea la bitacora requerida por los procedimientos almacenados.
-- Si ya existe una tabla Log_Procedimientos con estructura incompatible,
-- la conserva con un nombre de archivo historico (no se elimina) y crea
-- la tabla estandar que utilizan los procedimientos de este repositorio.

USE LibreriaEstand01;
GO

SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.Log_Procedimientos') IS NOT NULL
   AND OBJECT_ID(N'dbo.Log_Procedimientos', N'U') IS NULL
BEGIN
    ;THROW 51300, N'Existe un objeto llamado dbo.Log_Procedimientos, pero no es una tabla. Revise ese objeto antes de continuar.', 1;
END;
GO

DECLARE @LogObjectId INT = OBJECT_ID(N'dbo.Log_Procedimientos', N'U');
DECLARE @NecesitaArchivo BIT = 0;

IF @LogObjectId IS NOT NULL
BEGIN
    -- Si falta cualquiera de las columnas que esperan los procedimientos,
    -- se archiva la tabla anterior para no perder sus datos ni mezclar esquemas.
    IF COL_LENGTH(N'dbo.Log_Procedimientos', N'ID_Log') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'NombreProcedimiento') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'Estado') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'CodigoError') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'MensajeError') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'UsuarioBD') IS NULL
       OR COL_LENGTH(N'dbo.Log_Procedimientos', N'FechaEjecucion') IS NULL
    BEGIN
        SET @NecesitaArchivo = 1;
    END;

    -- ID_Log debe generarse automaticamente o tener un DEFAULT.
    IF @NecesitaArchivo = 0
       AND ISNULL(COLUMNPROPERTY(@LogObjectId, N'ID_Log', 'IsIdentity'), 0) = 0
       AND NOT EXISTS
       (
           SELECT 1
           FROM sys.columns
           WHERE object_id = @LogObjectId
             AND name = N'ID_Log'
             AND default_object_id <> 0
       )
    BEGIN
        SET @NecesitaArchivo = 1;
    END;

    -- Evita que una columna obligatoria adicional (sin DEFAULT) impida los INSERT
    -- de los procedimientos nuevos.
    IF @NecesitaArchivo = 0
       AND EXISTS
       (
           SELECT 1
           FROM sys.columns AS C
           WHERE C.object_id = @LogObjectId
             AND C.is_nullable = 0
             AND C.is_identity = 0
             AND C.is_computed = 0
             AND C.default_object_id = 0
             AND C.name NOT IN
             (
                 N'ID_Log', N'NombreProcedimiento', N'Estado', N'CodigoError',
                 N'MensajeError', N'UsuarioBD', N'FechaEjecucion'
             )
       )
    BEGIN
        SET @NecesitaArchivo = 1;
    END;

    -- CodigoError debe aceptar NULL porque las ejecuciones exitosas no tienen error.
    IF @NecesitaArchivo = 0
       AND EXISTS
       (
           SELECT 1
           FROM sys.columns
           WHERE object_id = @LogObjectId
             AND name = N'CodigoError'
             AND is_nullable = 0
       )
    BEGIN
        SET @NecesitaArchivo = 1;
    END;

    IF @NecesitaArchivo = 1
    BEGIN
        DECLARE @MarcaTiempo CHAR(14) =
            CONVERT(CHAR(8), GETDATE(), 112)
            + REPLACE(CONVERT(CHAR(8), GETDATE(), 108), ':', '');
        DECLARE @NombreArchivo SYSNAME = N'Log_Procedimientos_Anterior_' + @MarcaTiempo;
        DECLARE @Sufijo INT = 1;

        WHILE OBJECT_ID(N'dbo.' + @NombreArchivo, N'U') IS NOT NULL
        BEGIN
            SET @Sufijo += 1;
            SET @NombreArchivo = N'Log_Procedimientos_Anterior_' + @MarcaTiempo
                + N'_' + CONVERT(NVARCHAR(10), @Sufijo);
        END;

        EXEC sys.sp_rename
            @objname = N'dbo.Log_Procedimientos',
            @newname = @NombreArchivo,
            @objtype = N'OBJECT';

        PRINT N'La tabla previa se conservo como dbo.' + @NombreArchivo
            + N'. Se creara una bitacora nueva con el esquema requerido.';
    END;
END;
GO

IF OBJECT_ID(N'dbo.Log_Procedimientos', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Log_Procedimientos
    (
        ID_Log BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_Log_Procedimientos_EF PRIMARY KEY,
        NombreProcedimiento NVARCHAR(128) NOT NULL,
        Estado NVARCHAR(10) NOT NULL,
        CodigoError INT NULL,
        MensajeError NVARCHAR(2048) NULL,
        UsuarioBD SYSNAME NOT NULL
            CONSTRAINT DF_Log_Procedimientos_EF_UsuarioBD DEFAULT USER_NAME(),
        FechaEjecucion DATETIME2(0) NOT NULL
            CONSTRAINT DF_Log_Procedimientos_EF_Fecha DEFAULT SYSDATETIME(),
        CONSTRAINT CK_Log_Procedimientos_EF_Estado
            CHECK (Estado IN (N'EXITO', N'ERROR'))
    );
END;
GO

IF NOT EXISTS
(
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Log_Procedimientos', N'U')
      AND name = N'IX_Log_Procedimientos_EF_Fecha'
)
BEGIN
    CREATE INDEX IX_Log_Procedimientos_EF_Fecha
        ON dbo.Log_Procedimientos(FechaEjecucion DESC, Estado);
END;
GO

-- Comprobacion automatica de las columnas que usaran los procedimientos.
IF COL_LENGTH(N'dbo.Log_Procedimientos', N'ID_Log') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'NombreProcedimiento') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'Estado') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'CodigoError') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'MensajeError') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'UsuarioBD') IS NULL
   OR COL_LENGTH(N'dbo.Log_Procedimientos', N'FechaEjecucion') IS NULL
BEGIN
    ;THROW 51301, N'La tabla dbo.Log_Procedimientos no quedo con todas las columnas requeridas.', 1;
END;

PRINT N'Tabla dbo.Log_Procedimientos creada y verificada para los procedimientos almacenados.';
GO
