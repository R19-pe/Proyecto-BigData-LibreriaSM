# PASO 5 | ETL de ventas desde LibreriaEstand01 hacia DW_LibreriaSM
# Requiere pandas, pyodbc y el controlador ODBC indicado en el informe.

"""ETL de ventas de Librería S&M hacia DW_LibreriaSM.
Requisitos:
    py -m pip install pandas pyodbc
Antes de ejecutar:
    1. Ejecutar Paso5_1_Crear_DW_LibreriaSM.sql en SSMS.
    2. Confirmar el nombre de la instancia SQL Server en SQL_SERVER.
    3. Tener instalado un controlador ODBC compatible.
    4. Ejecutar: py Paso5_2_ETL_LibreriaSM.py
El proceso carga una fila de FactVenta por cada fila de Detalle_Venta.
No copia DNI, teléfonos ni nombres de clientes al Data Warehouse.
"""
from __future__ import annotations
import os
import sys
from datetime import date, datetime, time
from typing import Any
import pandas as pd
import pyodbc
SQL_SERVER = os.getenv("SQL_SERVER", r"DESKTOP-SFKU4AE\SQLEXPRESS")
SQL_DRIVER = os.getenv("SQL_DRIVER", "ODBC Driver 18 for SQL Server")
SOURCE_DB = "LibreriaEstand01"
TARGET_DB = "DW_LibreriaSM"
PROCESS_NAME = "ETL_Ventas_LibreriaSM"
SOURCE_QUERY = r"""
SELECT
    v.ID_Venta,
    v.Fecha,
    v.HoraAprox,
    v.ID_Cliente,
    v.CanalVenta,
    v.ID_Empleado,
    d.ID_Detalle,
    d.ID_Producto,
    p.Codigo,
    p.NombreProducto,
    c.NombreCategoria,
    cl.TipoCliente,
    cl.Distrito,
    e.Cargo,
    e.RolAcceso,
    d.Cantidad,
    d.PrecioUnitario,
    d.Descuento,
    d.SubTotal
FROM dbo.Ventas AS v
INNER JOIN dbo.Detalle_Venta AS d
    ON d.ID_Venta = v.ID_Venta
INNER JOIN dbo.Productos AS p
    ON p.ID_Producto = d.ID_Producto
INNER JOIN dbo.Categorias AS c
    ON c.ID_Categoria = p.ID_Categoria
LEFT JOIN dbo.Clientes AS cl
    ON cl.ID_Cliente = v.ID_Cliente
INNER JOIN dbo.Usuarios_Empleados AS e
    ON e.ID_Empleado = v.ID_Empleado
ORDER BY v.Fecha, v.ID_Venta, d.ID_Detalle;
"""
DAY_NAMES = ["Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"]
MONTH_NAMES = [
    "Enero", "Febrero", "Marzo", "Abril", "Mayo", "Junio",
    "Julio", "Agosto", "Septiembre", "Octubre", "Noviembre", "Diciembre"
]
def connection_string(database: str) -> str:
    return (
        f"DRIVER={{{SQL_DRIVER}}};"
        f"SERVER={SQL_SERVER};"
        f"DATABASE={database};"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )
def as_time(value: Any) -> time:
    """Convierte la hora de SQL/pandas a datetime.time, usando 00:00 como desconocida."""
    if value is None or pd.isna(value):
        return time(0, 0, 0)
    if isinstance(value, time):
        return value.replace(second=0, microsecond=0)
    if isinstance(value, datetime):
        return value.time().replace(second=0, microsecond=0)
    if isinstance(value, pd.Timestamp):
        return value.time().replace(second=0, microsecond=0)
    return datetime.strptime(str(value)[:8], "%H:%M:%S").time()
def time_text(value: time) -> str:
    return value.strftime("%H:%M:%S")
def time_band(value: time) -> str:
    if time(7, 0) <= value <= time(8, 20):
        return "Ingreso escolar"
    if time(13, 0) <= value <= time(14, 30):
        return "Salida escolar"
    return "Otro horario"
def clean_text(series: pd.Series, default: str) -> pd.Series:
    return series.fillna(default).astype(str).str.strip().replace("", default)
