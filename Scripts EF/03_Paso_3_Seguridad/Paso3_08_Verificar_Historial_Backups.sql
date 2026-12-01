-- PASO 3 | Paso3_08_Verificar_Historial_Backups.sql
-- Código extraído del informe original. Revisar rutas de respaldo y permisos del entorno antes de ejecutar.

USE msdb;
GO
SELECT TOP (10)
    BS.database_name AS BaseDatos,
    CASE BS.type
        WHEN 'D' THEN 'FULL'
        WHEN 'I' THEN 'DIFFERENTIAL'
        WHEN 'L' THEN 'LOG'
        ELSE BS.type
    END AS TipoRespaldo,
    BS.backup_start_date AS Inicio,
    BS.backup_finish_date AS Finalizacion,
    CAST(BS.backup_size / 1048576.0 AS DECIMAL(10,2)) AS TamanoMB,
    BMF.physical_device_name AS Archivo
FROM dbo.backupset BS
INNER JOIN dbo.backupmediafamily BMF
    ON BS.media_set_id = BMF.media_set_id
WHERE BS.database_name = 'LibreriaEstand01'
ORDER BY BS.backup_finish_date DESC;
GO
/* Verificar que el diferencial tenga un FULL compatible */
;WITH UltimoDiferencial AS
(
    SELECT TOP (1) *
    FROM dbo.backupset
    WHERE database_name = 'LibreriaEstand01'
      AND type = 'I'
    ORDER BY backup_finish_date DESC
)
SELECT
    D.backup_start_date AS FechaDiferencial,
    D.differential_base_lsn AS LSN_Base_Diferencial,
    D.differential_base_guid AS GUID_Base_Diferencial,
    F.backup_start_date AS FechaFULLCompatible,
    F.checkpoint_lsn AS LSN_Checkpoint_FULL,
    F.backup_set_uuid AS GUID_FULL,
    CASE WHEN F.backup_set_id IS NOT NULL
         THEN 'BASE CONFIRMADA'
         ELSE 'NO SE ENCONTRO FULL COMPATIBLE'
    END AS Resultado
FROM UltimoDiferencial D
OUTER APPLY
(
    SELECT TOP (1) *
    FROM dbo.backupset F
    WHERE F.database_name = D.database_name
      AND F.type = 'D'
      AND F.is_copy_only = 0
      AND F.backup_finish_date < D.backup_start_date
      AND F.checkpoint_lsn = D.differential_base_lsn
      AND F.backup_set_uuid = D.differential_base_guid
    ORDER BY F.backup_finish_date DESC
) F;
GO
