-- PASO 2 | Paso2_06_Verificar_Trigger_Inventario.sql
-- Código extraído del informe original. Ejecutar sobre LibreriaEstand01.

SELECT
    name AS NombreTrigger,
    is_disabled AS Deshabilitado
FROM sys.triggers
WHERE name = 'TR_Actualizar_Inventario_Movimientos';
