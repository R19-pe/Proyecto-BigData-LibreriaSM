-- PASO 5 | DDL del Data Warehouse DW_LibreriaSM
-- Crea dimensiones, tabla de hechos, log ETL e índices de apoyo.

/* ================================================================
   PASO 5 - CREACION DEL DATA WAREHOUSE DE LIBRERIA S&M
   Base operacional: LibreriaEstand01
   Base analitica:   DW_LibreriaSM
   Modelo: estrella (Kimball)
   Ejecutar este archivo una sola vez o volver a ejecutarlo para
   verificar que los objetos ya creados se conserven.
   ================================================================ */
IF DB_ID(N'DW_LibreriaSM') IS NULL
BEGIN
    CREATE DATABASE DW_LibreriaSM;
END;
GO
USE DW_LibreriaSM;
GO
/* DIMENSION DE FECHA */
IF OBJECT_ID(N'dbo.DimFecha', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimFecha
    (
        FechaKey          INT          NOT NULL PRIMARY KEY, -- AAAAMMDD
        Fecha             DATE         NOT NULL UNIQUE,
        Dia               TINYINT      NOT NULL,
        NombreDia         NVARCHAR(15) NOT NULL,
        NumeroDiaSemana   TINYINT      NOT NULL,
        Mes               TINYINT      NOT NULL,
        NombreMes         NVARCHAR(15) NOT NULL,
        Trimestre         TINYINT      NOT NULL,
        Anio              SMALLINT     NOT NULL
    );
END;
GO
/* DIMENSION DE PRODUCTO: la categoria se conserva como atributo
   descriptivo para mantener un esquema estrella y evitar snowflake. */
IF OBJECT_ID(N'dbo.DimProducto', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimProducto
    (
        ProductoKey       INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ID_Producto       INT               NOT NULL UNIQUE,
        Codigo            NVARCHAR(30)      NOT NULL,
        NombreProducto    NVARCHAR(200)     NOT NULL,
        NombreCategoria   NVARCHAR(60)      NULL
    );
END;
GO
/* DIMENSION DE CLIENTE: no se copian DNI, telefono ni nombres.
   Se conservan solo atributos de segmentacion no directamente
   identificativos. ID_Cliente es la clave operacional interna. */
IF OBJECT_ID(N'dbo.DimCliente', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimCliente
    (
        ClienteKey        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ID_Cliente        INT               NOT NULL UNIQUE,
        TipoCliente       NVARCHAR(30)      NOT NULL,
        Distrito          NVARCHAR(80)      NOT NULL
    );
END;
GO
/* DIMENSION DE CANAL DE VENTA */
IF OBJECT_ID(N'dbo.DimCanalVenta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimCanalVenta
    (
        CanalKey          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CanalVenta        NVARCHAR(20)      NOT NULL UNIQUE
    );
END;
GO
/* DIMENSION DE EMPLEADO: se limita a cargo y rol, sin DNI ni telefono. */
IF OBJECT_ID(N'dbo.DimEmpleado', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimEmpleado
    (
        EmpleadoKey       INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ID_Empleado       INT               NOT NULL UNIQUE,
        Cargo             NVARCHAR(80)      NOT NULL,
        RolAcceso         NVARCHAR(60)      NOT NULL
    );
END;
GO
/* DIMENSION DE HORA: permite analizar franjas de atencion. */
IF OBJECT_ID(N'dbo.DimHora', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DimHora
    (
        HoraKey           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        HoraAprox         TIME(0)           NOT NULL UNIQUE,
        HoraEntera        TINYINT           NOT NULL,
        FranjaHoraria     NVARCHAR(30)      NOT NULL
    );
END;
GO
/* TABLA DE HECHOS. Grano: una fila por producto vendido dentro
   de una venta (una fila de dbo.Detalle_Venta). */
IF OBJECT_ID(N'dbo.FactVenta', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.FactVenta
    (
        FactVentaKey      BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        ID_Venta          INT                 NOT NULL, -- dimension degenerada
        ID_Detalle        INT                 NOT NULL UNIQUE,
        FechaKey          INT                 NOT NULL,
        ProductoKey       INT                 NOT NULL,
        ClienteKey        INT                 NOT NULL,
        CanalKey          INT                 NOT NULL,
        EmpleadoKey       INT                 NOT NULL,
        HoraKey           INT                 NOT NULL,
        Cantidad          INT                 NOT NULL,
        PrecioUnitario    DECIMAL(10,2)       NOT NULL,
        Descuento         DECIMAL(10,2)       NOT NULL,
        SubTotal          DECIMAL(10,2)       NOT NULL,
        CONSTRAINT FK_FactVenta_DimFecha
            FOREIGN KEY (FechaKey) REFERENCES dbo.DimFecha(FechaKey),
        CONSTRAINT FK_FactVenta_DimProducto
            FOREIGN KEY (ProductoKey) REFERENCES dbo.DimProducto(ProductoKey),
        CONSTRAINT FK_FactVenta_DimCliente
            FOREIGN KEY (ClienteKey) REFERENCES dbo.DimCliente(ClienteKey),
        CONSTRAINT FK_FactVenta_DimCanal
            FOREIGN KEY (CanalKey) REFERENCES dbo.DimCanalVenta(CanalKey),
        CONSTRAINT FK_FactVenta_DimEmpleado
            FOREIGN KEY (EmpleadoKey) REFERENCES dbo.DimEmpleado(EmpleadoKey),
        CONSTRAINT FK_FactVenta_DimHora
            FOREIGN KEY (HoraKey) REFERENCES dbo.DimHora(HoraKey),
        CONSTRAINT CK_FactVenta_Cantidad CHECK (Cantidad > 0),
        CONSTRAINT CK_FactVenta_SubTotal CHECK (SubTotal >= 0)
    );
END;
GO
/* LOG DE EJECUCION ETL */
IF OBJECT_ID(N'dbo.ETL_Log', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ETL_Log
    (
        ETL_ID             BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        Proceso            NVARCHAR(100)        NOT NULL,
        FechaInicio        DATETIME2(0)         NOT NULL,
        FechaFin           DATETIME2(0)         NULL,
        Estado             NVARCHAR(20)         NOT NULL,
        FilasExtraidas     INT                  NOT NULL DEFAULT 0,
        FilasCargadas      INT                  NOT NULL DEFAULT 0,
        Mensaje            NVARCHAR(2000)       NULL
    );
END;
GO
/* INDICES DE APOYO PARA CONSULTAS ANALITICAS */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.FactVenta') AND name = N'IX_FactVenta_Fecha')
    CREATE INDEX IX_FactVenta_Fecha ON dbo.FactVenta(FechaKey);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.FactVenta') AND name = N'IX_FactVenta_Producto')
    CREATE INDEX IX_FactVenta_Producto ON dbo.FactVenta(ProductoKey);
GO
PRINT N'DDL del Data Warehouse DW_LibreriaSM creado o verificado correctamente.';
GO
