/*
  LIBRERIA S&M - INSTALADOR SEGURO DE BASE OPERACIONAL
  Fuente exacta del archivo "script base de datos principal.sql" entregado.

  SEGURIDAD:
  - NO elimina, NO pone en SINGLE_USER y NO sobrescribe una base existente.
  - Si LibreriaEstand01 ya existe, establece el permiso de instalacion en 0
    y todos los bloques posteriores se omiten.
  - Si no existe, crea la base y ejecuta el DDL/DML original por lotes.
  - Si un bloque falla, detiene los siguientes bloques y muestra el error.

  IMPORTANTE SOBRE LOS DATOS:
  Este archivo fuente produce el corte que aparece en
  RESUMEN_CORTE_SCRIPT_BASE.txt: 211 productos, 140 detalles de venta,
  453 unidades y S/ 583.70. No coincide con el corte del informe
  (212 productos, 138 detalles, 444 unidades y S/ 577.30).
  Si necesitas reproducir exactamente los KPIs del informe, necesitas el
  backup/script de la base que genero ese corte; no se inventan filas aqui.

  Ejecutar TODO el archivo con F5 en una sola ventana de SSMS.
*/
USE master;
GO

IF OBJECT_ID(N'tempdb..#LibreriaSM_BaseInstallGuard') IS NOT NULL
    DROP TABLE #LibreriaSM_BaseInstallGuard;

CREATE TABLE #LibreriaSM_BaseInstallGuard
(
    Estado TINYINT NOT NULL
        CONSTRAINT CK_LibreriaSM_BaseInstallGuard CHECK (Estado IN (0,1,2))
);

IF DB_ID(N'LibreriaEstand01') IS NULL
BEGIN
    INSERT INTO #LibreriaSM_BaseInstallGuard(Estado) VALUES (1);
    PRINT N'La base no existe. Se autorizo la instalacion segura.';
END
ELSE
BEGIN
    INSERT INTO #LibreriaSM_BaseInstallGuard(Estado) VALUES (0);
    PRINT N'INSTALACION CANCELADA: LibreriaEstand01 ya existe. No se modificara ni eliminara.';
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
        CREATE DATABASE LibreriaEstand01;
        PRINT N'Base LibreriaEstand01 creada.';
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'No se pudo crear la base: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

