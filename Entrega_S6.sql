/* ============================================================
   CASO 1: REPORTERÍA DE ASESORÍAS
   ============================================================ */

SELECT
    x.id_profesional                                AS ID_PROFESIONAL,
    x.nombre_completo                               AS NOMBRE_COMPLETO,
    SUM(CASE WHEN x.id_sector = 3 THEN x.cant END)  AS NRO_BANCA,
    SUM(CASE WHEN x.id_sector = 3 THEN x.total END) AS MONTO_BANCA,
    SUM(CASE WHEN x.id_sector = 4 THEN x.cant END)  AS NRO_RETAIL,
    SUM(CASE WHEN x.id_sector = 4 THEN x.total END) AS MONTO_RETAIL,
    SUM(x.cant)                                     AS TOTAL_ASESORIAS,
    SUM(x.total)                                    AS TOTAL_HONORARIOS
FROM (
    
        SELECT
            p.id_profesional,
            (p.paterno || ' ' || p.materno || ' ' || p.nombre) AS nombre_completo,
            c.id_sector,
            COUNT(cons.id_consultoria) AS cant,
            SUM(cons.honorario)        AS total
        FROM profesional p
        JOIN consultoria cons ON cons.id_profesional = p.id_profesional
        JOIN cliente c        ON c.id_cliente        = cons.id_cliente
        WHERE c.id_sector = 3
          AND cons.fecha_fin IS NOT NULL
        GROUP BY p.id_profesional, p.paterno, p.materno, p.nombre, c.id_sector

        UNION ALL

        SELECT
            p.id_profesional,
            (p.paterno || ' ' || p.materno || ' ' || p.nombre),
            c.id_sector,
            COUNT(cons.id_consultoria),
            SUM(cons.honorario)
        FROM profesional p
        JOIN consultoria cons ON cons.id_profesional = p.id_profesional
        JOIN cliente c        ON c.id_cliente        = cons.id_cliente
        WHERE c.id_sector = 4
          AND cons.fecha_fin IS NOT NULL
        GROUP BY p.id_profesional, p.paterno, p.materno, p.nombre, c.id_sector
) x
GROUP BY x.id_profesional, x.nombre_completo
HAVING
    SUM(CASE WHEN x.id_sector = 3 THEN 1 ELSE 0 END) > 0
AND SUM(CASE WHEN x.id_sector = 4 THEN 1 ELSE 0 END) > 0
ORDER BY x.id_profesional ASC;



/* ============================================================
   CASO 2: REPORTE MENSUAL DE HONORARIOS
   ============================================================ */

BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE REPORTE_MES';
EXCEPTION
    WHEN OTHERS THEN NULL;
END;
/

CREATE TABLE REPORTE_MES (
    ID_PROFESIONAL        NUMBER,
    NOMBRE_COMPLETO       VARCHAR2(200),
    PROFESION             VARCHAR2(200),
    COMUNA                VARCHAR2(200),
    NRO_ASESORIAS         NUMBER,
    TOTAL_HONORARIOS      NUMBER,
    PROMEDIO_HONORARIOS   NUMBER,
    HONORARIO_MIN         NUMBER,
    HONORARIO_MAX         NUMBER,
    MES_PROCESO           NUMBER,
    ANIO_PROCESO          NUMBER
);

INSERT INTO REPORTE_MES
SELECT
    p.id_profesional,
    (p.paterno || ' ' || p.materno || ' ' || p.nombre) AS nombre_completo,
    pr.nombre_profesion,
    co.nombre_comuna,
    COUNT(cons.id_consultoria)                        AS nro_asesorias,
    ROUND(SUM(cons.honorario))                        AS total_honorarios,
    ROUND(AVG(cons.honorario))                        AS promedio_honorarios,
    ROUND(MIN(cons.honorario))                        AS honorario_min,
    ROUND(MAX(cons.honorario))                        AS honorario_max,
    4                                                 AS mes_proceso,
    EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))       AS anio_proceso
FROM profesional p
JOIN consultoria cons ON cons.id_profesional = p.id_profesional
JOIN profesion   pr   ON pr.id_profesion     = p.id_profesion
JOIN comuna      co   ON co.id_comuna        = p.id_comuna
WHERE
    cons.fecha_fin IS NOT NULL
    AND EXTRACT(MONTH FROM cons.fecha_fin) = 4
    AND EXTRACT(YEAR  FROM cons.fecha_fin) = EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE, -12))
GROUP BY
    p.id_profesional, p.paterno, p.materno, p.nombre,
    pr.nombre_profesion, co.nombre_comuna;

COMMIT;

SELECT * FROM REPORTE_MES ORDER BY ID_PROFESIONAL;



/* ============================================================
   CASO 3: MODIFICACIÓN DE SUELDOS SEGÚN HONORARIOS
   ============================================================ */

SELECT
    p.id_profesional,
    (p.paterno || ' ' || p.materno || ' ' || p.nombre) AS nombre_completo,
    NVL((
        SELECT SUM(cons.honorario)
        FROM consultoria cons
        WHERE cons.id_profesional = p.id_profesional
          AND cons.fecha_fin IS NOT NULL
          AND EXTRACT(MONTH FROM cons.fecha_fin) = 3
          AND EXTRACT(YEAR  FROM cons.fecha_fin) = EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
    ),0) AS total_marzo,
    p.sueldo AS sueldo_actual
FROM profesional p
ORDER BY p.id_profesional;


UPDATE profesional p
SET sueldo =
    sueldo *
    CASE
        WHEN (
                SELECT NVL(SUM(cons.honorario),0)
                FROM consultoria cons
                WHERE cons.id_profesional = p.id_profesional
                  AND cons.fecha_fin IS NOT NULL
                  AND EXTRACT(MONTH FROM cons.fecha_fin) = 3
                  AND EXTRACT(YEAR  FROM cons.fecha_fin) = EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
             ) < 1000000
        THEN 1.10
        ELSE 1.15
    END
WHERE EXISTS (
        SELECT 1
        FROM consultoria cons
        WHERE cons.id_profesional = p.id_profesional
          AND cons.fecha_fin IS NOT NULL
          AND EXTRACT(MONTH FROM cons.fecha_fin) = 3
          AND EXTRACT(YEAR  FROM cons.fecha_fin) = EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
);

COMMIT;

SELECT
    p.id_profesional,
    (p.paterno || ' ' || p.materno || ' ' || p.nombre) AS nombre_completo,
    NVL((
        SELECT SUM(cons.honorario)
        FROM consultoria cons
        WHERE cons.id_profesional = p.id_profesional
          AND cons.fecha_fin IS NOT NULL
          AND EXTRACT(MONTH FROM cons.fecha_fin) = 3
          AND EXTRACT(YEAR  FROM cons.fecha_fin) = EXTRACT(YEAR FROM ADD_MONTHS(SYSDATE,-12))
    ),0) AS total_marzo,
    p.sueldo AS sueldo_actualizado
FROM profesional p
ORDER BY p.id_profesional;