def load_source_data(source_conn: pyodbc.Connection) -> pd.DataFrame:
    df = pd.read_sql_query(SOURCE_QUERY, source_conn)
    if df.empty:
        raise RuntimeError("La consulta de origen no devolvió detalles de ventas.")
    required = ["ID_Venta", "Fecha", "ID_Detalle", "ID_Producto", "ID_Empleado", "Cantidad", "SubTotal"]
    if df[required].isna().any().any():
        missing = df[required].isna().sum()
        raise ValueError(f"Se encontraron valores nulos en campos obligatorios: {missing[missing > 0].to_dict()}")
    df["Fecha"] = pd.to_datetime(df["Fecha"], errors="raise").dt.date
    df["HoraAprox"] = df["HoraAprox"].apply(as_time)
    df["CanalVenta"] = clean_text(df["CanalVenta"], "No especificado")
    channel_map = {"presencial": "Presencial", "whatsapp": "WhatsApp"}
    df["CanalVenta"] = df["CanalVenta"].apply(lambda x: channel_map.get(x.casefold(), x))
    df["Codigo"] = clean_text(df["Codigo"], "Sin código")
    df["NombreProducto"] = clean_text(df["NombreProducto"], "Producto sin nombre")
    df["NombreCategoria"] = clean_text(df["NombreCategoria"], "Sin categoría")
    df["TipoCliente"] = clean_text(df["TipoCliente"], "No especificado")
    df["Distrito"] = clean_text(df["Distrito"], "No especificado")
    df["Cargo"] = clean_text(df["Cargo"], "No especificado")
    df["RolAcceso"] = clean_text(df["RolAcceso"], "No especificado")
    df["ID_ClienteDW"] = df["ID_Cliente"].apply(lambda x: -1 if pd.isna(x) else int(x))
    if (df["Cantidad"].astype(int) <= 0).any():
        raise ValueError("Se detectaron cantidades no válidas; no se cargó el Data Warehouse.")
    if (pd.to_numeric(df["SubTotal"], errors="coerce") < 0).any():
        raise ValueError("Se detectaron subtotales negativos; no se cargó el Data Warehouse.")
    return df
def executemany(cursor: pyodbc.Cursor, sql: str, rows: list[tuple]) -> None:
    if rows:
        cursor.fast_executemany = True
        cursor.executemany(sql, rows)