USE LibreriaEstand01;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 1. TABLA: Categorias*/
CREATE TABLE dbo.Categorias (
    ID_Categoria     INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NombreCategoria  NVARCHAR(60)      NOT NULL UNIQUE,
    Descripcion      NVARCHAR(300)     NULL
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 3: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/*2. TABLA: Proveedores*/
CREATE TABLE dbo.Proveedores (
    ID_Proveedor        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    RazonSocial         NVARCHAR(200)   NOT NULL,
    CategoriaAbastece   NVARCHAR(100)   NULL,
    RUC                 NVARCHAR(100)   NULL,
    TelefonoContacto    NVARCHAR(150)   NULL,
    Direccion           NVARCHAR(250)   NULL,
    SitioWebRedSocial   NVARCHAR(150)   NULL,
    Ciudad              NVARCHAR(80)    NULL,
    Observacion         NVARCHAR(400)   NULL
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 4: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/*  3. TABLA: Productos */
CREATE TABLE dbo.Productos (
    ID_Producto         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Codigo              NVARCHAR(30)    NOT NULL UNIQUE,
    NombreProducto      NVARCHAR(200)   NOT NULL,
    ID_Categoria        INT             NOT NULL,
    PrecioCompra        DECIMAL(10,2)   NOT NULL CHECK (PrecioCompra >= 0),
    PrecioVenta         DECIMAL(10,2)   NOT NULL CHECK (PrecioVenta >= 0),
    MargenGanancia      DECIMAL(9,4)    NULL,
    ID_Proveedor        INT             NOT NULL,
    FechaIngreso        DATE            NULL,
    CONSTRAINT FK_Productos_Categorias FOREIGN KEY (ID_Categoria)
        REFERENCES dbo.Categorias(ID_Categoria),
    CONSTRAINT FK_Productos_Proveedores FOREIGN KEY (ID_Proveedor)
        REFERENCES dbo.Proveedores(ID_Proveedor)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 5: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 4. TABLA: Ubicaciones  (catalogo de puntos de stock) */
CREATE TABLE dbo.Ubicaciones (
    ID_Ubicacion    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    NombreUbicacion NVARCHAR(60)    NOT NULL UNIQUE,
    Descripcion     NVARCHAR(200)   NULL
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 6: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 5. TABLA: Inventario  (cabecera / stock minimo-maximo por producto) */
CREATE TABLE dbo.Inventario (
    ID_Inventario        INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_Producto          INT             NOT NULL UNIQUE,
    StockMinimo          INT             NULL,
    StockMaximo          INT             NULL,
    EstadoInventario     NVARCHAR(10)    NOT NULL
        CONSTRAINT CK_Inventario_Estado CHECK (EstadoInventario IN (N'ALTO', N'MEDIO', N'BAJO')),
    FechaActualizacion   DATE            NULL,
    CONSTRAINT FK_Inventario_Productos FOREIGN KEY (ID_Producto)
        REFERENCES dbo.Productos(ID_Producto)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 7: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 6. TABLA: Inventario_Stock  (detalle: stock por producto POR ubicacion) */
CREATE TABLE dbo.Inventario_Stock (
    ID_Producto     INT     NOT NULL,
    ID_Ubicacion    INT     NOT NULL,
    Stock           INT     NOT NULL CHECK (Stock >= 0),
    CONSTRAINT PK_Inventario_Stock PRIMARY KEY (ID_Producto, ID_Ubicacion),
    CONSTRAINT FK_InvStock_Productos FOREIGN KEY (ID_Producto)
        REFERENCES dbo.Productos(ID_Producto),
    CONSTRAINT FK_InvStock_Ubicaciones FOREIGN KEY (ID_Ubicacion)
        REFERENCES dbo.Ubicaciones(ID_Ubicacion)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 8: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 7. TABLA: Clientes */
CREATE TABLE dbo.Clientes (
    ID_Cliente          INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombres             NVARCHAR(150)   NOT NULL,
    Apellidos           NVARCHAR(150)   NULL,
    DNI                 NVARCHAR(20)    NULL,
    Telefono            NVARCHAR(50)    NULL,
    TipoCliente         NVARCHAR(30)    NOT NULL
        CONSTRAINT CK_Clientes_Tipo CHECK (TipoCliente IN (N'Frecuente', N'Frecuente / Fiado', N'Ocasional')),
    Distrito            NVARCHAR(80)    NULL,
    FechaRegistro       DATE            NULL,
    NCompraSemanaMuestra INT            NULL,
    Observacion         NVARCHAR(400)   NULL
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 9: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 8. TABLA: Usuarios_Empleados */
CREATE TABLE dbo.Usuarios_Empleados (
    ID_Empleado             INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Nombres                  NVARCHAR(100) NOT NULL,
    Apellidos                NVARCHAR(100) NOT NULL,
    DNI                      NVARCHAR(20)  NULL,
    Cargo                    NVARCHAR(80)  NOT NULL,
    Telefono                 NVARCHAR(50)  NULL,
    Edad                     TINYINT       NULL,
    FechaNacimiento          DATE          NULL,
    FechaIngresoLaboral      DATE          NULL,
    UsuarioSistema           NVARCHAR(50)  NOT NULL UNIQUE,
    ContrasenaHash           VARBINARY(256) NULL,  -- almacenar hash bcrypt, nunca texto plano
    RolAcceso                NVARCHAR(60)  NOT NULL
        CONSTRAINT CK_Empleados_Rol CHECK (RolAcceso IN
            (N'Administrador (acceso total)', N'Administrador del Sistema', N'Vendedor')),
    Estado                   NVARCHAR(20)  NOT NULL DEFAULT N'Activo'
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 10: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 9. TABLA: Ventas
   FIX: se elimina ClienteNombre (redundante, se obtiene por JOIN). */
CREATE TABLE dbo.Ventas (
    ID_Venta            INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    Fecha               DATE            NOT NULL,
    Dia                 NVARCHAR(15)    NULL,
    HoraAprox           TIME            NULL,
    ID_Cliente          INT             NULL,
    CanalVenta          NVARCHAR(20)    NOT NULL
        CONSTRAINT CK_Ventas_Canal CHECK (CanalVenta IN (N'Presencial', N'WhatsApp')),
    ID_Empleado         INT             NOT NULL,
    MontoTotal          DECIMAL(10,2)   NOT NULL,
    CONSTRAINT FK_Ventas_Clientes FOREIGN KEY (ID_Cliente)
        REFERENCES dbo.Clientes(ID_Cliente),
    CONSTRAINT FK_Ventas_Empleados FOREIGN KEY (ID_Empleado)
        REFERENCES dbo.Usuarios_Empleados(ID_Empleado)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 11: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 10. TABLA: Detalle_Venta */
CREATE TABLE dbo.Detalle_Venta (
    ID_Detalle       INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_Venta         INT             NOT NULL,
    ID_Producto      INT             NOT NULL,
    Cantidad         INT             NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario   DECIMAL(10,2)   NOT NULL CHECK (PrecioUnitario >= 0),
    Descuento        DECIMAL(10,2)   NOT NULL DEFAULT 0,
    SubTotal         DECIMAL(10,2)   NOT NULL,
    CONSTRAINT FK_DetVenta_Ventas FOREIGN KEY (ID_Venta)
        REFERENCES dbo.Ventas(ID_Venta) ON DELETE CASCADE,
    CONSTRAINT FK_DetVenta_Productos FOREIGN KEY (ID_Producto)
        REFERENCES dbo.Productos(ID_Producto),
    CONSTRAINT UQ_DetVenta UNIQUE (ID_Venta, ID_Producto)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 12: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 11. TABLA: Movimientos_Inventario
   FIX: columnas de texto libre reemplazadas por FK reales. */
CREATE TABLE dbo.Movimientos_Inventario (
    ID_Movimiento         INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_Producto           INT             NOT NULL,
    TipoMovimiento        NVARCHAR(30)    NOT NULL
        CONSTRAINT CK_Movimientos_Tipo CHECK (TipoMovimiento IN
            (N'Traslado', N'Entrada por compra', N'Salida por venta', N'Ajuste', N'Pérdida')),
    Cantidad              INT             NOT NULL,
    Fecha                 DATE            NOT NULL,
    ID_UbicacionOrigen    INT             NULL,
    ID_UbicacionDestino   INT             NULL,
    ID_ProveedorOrigen    INT             NULL,  -- se usa solo en 'Entrada por compra'
    Motivo                NVARCHAR(200)   NULL,
    ID_Empleado           INT             NOT NULL,
    CONSTRAINT FK_Movimientos_Productos FOREIGN KEY (ID_Producto)
        REFERENCES dbo.Productos(ID_Producto),
    CONSTRAINT FK_Movimientos_UbicOrigen FOREIGN KEY (ID_UbicacionOrigen)
        REFERENCES dbo.Ubicaciones(ID_Ubicacion),
    CONSTRAINT FK_Movimientos_UbicDestino FOREIGN KEY (ID_UbicacionDestino)
        REFERENCES dbo.Ubicaciones(ID_Ubicacion),
    CONSTRAINT FK_Movimientos_Proveedores FOREIGN KEY (ID_ProveedorOrigen)
        REFERENCES dbo.Proveedores(ID_Proveedor),
    CONSTRAINT FK_Movimientos_Empleados FOREIGN KEY (ID_Empleado)
        REFERENCES dbo.Usuarios_Empleados(ID_Empleado)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 13: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 12. TABLA: Creditos_Fiados
   FIX: se elimina ClienteNombre y ProductosEntregados (texto libre). */
CREATE TABLE dbo.Creditos_Fiados (
    ID_Credito           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_Cliente           INT             NOT NULL,
    FechaCredito         DATE            NOT NULL,
    MontoAdeudado        DECIMAL(10,2)   NOT NULL,
    FechaVencimiento     DATE            NULL,
    EstadoPago           NVARCHAR(20)    NOT NULL
        CONSTRAINT CK_Creditos_Estado CHECK (EstadoPago IN (N'Pendiente', N'Pagado', N'Vencido')),
    Observacion          NVARCHAR(500)   NULL,
    CONSTRAINT FK_Creditos_Clientes FOREIGN KEY (ID_Cliente)
        REFERENCES dbo.Clientes(ID_Cliente)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 14: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* 13. TABLA: Detalle_Credito   (NUEVA - resuelve el grupo repetitivo de 1FN)
   Una fila por cada producto entregado dentro de un credito ("fiado"). */
CREATE TABLE dbo.Detalle_Credito (
    ID_Detalle_Credito  INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    ID_Credito          INT             NOT NULL,
    ID_Producto         INT             NOT NULL,
    Cantidad            INT             NOT NULL CHECK (Cantidad > 0),
    PrecioUnitario      DECIMAL(10,2)   NOT NULL CHECK (PrecioUnitario >= 0),
    SubTotal            DECIMAL(10,2)   NOT NULL,
    CONSTRAINT FK_DetCredito_Creditos FOREIGN KEY (ID_Credito)
        REFERENCES dbo.Creditos_Fiados(ID_Credito) ON DELETE CASCADE,
    CONSTRAINT FK_DetCredito_Productos FOREIGN KEY (ID_Producto)
        REFERENCES dbo.Productos(ID_Producto),
    CONSTRAINT UQ_DetCredito UNIQUE (ID_Credito, ID_Producto)
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 15: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
EXEC sys.sp_executesql N'/* 14. VISTA: Inventario_Resumen */
CREATE VIEW dbo.Inventario_Resumen AS
SELECT
    i.ID_Inventario,
    p.ID_Producto,
    p.Codigo AS CodigoProducto,
    ISNULL(e01.Stock, 0) AS StockEstand01,
    ISNULL(e41.Stock, 0) AS StockEstand41,
    ISNULL(e01.Stock, 0) + ISNULL(e41.Stock, 0) AS StockTotal,
    i.StockMinimo,
    i.StockMaximo,
    i.EstadoInventario,
    i.FechaActualizacion
FROM dbo.Inventario i
JOIN dbo.Productos p ON p.ID_Producto = i.ID_Producto
LEFT JOIN dbo.Inventario_Stock e01
    ON e01.ID_Producto = p.ID_Producto AND e01.ID_Ubicacion = 1
LEFT JOIN dbo.Inventario_Stock e41
    ON e41.ID_Producto = p.ID_Producto AND e41.ID_Ubicacion = 2;';
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 16: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INDICES adicionales para las consultas de negocio mas frecuentes
   (necesidades de informacion, informe apartado 2.3) */
CREATE INDEX IX_Ventas_Fecha ON dbo.Ventas(Fecha);
CREATE INDEX IX_Ventas_Cliente ON dbo.Ventas(ID_Cliente);
CREATE INDEX IX_DetVenta_Producto ON dbo.Detalle_Venta(ID_Producto);
CREATE INDEX IX_Movimientos_Fecha ON dbo.Movimientos_Inventario(Fecha);
CREATE INDEX IX_Movimientos_Producto ON dbo.Movimientos_Inventario(ID_Producto);
CREATE INDEX IX_Creditos_Estado ON dbo.Creditos_Fiados(EstadoPago);
CREATE INDEX IX_Creditos_Vencimiento ON dbo.Creditos_Fiados(FechaVencimiento);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 17: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Categorias */

SET IDENTITY_INSERT dbo.Categorias ON;
INSERT INTO dbo.Categorias (ID_Categoria, NombreCategoria, Descripcion) VALUES (1, N'ACCESORIOS DE TOCADOR', N'Accesorios para el cabello y artículos básicos de higiene personal');
INSERT INTO dbo.Categorias (ID_Categoria, NombreCategoria, Descripcion) VALUES (2, N'ARTÍCULOS DE BAZAR', N'Juegos, piñatería y artículos para fiestas y entretenimiento');
INSERT INTO dbo.Categorias (ID_Categoria, NombreCategoria, Descripcion) VALUES (3, N'LÁMINAS EDUCATIVAS', N'Láminas didácticas impresas para trabajos y exposiciones escolares');
INSERT INTO dbo.Categorias (ID_Categoria, NombreCategoria, Descripcion) VALUES (4, N'PAPELERÍA', N'Papeles, cartulinas, microporosos y afines para manualidades y trabajos escolares');
INSERT INTO dbo.Categorias (ID_Categoria, NombreCategoria, Descripcion) VALUES (5, N'ÚTILES ESCOLARES', N'Cuadernos, lápices, colores, tijeras y demás material escolar de uso regular');
SET IDENTITY_INSERT dbo.Categorias OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 18: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Proveedores= */

SET IDENTITY_INSERT dbo.Proveedores ON;
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (1, N'Nuevo Mundo E.I.R.L. (Distribuidora Nuevo Mundo)', N'PAPELERÍA', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar vía sitio web', N'Calle Juan del Mar y Bermúdez 1223, Urb. Chacra Ríos Sur', N'distribuidoranuevomundo.pe', N'Lima', N'Producción y distribución de papelería y útiles escolares al por mayor');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (2, N'Sabonis', N'PAPELERÍA / OFICINA', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar vía sitio web', N'Cercado de Lima', N'sabonis.ueniweb.com', N'Lima', N'Venta mayorista para librerías; precios directo de importador');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (3, N'Distribuidora Navarrete', N'ÚTILES ESCOLARES', N'No publicado (verificar con el proveedor)', N'Pedidos vía redes sociales / WhatsApp comercial', N'Centro de Lima', N'TikTok: @distribuidoranavarrete (envíos a todo el Perú)', N'Lima', N'Cuadernos, lápices, colores, plumones, siliconas, gomas');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (4, N'KP Útiles Escolares (Grupo Educativo, ~80 años en el mercado)', N'ÚTILES ESCOLARES (marca)', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar vía sitio web', N'Red de distribuidores en Ate, Lima', N'kp.pe', N'Lima', N'Lápices de colores y grafito, plumones, témperas; marca nacional');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (5, N'Láminas Huascarán', N'LÁMINAS EDUCATIVAS', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar vía sitio web', N'Urb. Previ, Mz. 16 Lote 1', N'Página de negocio en directorio comercial (infoisinfo.com.pe)', N'Lima', N'Fabricante peruano de láminas escolares; envíos a nivel nacional');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (6, N'Centro Mayorista', N'ARTÍCULOS DE BAZAR / OFICINA', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar vía sitio web', N'Lima Metropolitana (envíos a todo el Perú)', N'centromayorista.pe', N'Lima', N'Distribuidor mayorista (no revendedor) de útiles escolares, oficina y bazar');
INSERT INTO dbo.Proveedores (ID_Proveedor, RazonSocial, CategoriaAbastece, RUC, TelefonoContacto, Direccion, SitioWebRedSocial, Ciudad, Observacion) VALUES (7, N'Jaadima Accesorios', N'ACCESORIOS DE TOCADOR', N'No publicado (verificar con el proveedor)', N'No publicado en fuente pública; contactar en tienda física', N'Galería Plaza Central, Jr. Andahuaylas, Centro de Lima', N'Redes sociales: @jaadima_accesorios', N'Lima', N'Importadora de accesorios para el cabello y bisutería al por mayor');
SET IDENTITY_INSERT dbo.Proveedores OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 19: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Productos */

SET IDENTITY_INSERT dbo.Productos ON;
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (1, N'PAP-MIC-001', N'Microporoso A4 Escarchado - Verde Oscuro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (2, N'PAP-MIC-002', N'Microporoso A4 Escarchado - Verde Claro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (3, N'PAP-MIC-003', N'Microporoso A4 Escarchado - Rojo', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (4, N'PAP-MIC-004', N'Microporoso A4 Escarchado - Fucsia', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (5, N'PAP-MIC-005', N'Microporoso A4 Escarchado - Rosado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (6, N'PAP-MIC-006', N'Microporoso A4 Escarchado - Turquesa', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (7, N'PAP-MIC-007', N'Microporoso A4 Escarchado - Celeste', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (8, N'PAP-MIC-008', N'Microporoso A4 Escarchado - Plateado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (9, N'PAP-MIC-009', N'Microporoso A4 Escarchado - Palo Rosa', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (10, N'PAP-MIC-010', N'Microporoso A4 Escarchado - Celeste Claro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (11, N'PAP-MIC-011', N'Microporoso A4 Escarchado - Blanco', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (12, N'PAP-MIC-012', N'Microporoso A4 Escarchado - Amarillo', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (13, N'PAP-MIC-013', N'Microporoso A4 Escarchado - Lila', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (14, N'PAP-MIC-014', N'Microporoso A4 Escarchado - Dorado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (15, N'PAP-MIC-015', N'Microporoso A4 Escarchado - Negro', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (16, N'PAP-MIC-016', N'Microporoso A4 Escarchado - Rosado Piel', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (17, N'PAP-MIC-017', N'Microporoso A4 Escarchado - Marrón', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (18, N'PAP-MIC-018', N'Microporoso A4 Escarchado - Azul', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (19, N'PAP-MIC-019', N'Microporoso A4 Escarchado - Naranja', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (20, N'PAP-MIC-020', N'Microporoso A4 Escarchado - Morado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (21, N'PAP-MIC-021', N'Microporoso A4 Escarchado - Naranja Oscuro', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (22, N'PAP-MSE-001', N'Microporoso A4 Sin Escarcha - Lila', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (23, N'PAP-MSE-002', N'Microporoso A4 Sin Escarcha - Verde Oscuro', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (24, N'PAP-MSE-003', N'Microporoso A4 Sin Escarcha - Verde Claro', 4, 0.4, 0.8, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (25, N'PAP-MSE-004', N'Microporoso A4 Sin Escarcha - Morado', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (26, N'PAP-MSE-005', N'Microporoso A4 Sin Escarcha - Marrón', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (27, N'PAP-MSE-006', N'Microporoso A4 Sin Escarcha - Celeste', 4, 0.4, 0.8, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (28, N'PAP-MSE-007', N'Microporoso A4 Sin Escarcha - Rojo', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (29, N'PAP-MSE-008', N'Microporoso A4 Sin Escarcha - Naranja', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (30, N'PAP-MSE-009', N'Microporoso A4 Sin Escarcha - Blanco', 4, 0.4, 0.8, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (31, N'PAP-MSE-010', N'Microporoso A4 Sin Escarcha - Rosado', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (32, N'PAP-MSE-011', N'Microporoso A4 Sin Escarcha - Amarillo', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (33, N'PAP-MSE-012', N'Microporoso A4 Sin Escarcha - Negro', 4, 0.4, 0.8, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (34, N'PAP-MSE-013', N'Microporoso A4 Sin Escarcha - Plomo', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (35, N'PAP-MSE-014', N'Microporoso A4 Sin Escarcha - Azul', 4, 0.4, 0.8, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (36, N'PAP-MCD-001', N'Microporoso A4 Escarchado con Diseño', 4, 0.55, 1, 0.8182, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (37, N'PAP-MTQ-001', N'Microporoso A4 Troquelado', 4, 0.6, 1.1, 0.8333, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (38, N'PAP-MTO-001', N'Microporoso A4 Toalla', 4, 0.65, 1.2, 0.8462, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (39, N'PAP-M70-001', N'Microporoso 50x70 Escarchado - Verde Limón', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (40, N'PAP-M70-002', N'Microporoso 50x70 Escarchado - Naranja Fosforescente', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (41, N'PAP-M70-003', N'Microporoso 50x70 Escarchado - Celeste Pastel', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (42, N'PAP-M70-004', N'Microporoso 50x70 Escarchado - Negro', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (43, N'PAP-M70-005', N'Microporoso 50x70 Escarchado - Marrón', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (44, N'PAP-M70-006', N'Microporoso 50x70 Escarchado - Dorado', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (45, N'PAP-M70-007', N'Microporoso 50x70 Escarchado - Rojo', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (46, N'PAP-M70-008', N'Microporoso 50x70 Escarchado - Fucsia', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (47, N'PAP-M70-009', N'Microporoso 50x70 Escarchado - Lila Oscuro', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (48, N'PAP-M70-010', N'Microporoso 50x70 Escarchado - Lila Bebé', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (49, N'PAP-M70-011', N'Microporoso 50x70 Escarchado - Plateado', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (50, N'PAP-M70-012', N'Microporoso 50x70 Escarchado - Turquesa Pastel', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (51, N'PAP-M70-013', N'Microporoso 50x70 Escarchado - Azul', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (52, N'PAP-M70-014', N'Microporoso 50x70 Escarchado - Blanco', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (53, N'PAP-M70-015', N'Microporoso 50x70 Escarchado - Rosado', 4, 1.2, 2, 0.6667, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (54, N'PAP-M70-016', N'Microporoso 50x70 Escarchado - Amarillo', 4, 1.2, 2, 0.6667, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (55, N'PAP-CRP-001', N'Papel Crepe - Dorado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (56, N'PAP-CRP-002', N'Papel Crepe - Blanco', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (57, N'PAP-CRP-003', N'Papel Crepe - Celeste', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (58, N'PAP-CRP-004', N'Papel Crepe - Turquesa', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (59, N'PAP-CRP-005', N'Papel Crepe - Negro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (60, N'PAP-CRP-006', N'Papel Crepe - Amarillo', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (61, N'PAP-CRP-007', N'Papel Crepe - Naranja', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (62, N'PAP-CRP-008', N'Papel Crepe - Rojo', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (63, N'PAP-CRP-009', N'Papel Crepe - Azul', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (64, N'PAP-CRP-010', N'Papel Crepe - Azul Marino', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (65, N'PAP-CRP-011', N'Papel Crepe - Morado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (66, N'PAP-CRP-012', N'Papel Crepe - Lila', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (67, N'PAP-CRP-013', N'Papel Crepe - Verde Oscuro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (68, N'PAP-CRP-014', N'Papel Crepe - Verde Claro', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (69, N'PAP-CRP-015', N'Papel Crepe - Guinda', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (70, N'PAP-CRP-016', N'Papel Crepe - Rosado', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (71, N'PAP-CRP-017', N'Papel Crepe - Fucsia', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (72, N'PAP-CRP-018', N'Papel Crepe - Rosado Piel', 4, 0.45, 0.8, 0.7778, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (73, N'PAP-CRP-019', N'Papel Crepe - Rosado Bebé', 4, 0.45, 0.8, 0.7778, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (74, N'PAP-CRP-020', N'Papel Crepe con Diseño', 4, 0.65, 1.2, 0.8462, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (75, N'PAP-CAD-001', N'Cinta de Agua Delgada (1.7 cm) - Roja', 4, 0.3, 0.6, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (76, N'PAP-CAD-002', N'Cinta de Agua Delgada (1.7 cm) - Naranja', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (77, N'PAP-CAD-003', N'Cinta de Agua Delgada (1.7 cm) - Blanco', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (78, N'PAP-CAD-004', N'Cinta de Agua Delgada (1.7 cm) - Negro', 4, 0.3, 0.6, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (79, N'PAP-CAD-005', N'Cinta de Agua Delgada (1.7 cm) - Plateado', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (80, N'PAP-CAD-006', N'Cinta de Agua Delgada (1.7 cm) - Verde', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (81, N'PAP-CAD-007', N'Cinta de Agua Delgada (1.7 cm) - Celeste', 4, 0.3, 0.6, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (82, N'PAP-CAD-008', N'Cinta de Agua Delgada (1.7 cm) - Turquesa', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (83, N'PAP-CAD-009', N'Cinta de Agua Delgada (1.7 cm) - Verde Limón', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (84, N'PAP-CAD-010', N'Cinta de Agua Delgada (1.7 cm) - Morado', 4, 0.3, 0.6, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (85, N'PAP-CAD-011', N'Cinta de Agua Delgada (1.7 cm) - Lila', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (86, N'PAP-CAD-012', N'Cinta de Agua Delgada (1.7 cm) - Fucsia', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (87, N'PAP-CAD-013', N'Cinta de Agua Delgada (1.7 cm) - Amarillo', 4, 0.3, 0.6, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (88, N'PAP-CAD-014', N'Cinta de Agua Delgada (1.7 cm) - Rosado', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (89, N'PAP-CAD-015', N'Cinta de Agua Delgada (1.7 cm) - Dorado', 4, 0.3, 0.6, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (90, N'PAP-CAG-001', N'Cinta de Agua Gruesa (3 cm) - Roja', 4, 0.45, 0.9, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (91, N'PAP-CAG-002', N'Cinta de Agua Gruesa (3 cm) - Verde Oscuro', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (92, N'PAP-CAG-003', N'Cinta de Agua Gruesa (3 cm) - Azul', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (93, N'PAP-CAG-004', N'Cinta de Agua Gruesa (3 cm) - Celeste', 4, 0.45, 0.9, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (94, N'PAP-CAG-005', N'Cinta de Agua Gruesa (3 cm) - Negro', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (95, N'PAP-CAG-006', N'Cinta de Agua Gruesa (3 cm) - Naranja', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (96, N'PAP-CAG-007', N'Cinta de Agua Gruesa (3 cm) - Blanco', 4, 0.45, 0.9, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (97, N'PAP-CAG-008', N'Cinta de Agua Gruesa (3 cm) - Plomo', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (98, N'PAP-CAG-009', N'Cinta de Agua Gruesa (3 cm) - Morado', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (99, N'PAP-CAG-010', N'Cinta de Agua Gruesa (3 cm) - Lila', 4, 0.45, 0.9, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (100, N'PAP-CAG-011', N'Cinta de Agua Gruesa (3 cm) - Rosado', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (101, N'PAP-CAG-012', N'Cinta de Agua Gruesa (3 cm) - Amarillo', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (102, N'PAP-CAG-013', N'Cinta de Agua Gruesa (3 cm) - Verde Limón', 4, 0.45, 0.9, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (103, N'PAP-CAG-014', N'Cinta de Agua Gruesa (3 cm) - Dorado', 4, 0.45, 0.9, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (104, N'PAP-MAG-001', N'Maya Grande Redonda - Roja', 4, 1, 2, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (105, N'PAP-MAG-002', N'Maya Grande Redonda - Celeste', 4, 1, 2, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (106, N'PAP-MAG-003', N'Maya Grande Redonda - Blanca', 4, 1, 2, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (107, N'PAP-MAG-004', N'Maya Grande Redonda - Negra', 4, 1, 2, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (108, N'PAP-MAG-005', N'Maya Grande Redonda - Azul Marino', 4, 1, 2, 1, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (109, N'PAP-MAG-006', N'Maya Grande Redonda - Amarilla', 4, 1, 2, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (110, N'PAP-MAG-007', N'Maya Grande Redonda - Guinda', 4, 1, 2, 1, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (111, N'PAP-MAC-001', N'Maya Chica - Azulino', 4, 0.7, 1.5, 1.1429, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (112, N'PAP-MAC-002', N'Maya Chica - Negra', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (113, N'PAP-MAC-003', N'Maya Chica - Celeste', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (114, N'PAP-MAC-004', N'Maya Chica - Guinda', 4, 0.7, 1.5, 1.1429, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (115, N'PAP-MAC-005', N'Maya Chica - Amarillo Raro', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (116, N'PAP-MAC-006', N'Maya Chica - Amarillo Pato', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (117, N'PAP-MAC-007', N'Maya Chica - Fucsia / Caramelo', 4, 0.7, 1.5, 1.1429, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (118, N'PAP-MAC-008', N'Maya Chica - Roja', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (119, N'PAP-MAC-009', N'Maya Chica - Azul Marino', 4, 0.7, 1.5, 1.1429, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (120, N'PAP-MAC-010', N'Maya Chica - Blanca', 4, 0.7, 1.5, 1.1429, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (121, N'UTE-CIN-001', N'Esponja de Colores (set)', 5, 1.5, 3, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (122, N'UTE-MAN-001', N'Estecas Modeladoras 8 Piezas', 5, 3, 4.5, 0.5, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (123, N'UTE-ESC-001', N'Cuaderno A4 Cuadriculado 100 hojas', 5, 2, 3.5, 0.75, 4, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (124, N'UTE-ESC-002', N'Cuaderno A4 Rayado 100 hojas', 5, 2, 3.5, 0.75, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (125, N'UTE-ESC-003', N'Cuaderno Doble Raya A4', 5, 2, 3.5, 0.75, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (126, N'UTE-ESC-004', N'Lápiz 2B N° 2', 5, 0.4, 0.8, 1, 4, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (127, N'UTE-ESC-005', N'Borrador Blanco Pequeño', 5, 0.3, 0.6, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (128, N'UTE-ESC-006', N'Tajador Plástico Simple', 5, 0.3, 0.6, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (129, N'UTE-ESC-007', N'Regla 30 cm Plástica', 5, 0.8, 1.5, 0.875, 4, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (130, N'UTE-ESC-008', N'Tijera Escolar Punta Roma', 5, 1.5, 3, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (131, N'UTE-ESC-009', N'Goma en Barra UHU / Silicona', 5, 1, 2, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (132, N'UTE-ESC-010', N'Plumón Delgado (set 12 colores)', 5, 3.5, 6, 0.7143, 4, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (133, N'UTE-ESC-011', N'Colores de Madera (set 12)', 5, 4, 7, 0.75, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (134, N'UTE-ESC-012', N'Folder Manila A4', 5, 0.3, 0.6, 1, 3, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (135, N'PIB-JUE-001', N'Cartas de Casino', 2, 3, 5, 0.6667, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (136, N'PIB-JUE-002', N'Dominó (28 fichas)', 2, 3.5, 5, 0.4286, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (137, N'PIB-JUE-003', N'Juego de Jás con Pimpón', 2, 4.5, 8, 0.7778, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (138, N'PIB-JUE-004', N'Regleta de 32 Piezas', 2, 12, 18, 0.5, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (139, N'PIB-FES-001', N'Serpentina Rayada de Colores', 2, 0.2, 0.5, 1.5, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (140, N'PIB-FES-002', N'Globos Pequeños de Carnaval', 2, 1, 2, 1, 6, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (141, N'TOC-HIG-001', N'Curita (Venda Adhesiva)', 1, 0.8, 1.5, 0.875, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (142, N'TOC-HIG-002', N'Algodón Hidrófilo (bolsa 50g)', 1, 1, 2, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (143, N'TOC-HIG-003', N'Vaselina Pequeña', 1, 1, 1.5, 0.5, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (144, N'TOC-HIG-004', N'Isopo (bolsa 100 unidades)', 1, 0.8, 1.5, 0.875, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (145, N'TOC-HIG-005', N'Jabonera Plástica', 1, 1, 2, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (146, N'TOC-CAB-001', N'Picarones Colegiales - Verde Limón', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (147, N'TOC-CAB-002', N'Picarones Colegiales - Verde Oscuro', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (148, N'TOC-CAB-003', N'Picarones Colegiales - Amarillo Oro', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (149, N'TOC-CAB-004', N'Picarones Colegiales - Azul Marino', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (150, N'TOC-CAB-005', N'Picarones Colegiales - Rojo y Blanco', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (151, N'TOC-CAB-006', N'Picarones Colegiales - Naranja', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (152, N'TOC-CAB-007', N'Picarones Colegiales - Blanco', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (153, N'TOC-CAB-008', N'Picarones Colegiales - Turquesa', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (154, N'TOC-CAB-009', N'Picarones Colegiales - Azul', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (155, N'TOC-CAB-010', N'Picarones Colegiales - Rojo', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (156, N'TOC-CAB-011', N'Picarones Colegiales - Guinda', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (157, N'TOC-CAB-012', N'Picarones Colegiales - Rosado', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (158, N'TOC-CAB-013', N'Picarones Colegiales - Negro', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (159, N'TOC-CAB-014', N'Picarones Colegiales - Amarillo', 1, 0.3, 0.6, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (160, N'TOC-CAB-015', N'Collete para Cabello - Turquesa', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (161, N'TOC-CAB-016', N'Collete para Cabello - Verde Limón', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (162, N'TOC-CAB-017', N'Collete para Cabello - Naranja', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (163, N'TOC-CAB-018', N'Collete para Cabello - Variado', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (164, N'TOC-CAB-019', N'Joyitas para el Cabello (set)', 1, 2, 3.5, 0.75, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (165, N'TOC-CAB-020', N'Rizador para Pestañas', 1, 4, 6, 0.5, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (166, N'TOC-PEI-001', N'Peine Pescadito', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (167, N'TOC-PEI-002', N'Peine Patrullero', 1, 0.3, 0.5, 0.6667, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (168, N'TOC-PEI-003', N'Peine Rastrillo', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (169, N'TOC-PEI-004', N'Patrullero Metálico', 1, 1, 2.5, 1.5, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (170, N'TOC-PEI-005', N'Peine Estándar', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (171, N'TOC-COS-001', N'Labial en Barra', 1, 1.5, 3, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (172, N'TOC-PIN-001', N'Pinzas Sin Diseño Estándar', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (173, N'TOC-PIN-002', N'Pinzas Con Diseño Estándar', 1, 0.5, 1, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (174, N'TOC-PIN-003', N'Pinzas Sin Diseño Grandes', 1, 1, 2, 1, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (175, N'TOC-ACC-001', N'Aros para Llaveros (set)', 1, 0.1, 0.3, 2, 7, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (176, N'LAM-EDU-001', N'Lámina Grande – Sistema Circulatorio', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (177, N'LAM-EDU-002', N'Lámina Grande – Sistema Óseo', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (178, N'LAM-EDU-003', N'Lámina Grande – Sistema Muscular', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (179, N'LAM-EDU-004', N'Lámina Grande – Sistema Digestivo', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (180, N'LAM-EDU-005', N'Lámina Grande – Sistema Nervioso', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (181, N'LAM-EDU-006', N'Lámina Grande – Sistema Urinario', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (182, N'LAM-EDU-007', N'Lámina Grande – Esqueleto Humano', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (183, N'LAM-EDU-008', N'Lámina Grande – Cuerpo de Niño', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (184, N'LAM-EDU-009', N'Lámina Grande – Cuerpo de Niña', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (185, N'LAM-GEO-001', N'Lámina Grande – Mapa Político del Perú', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (186, N'LAM-GEO-002', N'Lámina Grande – Mapa del Tahuantinsuyo', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (187, N'LAM-GEO-003', N'Lámina Grande – Mapamundi', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (188, N'LAM-GEO-004', N'Lámina Grande – Mapa del Callao', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (189, N'LAM-GEO-005', N'Lámina Grande – 4 Regiones Naturales', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (190, N'LAM-GEO-006', N'Lámina Grande – Mapa de Sudamérica', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (191, N'LAM-PAT-001', N'Lámina Grande – Símbolos Patrios', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (192, N'LAM-PAT-002', N'Lámina Grande – Bandera Nacional', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (193, N'LAM-PAT-003', N'Lámina Grande – Himno Nacional', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (194, N'LAM-PAT-004', N'Lámina Grande – José de San Martín', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (195, N'LAM-PAT-005', N'Lámina Grande – Miguel Grau', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (196, N'LAM-PAT-006', N'Lámina Grande – Tupac Amaru', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (197, N'LAM-PAT-007', N'Lámina Grande – Día de la Madre', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (198, N'LAM-PAT-008', N'Lámina Grande – Día del Padre', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (199, N'LAM-PAT-009', N'Lámina Grande – Señor de los Milagros', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (200, N'LAM-PAT-010', N'Lámina Grande – Santa Rosa de Lima', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (201, N'LAM-NAT-001', N'Lámina Grande – Animales Salvajes', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (202, N'LAM-NAT-002', N'Lámina Grande – Animales Domésticos', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (203, N'LAM-NAT-003', N'Lámina Grande – Animales de Granja', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (204, N'LAM-NAT-004', N'Lámina Grande – Flora y Fauna de la Costa', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (205, N'LAM-MAT-001', N'Lámina Grande – Tabla Periódica', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (206, N'LAM-MAT-002', N'Lámina Grande – Figuras Geométricas', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (207, N'LAM-MAT-003', N'Lámina Grande – Útiles Escolares', 3, 0.8, 1.5, 0.875, 5, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (208, N'PAP-CAR-001', N'Cartulina Corrugada Platinada', 4, 0.5, 1.0, 1.0, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (209, N'PAP-CAR-002', N'Cartulina Corrugada con Diseño', 4, 0.55, 1.1, 1.0, 1, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (210, N'PAP-CAR-003', N'Cartulina Escarchada', 4, 0.6, 1.2, 1.0, 2, '2025-02-09');
INSERT INTO dbo.Productos (ID_Producto, Codigo, NombreProducto, ID_Categoria, PrecioCompra, PrecioVenta, MargenGanancia, ID_Proveedor, FechaIngreso) VALUES (211, N'PAP-CAR-004', N'Cartulina Holográfica', 4, 0.7, 1.4, 1.0, 1, '2025-02-09');
SET IDENTITY_INSERT dbo.Productos OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 20: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Ubicaciones */

SET IDENTITY_INSERT dbo.Ubicaciones ON;
INSERT INTO dbo.Ubicaciones (ID_Ubicacion, NombreUbicacion, Descripcion) VALUES (1, N'Estand 01', N'Punto de venta');
INSERT INTO dbo.Ubicaciones (ID_Ubicacion, NombreUbicacion, Descripcion) VALUES (2, N'Estand 41', N'Almacén');
SET IDENTITY_INSERT dbo.Ubicaciones OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 21: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Inventario */

SET IDENTITY_INSERT dbo.Inventario ON;
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (1, 1, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (2, 2, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (3, 3, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (4, 4, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (5, 5, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (6, 6, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (7, 7, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (8, 8, 30, 150, N'ALTO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (9, 9, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (10, 10, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (11, 11, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (12, 12, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (13, 13, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (14, 14, 25, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (15, 15, 20, 100, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (16, 16, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (17, 17, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (18, 18, 20, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (19, 19, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (20, 20, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (21, 21, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (22, 22, 20, 100, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (23, 23, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (24, 24, 20, 100, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (25, 25, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (26, 26, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (27, 27, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (28, 28, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (29, 29, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (30, 30, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (31, 31, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (32, 32, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (33, 33, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (34, 34, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (35, 35, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (36, 36, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (37, 37, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (38, 38, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (39, 39, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (40, 40, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (41, 41, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (42, 42, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (43, 43, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (44, 44, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (45, 45, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (46, 46, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (47, 47, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (48, 48, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (49, 49, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (50, 50, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (51, 51, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (52, 52, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (53, 53, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (54, 54, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (55, 55, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (56, 56, 20, 100, N'ALTO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (57, 57, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (58, 58, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (59, 59, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (60, 60, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (61, 61, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (62, 62, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (63, 63, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (64, 64, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (65, 65, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (66, 66, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (67, 67, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (68, 68, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (69, 69, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (70, 70, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (71, 71, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (72, 72, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (73, 73, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (74, 74, 20, 100, N'ALTO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (75, 75, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (76, 76, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (77, 77, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (78, 78, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (79, 79, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (80, 80, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (81, 81, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (82, 82, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (83, 83, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (84, 84, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (85, 85, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (86, 86, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (87, 87, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (88, 88, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (89, 89, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (90, 90, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (91, 91, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (92, 92, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (93, 93, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (94, 94, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (95, 95, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (96, 96, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (97, 97, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (98, 98, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (99, 99, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (100, 100, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (101, 101, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (102, 102, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (103, 103, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (104, 104, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (105, 105, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (106, 106, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (107, 107, 10, 60, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (108, 108, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (109, 109, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (110, 110, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (111, 111, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (112, 112, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (113, 113, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (114, 114, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (115, 115, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (116, 116, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (117, 117, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (118, 118, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (119, 119, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (120, 120, 5, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (121, 121, 15, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (122, 122, 10, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (123, 123, 30, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (124, 124, 30, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (125, 125, 20, 100, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (126, 126, 50, 200, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (127, 127, 40, 150, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (128, 128, 30, 120, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (129, 129, 20, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (130, 130, 20, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (131, 131, 20, 80, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (132, 132, 15, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (133, 133, 15, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (134, 134, 50, 200, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (135, 135, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (136, 136, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (137, 137, 5, 25, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (138, 138, 3, 10, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (139, 139, 30, 150, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (140, 140, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (141, 141, 30, 150, N'ALTO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (142, 142, 10, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (143, 143, 8, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (144, 144, 8, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (145, 145, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (146, 146, 10, 50, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (147, 147, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (148, 148, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (149, 149, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (150, 150, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (151, 151, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (152, 152, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (153, 153, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (154, 154, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (155, 155, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (156, 156, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (157, 157, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (158, 158, 8, 40, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (159, 159, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (160, 160, 8, 40, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (161, 161, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (162, 162, 5, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (163, 163, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (164, 164, 8, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (165, 165, 5, 20, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (166, 166, 15, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (167, 167, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (168, 168, 15, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (169, 169, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (170, 170, 10, 50, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (171, 171, 8, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (172, 172, 8, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (173, 173, 8, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (174, 174, 8, 30, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (175, 175, 30, 150, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (176, 176, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (177, 177, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (178, 178, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (179, 179, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (180, 180, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (181, 181, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (182, 182, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (183, 183, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (184, 184, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (185, 185, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (186, 186, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (187, 187, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (188, 188, 3, 15, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (189, 189, 5, 20, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (190, 190, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (191, 191, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (192, 192, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (193, 193, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (194, 194, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (195, 195, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (196, 196, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (197, 197, 5, 30, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (198, 198, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (199, 199, 5, 25, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (200, 200, 3, 15, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (201, 201, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (202, 202, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (203, 203, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (204, 204, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (205, 205, 5, 20, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (206, 206, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (207, 207, 3, 15, N'BAJO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (208, 208, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (209, 209, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (210, 210, 10, 60, N'MEDIO', '2026-06-14');
INSERT INTO dbo.Inventario (ID_Inventario, ID_Producto, StockMinimo, StockMaximo, EstadoInventario, FechaActualizacion) VALUES (211, 211, 10, 60, N'MEDIO', '2026-06-14');
SET IDENTITY_INSERT dbo.Inventario OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 22: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Inventario_Stock */

INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (1, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (1, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (2, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (2, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (3, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (3, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (4, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (4, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (5, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (5, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (6, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (6, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (7, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (7, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (8, 1, 83);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (8, 2, 27);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (9, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (9, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (10, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (10, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (11, 1, 45);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (11, 2, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (12, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (12, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (13, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (13, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (14, 1, 53);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (14, 2, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (15, 1, 38);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (15, 2, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (16, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (16, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (17, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (17, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (18, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (18, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (19, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (19, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (20, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (20, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (21, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (21, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (22, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (22, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (23, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (23, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (24, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (24, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (25, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (25, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (26, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (26, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (27, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (27, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (28, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (28, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (29, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (29, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (30, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (30, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (31, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (31, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (32, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (32, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (33, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (33, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (34, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (34, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (35, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (35, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (36, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (36, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (37, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (37, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (38, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (38, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (39, 1, 11);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (39, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (40, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (40, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (41, 1, 13);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (41, 2, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (42, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (42, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (43, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (43, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (44, 1, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (44, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (45, 1, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (45, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (46, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (46, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (47, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (47, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (48, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (48, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (49, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (49, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (50, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (50, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (51, 1, 16);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (51, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (52, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (52, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (53, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (53, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (54, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (54, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (55, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (55, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (56, 1, 60);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (56, 2, 20);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (57, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (57, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (58, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (58, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (59, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (59, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (60, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (60, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (61, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (61, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (62, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (62, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (63, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (63, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (64, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (64, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (65, 1, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (65, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (66, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (66, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (67, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (67, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (68, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (68, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (69, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (69, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (70, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (70, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (71, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (71, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (72, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (72, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (73, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (73, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (74, 1, 53);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (74, 2, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (75, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (75, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (76, 1, 11);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (76, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (77, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (77, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (78, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (78, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (79, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (79, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (80, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (80, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (81, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (81, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (82, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (82, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (83, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (83, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (84, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (84, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (85, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (85, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (86, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (86, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (87, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (87, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (88, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (88, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (89, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (89, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (90, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (90, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (91, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (91, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (92, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (92, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (93, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (93, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (94, 1, 9);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (94, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (95, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (95, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (96, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (96, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (97, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (97, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (98, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (98, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (99, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (99, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (100, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (100, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (101, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (101, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (102, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (102, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (103, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (103, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (104, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (104, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (105, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (105, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (106, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (106, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (107, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (107, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (108, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (108, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (109, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (109, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (110, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (110, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (111, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (111, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (112, 1, 9);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (112, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (113, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (113, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (114, 1, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (114, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (115, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (115, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (116, 1, 21);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (116, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (117, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (117, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (118, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (118, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (119, 1, 19);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (119, 2, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (120, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (120, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (121, 1, 27);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (121, 2, 9);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (122, 1, 9);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (122, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (123, 1, 38);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (123, 2, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (124, 1, 38);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (124, 2, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (125, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (125, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (126, 1, 75);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (126, 2, 25);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (127, 1, 60);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (127, 2, 20);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (128, 1, 45);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (128, 2, 15);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (129, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (129, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (130, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (130, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (131, 1, 30);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (131, 2, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (132, 1, 19);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (132, 2, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (133, 1, 23);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (133, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (134, 1, 75);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (134, 2, 25);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (135, 1, 18);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (135, 2, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (136, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (136, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (137, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (137, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (138, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (138, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (139, 1, 71);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (139, 2, 24);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (140, 1, 17);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (140, 2, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (141, 1, 83);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (141, 2, 27);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (142, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (142, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (143, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (143, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (144, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (144, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (145, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (145, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (146, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (146, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (147, 1, 19);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (147, 2, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (148, 1, 26);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (148, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (149, 1, 14);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (149, 2, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (150, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (150, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (151, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (151, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (152, 1, 11);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (152, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (153, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (153, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (154, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (154, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (155, 1, 16);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (155, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (156, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (156, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (157, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (157, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (158, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (158, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (159, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (159, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (160, 1, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (160, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (161, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (161, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (162, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (162, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (163, 1, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (163, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (164, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (164, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (165, 1, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (165, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (166, 1, 22);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (166, 2, 7);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (167, 1, 13);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (167, 2, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (168, 1, 26);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (168, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (169, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (169, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (170, 1, 16);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (170, 2, 5);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (171, 1, 9);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (171, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (172, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (172, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (173, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (173, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (174, 1, 6);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (174, 2, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (175, 1, 66);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (175, 2, 22);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (176, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (176, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (177, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (177, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (178, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (178, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (179, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (179, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (180, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (180, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (181, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (181, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (182, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (182, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (183, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (183, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (184, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (184, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (185, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (185, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (186, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (186, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (187, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (187, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (188, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (188, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (189, 1, 10);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (189, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (190, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (190, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (191, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (191, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (192, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (192, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (193, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (193, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (194, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (194, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (195, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (195, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (196, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (196, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (197, 1, 11);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (197, 2, 4);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (198, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (198, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (199, 1, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (199, 2, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (200, 1, 3);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (200, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (201, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (201, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (202, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (202, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (203, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (203, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (204, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (204, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (205, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (205, 2, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (206, 1, 2);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (206, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (207, 1, 1);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (207, 2, 0);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (208, 1, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (208, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (209, 1, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (209, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (210, 1, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (210, 2, 8);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (211, 1, 12);
INSERT INTO dbo.Inventario_Stock (ID_Producto, ID_Ubicacion, Stock) VALUES (211, 2, 8);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 23: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Clientes */

SET IDENTITY_INSERT dbo.Clientes ON;
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (1, N'Rosa Elena', N'Quispe Huamán', N'41672093', N'945 210 873', N'Frecuente / Fiado', N'Pachacútec', '2024-03-12', 1, N'Madre de familia; lleva lista escolar mensual');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (2, N'Jorge Luis', N'Mendoza Ríos', N'45981230', N'987 654 321', N'Frecuente / Fiado', N'Pachacútec', '2024-05-20', 1, N'Docente del colegio cercano');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (3, N'Lucía Fernanda', N'Paredes Salas', N'47123456', N'912 345 678', N'Frecuente', N'Ventanilla', '2025-02-03', 1, N'Compra semanal de útiles para sus hijos');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (4, N'Carlos Alberto', N'Vega Lozano', N'44567812', N'923 456 781', N'Frecuente / Fiado', N'Pachacútec', '2024-06-15', 0, N'Vende impresiones a terceros; cliente del Estand 40 (esta semana solo registró crédito, sin compra al contado)');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (5, N'María Isabel', N'Torres Campos', N'48912345', N'934 567 892', N'Frecuente', N'Pachacútec', '2025-01-10', 0, N'Madre de familia, 3 hijos en edad escolar (sin compra esta semana muestra)');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (6, N'Luis Fernando', N'Chávez Ramos', N'43215678', N'956 781 234', N'Frecuente / Fiado', N'Ventanilla', '2024-04-22', 1, N'Cliente desde la apertura del Estand 01');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (7, N'Diana Patricia', N'Flores Núñez', N'46789123', N'967 812 345', N'Frecuente', N'Pachacútec', '2025-03-05', 1, N'Pedidos frecuentes por WhatsApp');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (8, N'Pedro Pablo', N'Rojas Medina', N'42345678', N'978 123 456', N'Frecuente / Fiado', N'Pachacútec', '2024-02-18', 0, N'Crédito recurrente, paga fin de mes (sin compra al contado esta semana)');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (9, N'Carmen Rosa', N'Huanca Ttito', N'49876543', N'989 234 567', N'Frecuente', N'Ventanilla', '2025-05-30', 1, N'Compra material para manualidades');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (10, N'Miguel Ángel', N'Sánchez Vargas', N'41098765', N'990 345 678', N'Frecuente / Fiado', N'Pachacútec', '2024-01-08', 0, N'Cliente antiguo, buen historial de pago (esta semana solo crédito)');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (11, N'Yesenia Milagros', N'Cruz Aquino', N'45123987', N'901 456 789', N'Frecuente', N'Pachacútec', '2025-04-14', 1, N'Tía encargada de recoger útiles de sobrinos');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (12, N'Esteban Joel', N'Palacios Díaz', N'47654321', N'912 567 890', N'Frecuente / Fiado', N'Ventanilla', '2024-03-25', 0, N'Crédito por temporada escolar (sin compra al contado esta semana)');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (13, N'Cliente Mostrador 01', N'(no identificado)', NULL, N'No registrado', N'Ocasional', N'Pachacútec', NULL, 11, N'Compra puntual en mostrador, sin datos personales');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (14, N'Cliente Mostrador 02', N'(no identificado)', NULL, N'No registrado', N'Ocasional', N'Pachacútec', NULL, 11, N'Estudiantes en horario de ingreso/salida escolar');
INSERT INTO dbo.Clientes (ID_Cliente, Nombres, Apellidos, DNI, Telefono, TipoCliente, Distrito, FechaRegistro, NCompraSemanaMuestra, Observacion) VALUES (15, N'Cliente WhatsApp 01', N'(no identificado)', NULL, N'No registrado', N'Ocasional', N'Ventanilla', NULL, 6, N'Pedidos puntuales por WhatsApp, recojo en tienda');
SET IDENTITY_INSERT dbo.Clientes OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 24: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Usuarios_Empleado */

SET IDENTITY_INSERT dbo.Usuarios_Empleados ON;
INSERT INTO dbo.Usuarios_Empleados (ID_Empleado, Nombres, Apellidos, DNI, Cargo, Telefono, Edad, FechaNacimiento, FechaIngresoLaboral, UsuarioSistema, ContrasenaHash, RolAcceso, Estado) VALUES (1, N'Petronila', N'Morales Cherre', N'02848724', N'Administradora General', N'932 396 811', 54, '1972-05-13', '2019-03-01', N'pmorales', NULL, N'Administrador (acceso total)', N'Activo');
INSERT INTO dbo.Usuarios_Empleados (ID_Empleado, Nombres, Apellidos, DNI, Cargo, Telefono, Edad, FechaNacimiento, FechaIngresoLaboral, UsuarioSistema, ContrasenaHash, RolAcceso, Estado) VALUES (2, N'Rodrigo Ismael', N'Santiago Morales', N'72601318', N'Vendedor / Administrador del Sistema', N'908 975 001', 20, '2006-03-02', '2026-01-15', N'rsantiago', NULL, N'Administrador del Sistema', N'Activo');
INSERT INTO dbo.Usuarios_Empleados (ID_Empleado, Nombres, Apellidos, DNI, Cargo, Telefono, Edad, FechaNacimiento, FechaIngresoLaboral, UsuarioSistema, ContrasenaHash, RolAcceso, Estado) VALUES (3, N'Mauro Gonzalo', N'Santiago Quincho', N'48215963*', N'Vendedor', N'946 059 639', 57, '1968-10-20', '2021-06-10', N'msantiago', NULL, N'Vendedor', N'Activo');
SET IDENTITY_INSERT dbo.Usuarios_Empleados OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 25: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* =========================================================================
   INSERTS - Ventas
   ========================================================================= */

SET IDENTITY_INSERT dbo.Ventas ON;
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (1, '2026-06-08', N'Lunes', '07:15', 13, N'Presencial', 2, 11.5);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (2, '2026-06-08', N'Lunes', '08:05', 14, N'Presencial', 3, 17.9);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (3, '2026-06-08', N'Lunes', '13:10', 1, N'Presencial', 2, 7.0);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (4, '2026-06-08', N'Lunes', '14:00', 14, N'Presencial', 3, 23.5);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (5, '2026-06-08', N'Lunes', '17:30', 15, N'WhatsApp', 2, 17.3);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (6, '2026-06-09', N'Martes', '07:20', 13, N'Presencial', 3, 11.1);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (7, '2026-06-09', N'Martes', '08:10', 2, N'Presencial', 2, 6.9);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (8, '2026-06-09', N'Martes', '12:50', 14, N'Presencial', 3, 30.9);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (9, '2026-06-09', N'Martes', '13:40', 15, N'WhatsApp', 2, 22.3);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (10, '2026-06-09', N'Martes', '16:15', 13, N'Presencial', 3, 11.3);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (11, '2026-06-10', N'Miércoles', '07:10', 14, N'Presencial', 2, 14.0);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (12, '2026-06-10', N'Miércoles', '07:55', 3, N'Presencial', 3, 16.6);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (13, '2026-06-10', N'Miércoles', '13:05', 13, N'Presencial', 2, 23.7);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (14, '2026-06-10', N'Miércoles', '14:10', 15, N'WhatsApp', 3, 30.0);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (15, '2026-06-10', N'Miércoles', '18:00', 14, N'Presencial', 2, 9.6);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (16, '2026-06-11', N'Jueves', '07:25', 13, N'Presencial', 3, 14.2);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (17, '2026-06-11', N'Jueves', '08:15', 6, N'Presencial', 2, 16.9);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (18, '2026-06-11', N'Jueves', '13:00', 14, N'Presencial', 3, 11.4);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (19, '2026-06-11', N'Jueves', '14:20', 15, N'WhatsApp', 2, 8.7);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (20, '2026-06-11', N'Jueves', '17:45', 13, N'Presencial', 3, 24.2);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (21, '2026-06-12', N'Viernes', '07:05', 14, N'Presencial', 1, 20.8);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (22, '2026-06-12', N'Viernes', '07:50', 7, N'Presencial', 2, 16.5);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (23, '2026-06-12', N'Viernes', '13:15', 13, N'Presencial', 3, 15.8);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (24, '2026-06-12', N'Viernes', '14:05', 9, N'Presencial', 2, 13.5);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (25, '2026-06-12', N'Viernes', '18:10', 15, N'WhatsApp', 3, 27.7);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (26, '2026-06-13', N'Sábado', '08:00', 14, N'Presencial', 1, 9.7);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (27, '2026-06-13', N'Sábado', '09:30', 13, N'Presencial', 2, 8.3);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (28, '2026-06-13', N'Sábado', '11:00', 11, N'Presencial', 3, 17.6);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (29, '2026-06-13', N'Sábado', '12:30', 14, N'Presencial', 2, 33.7);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (30, '2026-06-13', N'Sábado', '16:00', 13, N'Presencial', 3, 20.5);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (31, '2026-06-14', N'Domingo', '09:00', 13, N'Presencial', 1, 15.9);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (32, '2026-06-14', N'Domingo', '10:30', 14, N'Presencial', 2, 12.0);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (33, '2026-06-14', N'Domingo', '11:45', 15, N'WhatsApp', 2, 12.6);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (34, '2026-06-14', N'Domingo', '12:30', 13, N'Presencial', 3, 12.2);
INSERT INTO dbo.Ventas (ID_Venta, Fecha, Dia, HoraAprox, ID_Cliente, CanalVenta, ID_Empleado, MontoTotal) VALUES (35, '2026-06-14', N'Domingo', '13:15', 14, N'Presencial', 3, 17.9);
SET IDENTITY_INSERT dbo.Ventas OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 26: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Detalle_Venta */

INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (1, 164, 1, 3.5, 0.0, 3.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (1, 7, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (1, 71, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (1, 58, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (2, 189, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (2, 174, 6, 2, 0.0, 12);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (2, 140, 1, 2, 0.0, 2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (2, 152, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (3, 9, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (3, 24, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (3, 60, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (3, 155, 1, 0.6, 0.0, 0.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (4, 144, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (4, 184, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (4, 180, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (4, 108, 2, 2, 0.0, 4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (5, 115, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (5, 72, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (5, 195, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (5, 179, 4, 1.5, 0.0, 6.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (6, 88, 3, 0.6, 0.0, 1.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (6, 40, 2, 2, 0.0, 4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (6, 196, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (6, 27, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (7, 98, 1, 0.9, 0.0, 0.9);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (7, 92, 3, 0.9, 0.0, 2.7);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (7, 155, 3, 0.6, 0.0, 1.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (7, 207, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (8, 187, 4, 1.5, 0.0, 6.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (8, 138, 1, 18, 0.0, 18);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (8, 97, 1, 0.9, 0.0, 0.9);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (8, 142, 3, 2, 0.0, 6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (9, 161, 5, 1, 0.0, 5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (9, 93, 5, 0.9, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (9, 50, 6, 2, 0.0, 12);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (9, 18, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (10, 170, 2, 1, 0.0, 2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (10, 198, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (10, 21, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (10, 26, 4, 0.8, 0.0, 3.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (11, 72, 4, 0.8, 0.0, 3.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (11, 163, 3, 1, 0.0, 3);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (11, 42, 3, 2, 0.0, 6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (11, 91, 2, 0.9, 0.0, 1.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (12, 172, 3, 1, 0.0, 3);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (12, 180, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (12, 166, 1, 1, 0.0, 1);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (12, 156, 6, 0.6, 0.0, 3.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (13, 44, 5, 2, 0.0, 10);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (13, 187, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (13, 42, 4, 2, 0.0, 8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (13, 98, 3, 0.9, 0.0, 2.7);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (14, 164, 6, 3.5, 0.0, 21.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (14, 143, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (14, 176, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (14, 197, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (15, 59, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (15, 207, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (15, 103, 3, 0.9, 0.0, 2.7);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (15, 17, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (16, 146, 6, 0.6, 0.0, 3.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (16, 81, 2, 0.6, 0.0, 1.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (16, 168, 4, 1, 0.0, 4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (16, 102, 6, 0.9, 0.0, 5.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (17, 118, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (17, 68, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (17, 64, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (17, 144, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (18, 68, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (18, 150, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (18, 150, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (18, 93, 2, 0.9, 0.0, 1.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (19, 36, 5, 1, 0.0, 5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (19, 127, 1, 0.6, 0.0, 0.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (19, 194, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (19, 29, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (20, 161, 2, 1, 0.0, 2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (20, 203, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (20, 109, 5, 2, 0.0, 10);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (20, 17, 4, 0.8, 0.0, 3.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (21, 98, 5, 0.9, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (21, 120, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (21, 65, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (21, 3, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (22, 185, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (22, 175, 5, 0.3, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (22, 193, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (22, 197, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (23, 88, 1, 0.6, 0.0, 0.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (23, 76, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (23, 41, 4, 2, 0.0, 8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (23, 1, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (24, 185, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (24, 129, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (24, 130, 1, 3, 0.0, 3);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (24, 161, 3, 1, 0.0, 3);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (25, 164, 5, 3.5, 0.0, 17.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (25, 156, 2, 0.6, 0.0, 1.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (25, 40, 3, 2, 0.0, 6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (25, 196, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (26, 139, 5, 0.5, 0.0, 2.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (26, 1, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (26, 83, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (26, 5, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (27, 93, 3, 0.9, 0.0, 2.7);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (27, 62, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (27, 62, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (27, 21, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (28, 188, 4, 1.5, 0.0, 6.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (28, 209, 1, 1.1, 0.0, 1.1);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (28, 195, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (28, 197, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (29, 33, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (29, 122, 5, 4.5, 0.0, 22.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (29, 43, 2, 2, 0.0, 4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (29, 156, 4, 0.6, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (30, 55, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (30, 194, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (30, 177, 2, 1.5, 0.0, 3.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (30, 183, 3, 1.5, 0.0, 4.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (31, 103, 6, 0.9, 0.0, 5.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (31, 167, 3, 0.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (31, 113, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (31, 116, 1, 1.5, 0.0, 1.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (32, 64, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (32, 17, 3, 0.8, 0.0, 2.4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (32, 6, 5, 0.8, 0.0, 4.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (32, 142, 2, 2, 0.0, 4);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (33, 151, 2, 0.6, 0.0, 1.2);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (33, 2, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (33, 182, 6, 1.5, 0.0, 9.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (33, 16, 2, 0.8, 0.0, 1.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (34, 18, 1, 0.8, 0.0, 0.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (34, 85, 1, 0.6, 0.0, 0.6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (34, 132, 1, 6, 0.0, 6);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (34, 72, 6, 0.8, 0.0, 4.8);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (35, 125, 2, 3.5, 0.0, 7.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (35, 139, 2, 0.5, 0.0, 1.0);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (35, 186, 5, 1.5, 0.0, 7.5);
INSERT INTO dbo.Detalle_Venta (ID_Venta, ID_Producto, Cantidad, PrecioUnitario, Descuento, SubTotal) VALUES (35, 148, 4, 0.6, 0.0, 2.4);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 27: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Movimientos_Inventario */

SET IDENTITY_INSERT dbo.Movimientos_Inventario ON;
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (1, 9, N'Traslado', 15, '2026-06-08', 2, 1, NULL, N'Reposición por stock bajo', 2);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (2, 10, N'Traslado', 15, '2026-06-08', 2, 1, NULL, N'Reposición por stock bajo', 2);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (3, 12, N'Traslado', 18, '2026-06-09', 2, 1, NULL, N'Reposición por stock bajo', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (4, 75, N'Entrada por compra', 80, '2026-06-09', NULL, 2, 1, N'Compra mensual de reposición', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (5, 210, N'Traslado', 10, '2026-06-10', 1, 2, NULL, N'Excedente de temporada baja', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (6, 1, N'Salida por venta', 8, '2026-06-10', 1, NULL, NULL, N'Descuento automático por ventas del día', 2);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (7, 126, N'Entrada por compra', 20, '2026-06-10', NULL, 2, 3, N'Reposición campaña escolar', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (8, 172, N'Traslado', 12, '2026-06-11', 2, 1, NULL, N'Reposición por alta demanda', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (9, 39, N'Ajuste', -2, '2026-06-11', 1, NULL, NULL, N'Diferencia detectada en conteo físico', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (10, 137, N'Pérdida', -3, '2026-06-11', 1, NULL, NULL, N'Productos dañados por humedad', 2);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (11, 55, N'Traslado', 25, '2026-06-12', 2, 1, NULL, N'Reposición fin de semana', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (12, 179, N'Entrada por compra', 30, '2026-06-12', NULL, 2, 5, N'Pedido mensual de láminas', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (13, 8, N'Salida por venta', 12, '2026-06-12', 1, NULL, NULL, N'Descuento automático por ventas del día', 2);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (14, 160, N'Pérdida', -2, '2026-06-13', 1, NULL, NULL, N'Producto extraviado, no se ubicó en conteo', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (15, 208, N'Traslado', 10, '2026-06-13', 2, 1, NULL, N'Reposición por venta del fin de semana', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (16, 140, N'Entrada por compra', 15, '2026-06-13', NULL, 2, 6, N'Reposición de temporada', 3);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (17, 22, N'Ajuste', 4, '2026-06-14', 2, NULL, NULL, N'Corrección de conteo físico (sobrante)', 1);
INSERT INTO dbo.Movimientos_Inventario (ID_Movimiento, ID_Producto, TipoMovimiento, Cantidad, Fecha, ID_UbicacionOrigen, ID_UbicacionDestino, ID_ProveedorOrigen, Motivo, ID_Empleado) VALUES (18, 133, N'Salida por venta', 6, '2026-06-14', 1, NULL, NULL, N'Descuento automático por ventas del día', 2);
SET IDENTITY_INSERT dbo.Movimientos_Inventario OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 28: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/*INSERTS - Creditos_Fiados*/

SET IDENTITY_INSERT dbo.Creditos_Fiados ON;
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (1, 1, '2026-06-09', 11.2, '2026-06-23', N'Pendiente', N'Paga quincenalmente | Detalle original en cuaderno fisico: "1 paquete de cartulinas, 2 plumones, 1 goma"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (2, 2, '2026-06-10', 5.0, '2026-06-17', N'Vencido', N'Recordar por WhatsApp | Detalle original en cuaderno fisico: "5 microporosos escarchados, 1 cinta de agua"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (3, 4, '2026-06-08', 10.5, '2026-06-15', N'Pagado', N'Pagó el 14/06/2026 | Detalle original en cuaderno fisico: "Servicio de impresión (40 hojas) + 1 folder"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (4, 6, '2026-06-11', 9.2, '2026-06-25', N'Pendiente', N'Cliente de confianza desde 2024 | Detalle original en cuaderno fisico: "1 cartuchera, 1 set de colores, 1 tajador"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (5, 8, '2026-06-07', 14.6, '2026-06-30', N'Pendiente', N'Paga fin de mes | Detalle original en cuaderno fisico: "Lista escolar completa (cuaderno, lápices, borrador)"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (6, 10, '2026-06-12', 8.0, '2026-06-19', N'Pendiente', N'Vence hoy; recordar antes del cierre | Detalle original en cuaderno fisico: "2 témperas, 1 pincel, 1 mica A4"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (7, 12, '2026-06-05', 10.8, '2026-06-20', N'Pendiente', N'Crédito alto; requiere seguimiento | Detalle original en cuaderno fisico: "1 mochila pequeña, 3 cuadernos"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (8, 1, '2026-05-02', 11.8, '2026-05-16', N'Pagado', N'Pagó completo el 14/05/2026 | Detalle original en cuaderno fisico: "Útiles varios (mes anterior)"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (9, 6, '2026-04-20', 8.6, '2026-05-04', N'Vencido', N'Pendiente de cobro hace más de un mes | Detalle original en cuaderno fisico: "Materiales para manualidades"');
INSERT INTO dbo.Creditos_Fiados (ID_Credito, ID_Cliente, FechaCredito, MontoAdeudado, FechaVencimiento, EstadoPago, Observacion) VALUES (10, 10, '2026-03-15', 5.2, '2026-03-29', N'Pagado', N'Cliente con buen historial de pago | Detalle original en cuaderno fisico: "Lista escolar (campaña de marzo)"');
SET IDENTITY_INSERT dbo.Creditos_Fiados OFF;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 29: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* INSERTS - Detalle_Credito*/

INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (1, 63, 4, 0.8, 3.2);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (1, 207, 4, 1.5, 6.0);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (1, 49, 1, 2, 2);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (2, 25, 4, 0.8, 3.2);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (2, 91, 2, 0.9, 1.8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (3, 106, 4, 2, 8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (3, 187, 1, 1.5, 1.5);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (3, 173, 1, 1, 1);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (4, 16, 4, 0.8, 3.2);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (4, 187, 3, 1.5, 4.5);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (4, 205, 1, 1.5, 1.5);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (5, 64, 2, 0.8, 1.6);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (5, 49, 5, 2, 10);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (5, 115, 2, 1.5, 3.0);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (6, 109, 2, 2, 4);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (6, 72, 4, 0.8, 3.2);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (6, 64, 1, 0.8, 0.8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (7, 114, 5, 1.5, 7.5);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (7, 26, 1, 0.8, 0.8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (7, 167, 5, 0.5, 2.5);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (8, 4, 1, 0.8, 0.8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (8, 193, 2, 1.5, 3.0);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (8, 43, 4, 2, 8);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (9, 125, 2, 3.5, 7.0);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (9, 55, 2, 0.8, 1.6);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (10, 16, 2, 0.8, 1.6);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (10, 98, 1, 0.9, 0.9);
INSERT INTO dbo.Detalle_Credito (ID_Credito, ID_Producto, Cantidad, PrecioUnitario, SubTotal) VALUES (10, 100, 3, 0.9, 2.7);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 30: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* =========================================================================
   CONSULTAS SQL - Apartado 6.5 del informe
   15 consultas que responden a las necesidades de informacion del apartado 2.3.
   Cada una corresponde exactamente a la Consulta N documentada en el informe.
   ========================================================================= */

/* Consulta 1: Stock de un producto por ubicacion
   Objetivo: consultar de forma inmediata la ubicacion y disponibilidad
   de un producto (necesidad 2.3, items 1 y 2). */
SELECT p.Codigo, p.NombreProducto,
    ISNULL(e01.Stock,0) AS StockEstand01,
    ISNULL(e41.Stock,0) AS StockEstand41,
    ISNULL(e01.Stock,0) + ISNULL(e41.Stock,0) AS StockTotal
FROM dbo.Productos p
LEFT JOIN dbo.Inventario_Stock e01
    ON e01.ID_Producto = p.ID_Producto AND e01.ID_Ubicacion = 1
LEFT JOIN dbo.Inventario_Stock e41
    ON e41.ID_Producto = p.ID_Producto AND e41.ID_Ubicacion = 2
WHERE p.ID_Producto = 4;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 31: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 2: Alerta de productos por debajo del stock minimo
   Objetivo: detectar productos con existencias insuficientes para
   generar alertas de reposicion (necesidad 2.3: registros organizados
   y actualizados). */

SELECT p.Codigo, p.NombreProducto,
    (ISNULL(e01.Stock,0) + ISNULL(e41.Stock,0)) AS StockTotal,
    i.StockMinimo
FROM dbo.Inventario i
JOIN dbo.Productos p ON p.ID_Producto = i.ID_Producto
LEFT JOIN dbo.Inventario_Stock e01
    ON e01.ID_Producto = p.ID_Producto AND e01.ID_Ubicacion = 1
LEFT JOIN dbo.Inventario_Stock e41
    ON e41.ID_Producto = p.ID_Producto AND e41.ID_Ubicacion = 2
WHERE (ISNULL(e01.Stock,0) + ISNULL(e41.Stock,0)) < i.StockMinimo
ORDER BY StockTotal ASC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 32: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 3: Ingreso total de ventas por dia
   Objetivo: registrar cada venta y generar reportes historicos de
   ingresos (necesidad 2.3: registrar cada venta y generar reportes
   de ingresos). */
SELECT Fecha, Dia, COUNT(*) AS NumVentas, SUM(MontoTotal) AS TotalDia
FROM dbo.Ventas
GROUP BY Fecha, Dia
ORDER BY Fecha;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 33: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 4: Top 10 de productos mas vendidos
   Objetivo: identificar los productos mas vendidos y su desempeno
   comercial (necesidad 2.3: productos mas vendidos). */
SELECT TOP 10
    p.Codigo, p.NombreProducto,
    SUM(dv.Cantidad) AS CantidadVendida,
    SUM(dv.SubTotal) AS IngresoGenerado
FROM dbo.Detalle_Venta dv
JOIN dbo.Productos p ON p.ID_Producto = dv.ID_Producto
GROUP BY p.ID_Producto, p.Codigo, p.NombreProducto
ORDER BY CantidadVendida DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 34: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 5: Ingresos y ticket promedio por canal de venta
   Objetivo: comparar el desempeno del canal presencial frente al
   canal WhatsApp (contexto operativo del apartado 1.2). */
SELECT CanalVenta,
    COUNT(*) AS NumVentas,
    SUM(MontoTotal) AS IngresoTotal,
    ROUND(AVG(MontoTotal), 2) AS TicketPromedio
FROM dbo.Ventas
GROUP BY CanalVenta;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 35: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 6: Detalle completo de una venta
   Objetivo: reconstruir en una sola consulta los productos, cantidades
   y montos de una venta puntual (trazabilidad de DETALLE_VENTA,
   apartado 3.5). */
SELECT v.ID_Venta, v.Fecha, v.HoraAprox,
    ISNULL(c.Nombres + ' ' + c.Apellidos, 'Sin cliente') AS Cliente,
    e.Nombres + ' ' + e.Apellidos AS Vendedor,
    v.CanalVenta, p.NombreProducto,
    dv.Cantidad, dv.PrecioUnitario, dv.SubTotal
FROM dbo.Ventas v
JOIN dbo.Detalle_Venta dv ON dv.ID_Venta = v.ID_Venta
JOIN dbo.Productos p ON p.ID_Producto = dv.ID_Producto
LEFT JOIN dbo.Clientes c ON c.ID_Cliente = v.ID_Cliente
JOIN dbo.Usuarios_Empleados e ON e.ID_Empleado = v.ID_Empleado
WHERE v.ID_Venta = 8;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 36: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 7: Creditos pendientes y vencidos
   Objetivo: registrar y consultar de forma rapida los creditos
   otorgados y su estado (necesidad 2.3: creditos otorgados y fechas
   de pago). */
SELECT c.Nombres + ' ' + c.Apellidos AS Cliente,
    cr.ID_Credito, cr.FechaCredito, cr.FechaVencimiento,
    cr.MontoAdeudado, cr.EstadoPago
FROM dbo.Creditos_Fiados cr
JOIN dbo.Clientes c ON c.ID_Cliente = cr.ID_Cliente
WHERE cr.EstadoPago IN (N'Pendiente', N'Vencido')
ORDER BY cr.FechaVencimiento;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 37: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 8: Total adeudado por cliente
   Objetivo: consolidar la deuda activa por cliente para priorizar
   la gestion de cobranza. */
SELECT c.Nombres + ' ' + c.Apellidos AS Cliente,
    COUNT(*) AS NumCreditos,
    SUM(cr.MontoAdeudado) AS TotalAdeudado
FROM dbo.Creditos_Fiados cr
JOIN dbo.Clientes c ON c.ID_Cliente = cr.ID_Cliente
WHERE cr.EstadoPago <> N'Pagado'
GROUP BY cr.ID_Cliente, c.Nombres, c.Apellidos
ORDER BY TotalAdeudado DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 38: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 9: Traslados de mercaderia entre Estand 41 y Estand 01
   Objetivo: registrar y consultar los movimientos y ubicaciones de
   cada producto (necesidad 2.3: movimientos y ubicaciones). */
SELECT m.Fecha, p.Codigo, p.NombreProducto, m.Cantidad,
    uo.NombreUbicacion AS Origen, ud.NombreUbicacion AS Destino,
    e.Nombres + ' ' + e.Apellidos AS Empleado
FROM dbo.Movimientos_Inventario m
JOIN dbo.Productos p ON p.ID_Producto = m.ID_Producto
LEFT JOIN dbo.Ubicaciones uo ON uo.ID_Ubicacion = m.ID_UbicacionOrigen
LEFT JOIN dbo.Ubicaciones ud ON ud.ID_Ubicacion = m.ID_UbicacionDestino
JOIN dbo.Usuarios_Empleados e ON e.ID_Empleado = m.ID_Empleado
WHERE m.TipoMovimiento = N'Traslado'
ORDER BY m.Fecha;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 39: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 10: Top 10 de productos con mayor margen de ganancia
   Objetivo: priorizar la exhibicion de productos mas rentables (dato
   de sensibilidad alta segun el apartado 2.5). */
SELECT TOP 10
    Codigo, NombreProducto, PrecioCompra, PrecioVenta,
    ROUND(MargenGanancia * 100, 2) AS MargenPorcentaje
FROM dbo.Productos
ORDER BY MargenGanancia DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 40: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 11: Ranking de clientes por monto total comprado
   Objetivo: identificar a los clientes con mayor volumen de compra
   para fidelizacion. */
SELECT TOP 8
    ISNULL(c.Nombres + ' ' + c.Apellidos, 'Sin identificar') AS Cliente,
    COUNT(v.ID_Venta) AS NumCompras,
    SUM(v.MontoTotal) AS TotalComprado
FROM dbo.Ventas v
JOIN dbo.Clientes c ON c.ID_Cliente = v.ID_Cliente
GROUP BY v.ID_Cliente, c.Nombres, c.Apellidos
ORDER BY TotalComprado DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 41: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 12: Ventas registradas por cada empleado
   Objetivo: registrar y consultar de forma rapida que usuario del
   sistema registro cada venta (relacion REGISTRA, apartado 3.4). */
SELECT e.Nombres + ' ' + e.Apellidos AS Empleado, e.Cargo,
    COUNT(v.ID_Venta) AS NumVentas,
    SUM(v.MontoTotal) AS IngresoGenerado
FROM dbo.Ventas v
JOIN dbo.Usuarios_Empleados e ON e.ID_Empleado = v.ID_Empleado
GROUP BY v.ID_Empleado, e.Nombres, e.Apellidos, e.Cargo
ORDER BY NumVentas DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 42: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 13: Productos sin movimiento de inventario registrado
   Objetivo: detectar productos de baja rotacion o sin trazabilidad
   de movimientos, para revision de stock (necesidad 2.3: trazabilidad
   de productos). */
SELECT p.Codigo, p.NombreProducto, cat.NombreCategoria
FROM dbo.Productos p
JOIN dbo.Categorias cat ON cat.ID_Categoria = p.ID_Categoria
WHERE p.ID_Producto NOT IN (
    SELECT DISTINCT ID_Producto FROM dbo.Movimientos_Inventario
);
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 43: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 14: Ingresos por categoria de producto
   Objetivo: analizar ingresos y rentabilidad por categoria (necesidad
   2.3: analisis de ingresos y rentabilidad del negocio). */
SELECT cat.NombreCategoria,
    COUNT(dv.ID_Detalle) AS NumLineasVenta,
    SUM(dv.Cantidad) AS UnidadesVendidas,
    SUM(dv.SubTotal) AS IngresoTotal
FROM dbo.Detalle_Venta dv
JOIN dbo.Productos p ON p.ID_Producto = dv.ID_Producto
JOIN dbo.Categorias cat ON cat.ID_Categoria = p.ID_Categoria
GROUP BY cat.ID_Categoria, cat.NombreCategoria
ORDER BY IngresoTotal DESC;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 44: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
BEGIN
    BEGIN TRY
/* Consulta 15: Detalle completo de un credito ("fiado")
   Objetivo: registrar y consultar de forma rapida los creditos
   otorgados, los productos asociados y las fechas de pago
   (necesidad 2.3). */
SELECT cr.ID_Credito, c.Nombres + ' ' + c.Apellidos AS Cliente,
    cr.FechaCredito, cr.FechaVencimiento,
    p.NombreProducto, dc.Cantidad, dc.PrecioUnitario, dc.SubTotal,
    cr.EstadoPago
FROM dbo.Creditos_Fiados cr
JOIN dbo.Clientes c ON c.ID_Cliente = cr.ID_Cliente
JOIN dbo.Detalle_Credito dc ON dc.ID_Credito = cr.ID_Credito
JOIN dbo.Productos p ON p.ID_Producto = dc.ID_Producto
WHERE cr.ID_Credito = 1;
    END TRY
    BEGIN CATCH
        UPDATE #LibreriaSM_BaseInstallGuard SET Estado = 2;
        PRINT CONCAT(N'Instalacion detenida por un error en el bloque de origen 45: ', ERROR_MESSAGE());
        THROW;
    END CATCH;
END;
GO

IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 1)
    PRINT N'INSTALACION COMPLETADA: base, tablas, vista, indices y datos fueron creados.';
ELSE IF EXISTS (SELECT 1 FROM #LibreriaSM_BaseInstallGuard WHERE Estado = 0)
    PRINT N'INSTALACION OMITIDA: la base ya existia y no se modifico.';
ELSE
    PRINT N'INSTALACION INTERRUMPIDA: revise el primer error mostrado; no se ejecutaron los bloques posteriores.';

DROP TABLE #LibreriaSM_BaseInstallGuard;
GO
