-- PASO 2 | Paso2_03_Verificar_Trigger_Auditoria.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

SELECT
    name,
    is_disabled
FROM sys.triggers
WHERE name = 'TR_Auditoria_Productos';
