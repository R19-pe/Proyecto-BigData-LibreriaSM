# PASO 7 | Procesamiento con PySpark DataFrame API y Spark SQL.
# El script exporta CSV de resultados y tiempos a salida_paso7.

"""PASO 7 - Analisis Big Data con Apache Spark para Libreria S&M.
Compara una agregacion de ventas por categoria ejecutada en SQL Server,
PySpark DataFrame y Spark SQL. Los datos se leen desde DW_LibreriaSM.
Requisitos recomendados:
  - Python 3.11 o superior
  - Java 17 o superior
  - SQL Server ODBC Driver 18
  - pip install pyspark==4.3.0 pyodbc
Ejecutar en el mismo equipo donde esta disponible SQL Server:
  py Paso7_BigData_LibreriaSM.py
Se mide la mediana de cinco ejecuciones despues de una ejecucion de
calentamiento. El tiempo de extraccion y carga de Spark se informa por
separado para no ocultar el costo de preparar los datos.
"""
from __future__ import annotations
import csv
import os
import statistics
import sys
import time
from decimal import Decimal, ROUND_HALF_UP
from pathlib import Path
from typing import Iterable, Sequence
if sys.version_info < (3, 11):
    raise SystemExit("Se requiere Python 3.11 o superior para PySpark 4.3.0.")
try:
    import pyodbc
    from pyspark.sql import SparkSession, Row
    from pyspark.sql import functions as F
    from pyspark.sql.types import (
        StructType, StructField, StringType, LongType, IntegerType, DecimalType
    )
except ImportError as exc:
    raise SystemExit(
        "Falta una dependencia. Ejecute: py -m pip install pyspark==4.3.0 pyodbc\n"
        f"Detalle: {exc}"
    ) from exc