def run_etl() -> None:
    started = datetime.now().replace(microsecond=0)
    source_conn = None
    target_conn = None
    etl_id = None
    extracted_rows = 0
    loaded_rows = 0
    try:
        target_conn = pyodbc.connect(connection_string(TARGET_DB))
        target_cursor = target_conn.cursor()
        target_cursor.execute(
            """INSERT INTO dbo.ETL_Log
               (Proceso, FechaInicio, Estado, FilasExtraidas, FilasCargadas, Mensaje)
               OUTPUT INSERTED.ETL_ID
               VALUES (?, ?, N'EN PROCESO', 0, 0, N'Inicio de ejecución ETL')""",
            PROCESS_NAME, started
        )
        etl_id = int(target_cursor.fetchone()[0])
        target_conn.commit()
        source_conn = pyodbc.connect(connection_string(SOURCE_DB))
        df = load_source_data(source_conn)
        extracted_rows = int(len(df))
        # Crear una dimensión calendario continua entre la primera y última venta.
        min_date, max_date = min(df["Fecha"]), max(df["Fecha"])
        calendar_dates = [x.date() for x in pd.date_range(min_date, max_date, freq="D")]
        date_rows = []
        for d in calendar_dates:
            date_rows.append((
                int(d.strftime("%Y%m%d")), d, d.day,
                DAY_NAMES[d.weekday()], d.isoweekday(), d.month,
                MONTH_NAMES[d.month - 1], ((d.month - 1) // 3) + 1, d.year
            ))
        products = df[["ID_Producto", "Codigo", "NombreProducto", "NombreCategoria"]].drop_duplicates("ID_Producto")
        clients = df[df["ID_Cliente"].notna()][["ID_ClienteDW", "TipoCliente", "Distrito"]].drop_duplicates("ID_ClienteDW")
        employees = df[["ID_Empleado", "Cargo", "RolAcceso"]].drop_duplicates("ID_Empleado")
        channels = sorted(df["CanalVenta"].dropna().unique().tolist())
        hours = sorted(set(df["HoraAprox"].tolist()) | {time(0, 0, 0)})
        target_cursor = target_conn.cursor()
        target_cursor.execute("DELETE FROM dbo.FactVenta;")
        target_cursor.execute("DELETE FROM dbo.DimHora;")
        target_cursor.execute("DELETE FROM dbo.DimCanalVenta;")
        target_cursor.execute("DELETE FROM dbo.DimEmpleado;")
        target_cursor.execute("DELETE FROM dbo.DimCliente;")
        target_cursor.execute("DELETE FROM dbo.DimProducto;")
        target_cursor.execute("DELETE FROM dbo.DimFecha;")
        executemany(target_cursor,
            "INSERT INTO dbo.DimFecha (FechaKey, Fecha, Dia, NombreDia, NumeroDiaSemana, Mes, NombreMes, Trimestre, Anio) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
            date_rows)
        executemany(target_cursor,
            "INSERT INTO dbo.DimProducto (ID_Producto, Codigo, NombreProducto, NombreCategoria) VALUES (?, ?, ?, ?)",
            [(int(r.ID_Producto), r.Codigo, r.NombreProducto, r.NombreCategoria) for r in products.itertuples(index=False)])
        # Registro especial para ventas sin cliente identificado.
        executemany(target_cursor,
            "INSERT INTO dbo.DimCliente (ID_Cliente, TipoCliente, Distrito) VALUES (?, ?, ?)",
            [(-1, "No identificado", "No especificado")] +
            [(int(r.ID_ClienteDW), r.TipoCliente, r.Distrito) for r in clients.itertuples(index=False)])
        executemany(target_cursor,
            "INSERT INTO dbo.DimCanalVenta (CanalVenta) VALUES (?)",
            [(c,) for c in channels])
        executemany(target_cursor,
            "INSERT INTO dbo.DimEmpleado (ID_Empleado, Cargo, RolAcceso) VALUES (?, ?, ?)",
            [(int(r.ID_Empleado), r.Cargo, r.RolAcceso) for r in employees.itertuples(index=False)])
        executemany(target_cursor,
            "INSERT INTO dbo.DimHora (HoraAprox, HoraEntera, FranjaHoraria) VALUES (?, ?, ?)",
            [(h, h.hour, time_band(h)) for h in hours])
        # Mapear claves sustitutas de las dimensiones.
        product_map = {int(r[0]): int(r[1]) for r in target_cursor.execute("SELECT ID_Producto, ProductoKey FROM dbo.DimProducto").fetchall()}
        client_map = {int(r[0]): int(r[1]) for r in target_cursor.execute("SELECT ID_Cliente, ClienteKey FROM dbo.DimCliente").fetchall()}
        channel_map_dw = {str(r[0]): int(r[1]) for r in target_cursor.execute("SELECT CanalVenta, CanalKey FROM dbo.DimCanalVenta").fetchall()}
        employee_map = {int(r[0]): int(r[1]) for r in target_cursor.execute("SELECT ID_Empleado, EmpleadoKey FROM dbo.DimEmpleado").fetchall()}
        hour_map = {str(r[0]): int(r[1]) for r in target_cursor.execute("SELECT CONVERT(VARCHAR(8), HoraAprox, 108), HoraKey FROM dbo.DimHora").fetchall()}
        fact_rows = []
        for r in df.itertuples(index=False):
            fact_rows.append((
                int(r.ID_Venta), int(r.ID_Detalle), int(r.Fecha.strftime("%Y%m%d")),
                product_map[int(r.ID_Producto)], client_map[int(r.ID_ClienteDW)],
                channel_map_dw[str(r.CanalVenta)], employee_map[int(r.ID_Empleado)],
                hour_map[time_text(r.HoraAprox)], int(r.Cantidad),
                r.PrecioUnitario, r.Descuento, r.SubTotal
            ))
        executemany(target_cursor,
            """INSERT INTO dbo.FactVenta
               (ID_Venta, ID_Detalle, FechaKey, ProductoKey, ClienteKey, CanalKey,
                EmpleadoKey, HoraKey, Cantidad, PrecioUnitario, Descuento, SubTotal)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
            fact_rows)
        loaded_rows = len(fact_rows)
        if loaded_rows != extracted_rows:
            raise RuntimeError(f"Diferencia de filas: extraídas={extracted_rows}, cargadas={loaded_rows}.")
        finished = datetime.now().replace(microsecond=0)
        target_cursor.execute(
            """UPDATE dbo.ETL_Log
               SET FechaFin = ?, Estado = N'COMPLETADO',
                   FilasExtraidas = ?, FilasCargadas = ?,
                   Mensaje = N'Carga completa. Hecho a nivel de detalle de venta.'
               WHERE ETL_ID = ?""",
            finished, extracted_rows, loaded_rows, etl_id
        )
        target_conn.commit()
        print("ETL finalizado correctamente.")
        print(f"Filas extraídas: {extracted_rows}")
        print(f"Filas cargadas en FactVenta: {loaded_rows}")
        print(f"Identificador de ejecución: {etl_id}")
    except Exception as exc:
        if target_conn is not None:
            target_conn.rollback()
            if etl_id is not None:
                try:
                    target_cursor = target_conn.cursor()
                    target_cursor.execute(
                        """UPDATE dbo.ETL_Log
                           SET FechaFin = ?, Estado = N'ERROR',
                               FilasExtraidas = ?, FilasCargadas = ?, Mensaje = ?
                           WHERE ETL_ID = ?""",
                        datetime.now().replace(microsecond=0), extracted_rows,
                        loaded_rows, str(exc)[:1900], etl_id
                    )
                    target_conn.commit()
                except Exception:
                    target_conn.rollback()
        print(f"ERROR ETL: {exc}", file=sys.stderr)
        raise
    finally:
        if source_conn is not None:
            source_conn.close()
        if target_conn is not None:
            target_conn.close()
if __name__ == "__main__":
    run_etl()
