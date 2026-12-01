-- PASO 2 | Paso2_01_Crear_Tabla_Auditoria.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

USE LibreriaEstand01;
GO
IF OBJECT_ID('dbo.Auditoria_Productos', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Auditoria_Productos
    (
        ID_Auditoria INT IDENTITY(1,1) PRIMARY KEY,
        ID_Producto INT NOT NULL,
        Codigo NVARCHAR(30) NOT NULL,
        TipoOperacion NVARCHAR(10) NOT NULL,
        NombreAnterior NVARCHAR(200) NULL,
        NombreNuevo NVARCHAR(200) NULL,
        PrecioAnterior DECIMAL(10,2) NULL,
        PrecioNuevo DECIMAL(10,2) NULL,
        UsuarioSQL NVARCHAR(128) NOT NULL,
        FechaOperacion DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        Equipo NVARCHAR(128) NULL,
        Aplicacion NVARCHAR(128) NULL
    );
END;
GO