# Ajustar estas variables si la instancia local tiene otro nombre.
SQL_SERVER = os.getenv("SQL_SERVER", r"DESKTOP-SFKU4AE\SQLEXPRESS")
SQL_DRIVER = os.getenv("SQL_DRIVER", "ODBC Driver 18 for SQL Server")
DW_DATABASE = "DW_LibreriaSM"
ITERACIONES = 5
OUTPUT_DIR = Path("salida_paso7")
CONNECTION_STRING = (
    f"DRIVER={{{SQL_DRIVER}}};"
    f"SERVER={SQL_SERVER};"
    f"DATABASE={DW_DATABASE};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)
# Consulta SQL Server que servira como referencia de resultados y tiempo.
SQL_AGG_QUERY = r"""
SET NOCOUNT ON;
SELECT
    COALESCE(P.NombreCategoria, N'Sin categoria') AS NombreCategoria,
    SUM(F.Cantidad) AS UnidadesVendidas,
    CAST(SUM(F.SubTotal) AS DECIMAL(18,2)) AS Ingresos,
    COUNT(DISTINCT F.ID_Venta) AS CantidadVentas
FROM dbo.FactVenta AS F
INNER JOIN dbo.DimProducto AS P
    ON P.ProductoKey = F.ProductoKey
GROUP BY COALESCE(P.NombreCategoria, N'Sin categoria')
ORDER BY NombreCategoria;
"""
# Mismas columnas de entrada para las operaciones DataFrame y Spark SQL.
RAW_QUERY = r"""
SELECT
    COALESCE(P.NombreCategoria, N'Sin categoria') AS NombreCategoria,
    CAST(F.ID_Venta AS BIGINT) AS ID_Venta,
    CAST(F.Cantidad AS INT) AS Cantidad,
    CAST(F.SubTotal AS DECIMAL(18,2)) AS SubTotal
FROM dbo.FactVenta AS F
INNER JOIN dbo.DimProducto AS P
    ON P.ProductoKey = F.ProductoKey;
"""
SCHEMA = StructType([
    StructField("NombreCategoria", StringType(), nullable=False),
    StructField("ID_Venta", LongType(), nullable=False),
    StructField("Cantidad", IntegerType(), nullable=False),
    StructField("SubTotal", DecimalType(18, 2), nullable=False),
])
def decimal_2(value: object) -> Decimal:
    return Decimal(str(value)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
def normalize(rows: Iterable[object]) -> list[tuple[str, int, Decimal, int]]:
    """Normaliza filas de pyodbc (posicionales) y pyspark.sql.Row (por nombre)."""
    normalized = []
    for row in rows:
        try:
            category = row["NombreCategoria"]
            units = row["UnidadesVendidas"]
            revenue = row["Ingresos"]
            sales = row["CantidadVentas"]
        except (TypeError, KeyError, IndexError):
            category, units, revenue, sales = row[0], row[1], row[2], row[3]
        normalized.append((
            str(category), int(units), decimal_2(revenue), int(sales)
        ))
    return sorted(normalized, key=lambda x: x[0])
def median_execution_ms(operation, repetitions: int = ITERACIONES):
    """Ejecuta una vez como calentamiento y devuelve mediana y ultimo resultado."""
    operation()  # calentamiento; no se incluye en los tiempos reportados
    times = []
    last_result = None
    for _ in range(repetitions):
        start = time.perf_counter()
        last_result = operation()
        times.append((time.perf_counter() - start) * 1000.0)
    return statistics.median(times), times, last_result
def main() -> int:
    print("=" * 68)
    print("PASO 7 - BIG DATA CON APACHE SPARK | LIBRERIA S&M")
    print(f"Python: {sys.version.split()[0]}")
    print(f"Instancia SQL Server: {SQL_SERVER}")
    print(f"Data Warehouse: {DW_DATABASE}")
    print("=" * 68)
    connection = None
    spark = None
    try:
        connection = pyodbc.connect(CONNECTION_STRING, timeout=15)
        cursor = connection.cursor()
        # 1. Medicion del mismo resumen directamente en SQL Server.
        sql_median_ms, sql_times, sql_rows = median_execution_ms(
            lambda: cursor.execute(SQL_AGG_QUERY).fetchall()
        )
        sql_result = normalize(sql_rows)
        # 2. Extraccion de los mismos registros que procesara Spark.
        start_load = time.perf_counter()
        raw_rows = cursor.execute(RAW_QUERY).fetchall()
        extraction_ms = (time.perf_counter() - start_load) * 1000.0
        if not raw_rows:
            raise RuntimeError(
                "FactVenta no contiene registros. Ejecute primero el ETL del Paso 5."
            )
        spark = (
            SparkSession.builder
            .appName("Paso7_BigData_LibreriaSM")
            .master("local[*]")
            .config("spark.sql.shuffle.partitions", "4")
            .config("spark.ui.enabled", "false")
            .getOrCreate()
        )
        spark.sparkContext.setLogLevel("ERROR")
        # pyodbc entrega Decimal; se conserva la precision monetaria al crear el DF.
        spark_rows = [
            (str(r[0]), int(r[1]), int(r[2]), decimal_2(r[3]))
            for r in raw_rows
        ]
        start_dataframe = time.perf_counter()
        sales_df = spark.createDataFrame(spark_rows, schema=SCHEMA)
        sales_df.cache()
        loaded_rows = sales_df.count()  # materializa el cache antes del benchmark
        dataframe_cache_ms = (time.perf_counter() - start_dataframe) * 1000.0
        spark_load_total_ms = extraction_ms + dataframe_cache_ms
        if loaded_rows != len(raw_rows):
            raise RuntimeError(
                f"Filas extraidas ({len(raw_rows)}) y materializadas ({loaded_rows}) no coinciden."
            )
        # 3. Estadistica descriptiva con DataFrame API.
        descriptive = sales_df.agg(
            F.count("*").alias("RegistrosDetalle"),
            F.sum("Cantidad").alias("UnidadesTotales"),
            F.sum("SubTotal").alias("IngresosTotales"),
            F.avg("SubTotal").alias("SubTotalPromedio"),
            F.min("SubTotal").alias("SubTotalMinimo"),
            F.max("SubTotal").alias("SubTotalMaximo"),
        ).first()
        # 4. Primera API: agregacion usando PySpark DataFrame.
        dataframe_aggregation = (
            sales_df.groupBy("NombreCategoria")
            .agg(
                F.sum("Cantidad").alias("UnidadesVendidas"),
                F.sum("SubTotal").cast(DecimalType(18, 2)).alias("Ingresos"),
                F.countDistinct("ID_Venta").alias("CantidadVentas"),
            )
            .orderBy("NombreCategoria")
        )
        df_median_ms, df_times, df_rows = median_execution_ms(
            lambda: dataframe_aggregation.collect()
        )
        df_result = normalize(df_rows)
        # 5. Segunda API: Spark SQL sobre la misma vista temporal.
        sales_df.createOrReplaceTempView("ventas_libreria")
        SPARK_SQL_QUERY = """
        SELECT
            NombreCategoria,
            SUM(Cantidad) AS UnidadesVendidas,
            CAST(SUM(SubTotal) AS DECIMAL(18,2)) AS Ingresos,
            COUNT(DISTINCT ID_Venta) AS CantidadVentas
        FROM ventas_libreria
        GROUP BY NombreCategoria
        ORDER BY NombreCategoria
        """
        spark_sql_median_ms, spark_sql_times, spark_sql_rows = median_execution_ms(
            lambda: spark.sql(SPARK_SQL_QUERY).collect()
        )
        spark_sql_result = normalize(spark_sql_rows)
        # 6. Comparacion de resultados: evita presentar tiempos si los totales difieren.
        if not (sql_result == df_result == spark_sql_result):
            raise AssertionError(
                "Los resultados de SQL Server, DataFrame y Spark SQL no coinciden. "
                "Revise los datos y las transformaciones antes de interpretar el rendimiento."
            )
        spark_sql_end_to_end_ms = spark_load_total_ms + spark_sql_median_ms
        sql_vs_spark_end_to_end = (
            sql_median_ms / spark_sql_end_to_end_ms
            if spark_sql_end_to_end_ms > 0 else None
        )
        print("\nESTADISTICA DESCRIPTIVA")
        print(f"Filas de detalle: {descriptive['RegistrosDetalle']}")
        print(f"Unidades vendidas: {descriptive['UnidadesTotales']}")
        print(f"Ingresos (S/): {decimal_2(descriptive['IngresosTotales'])}")
        print(f"Subtotal promedio (S/): {decimal_2(descriptive['SubTotalPromedio'])}")
        print(f"Subtotal minimo (S/): {decimal_2(descriptive['SubTotalMinimo'])}")
        print(f"Subtotal maximo (S/): {decimal_2(descriptive['SubTotalMaximo'])}")
        print("\nRESULTADO DE LA AGREGACION POR CATEGORIA")
        print("Categoria | Unidades | Ingresos (S/) | Ventas")
        for category, units, revenue, sales in sql_result:
            print(f"{category} | {units} | {revenue:.2f} | {sales}")
        print("\nCOMPARACION DE TIEMPOS (mediana en ms)")
        print(f"SQL Server (consulta agregada): {sql_median_ms:.3f}")
        print(f"PySpark DataFrame (datos en cache): {df_median_ms:.3f}")
        print(f"Spark SQL (datos en cache): {spark_sql_median_ms:.3f}")
        print(f"Extraccion SQL -> Python: {extraction_ms:.3f}")
        print(f"Creacion y cache DataFrame: {dataframe_cache_ms:.3f}")
        print(f"Carga Spark total: {spark_load_total_ms:.3f}")
        print(f"Spark SQL extremo a extremo (carga + consulta): {spark_sql_end_to_end_ms:.3f}")
        if sql_vs_spark_end_to_end is not None:
            print(f"Relacion SQL / Spark extremo a extremo: {sql_vs_spark_end_to_end:.3f}x")
        OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
        with (OUTPUT_DIR / "agregacion_por_categoria.csv").open(
            "w", newline="", encoding="utf-8-sig"
        ) as file:
            writer = csv.writer(file)
            writer.writerow(["NombreCategoria", "UnidadesVendidas", "Ingresos", "CantidadVentas"])
            writer.writerows(sql_result)
        with (OUTPUT_DIR / "tiempos_comparacion.csv").open(
            "w", newline="", encoding="utf-8-sig"
        ) as file:
            writer = csv.writer(file)
            writer.writerow(["Motor", "TiempoMediano_ms", "Iteraciones", "Observacion"])
            writer.writerow(["SQL Server", f"{sql_median_ms:.3f}", ITERACIONES, "Consulta agregada ejecutada en el DW"])
            writer.writerow(["PySpark DataFrame", f"{df_median_ms:.3f}", ITERACIONES, "Datos cargados y cacheados previamente"])
            writer.writerow(["Spark SQL", f"{spark_sql_median_ms:.3f}", ITERACIONES, "Datos cargados y cacheados previamente"])
            writer.writerow(["Spark carga", f"{spark_load_total_ms:.3f}", 1, "Extraccion mas creacion y cache del DataFrame"])
            writer.writerow(["Spark SQL extremo a extremo", f"{spark_sql_end_to_end_ms:.3f}", ITERACIONES, "Carga Spark mas mediana de consulta Spark SQL"])
        print("\nVALIDACION: COINCIDENCIA EXACTA ENTRE LOS TRES RESULTADOS.")
        print(f"Archivos generados en: {OUTPUT_DIR.resolve()}")
        print("La ejecucion finalizo correctamente.")
        return 0
    except pyodbc.Error as exc:
        print("ERROR DE CONEXION/CONSULTA SQL SERVER:", exc)
        print("Verifique instancia, ODBC Driver 18, permisos y existencia de DW_LibreriaSM.")
        return 2
    except Exception as exc:
        print("ERROR EN EL PROCESO BIG DATA:", exc)
        return 1
    finally:
        if spark is not None:
            try:
                spark.stop()
            except Exception:
                pass
        if connection is not None:
            connection.close()
if __name__ == "__main__":
    raise SystemExit(main())
