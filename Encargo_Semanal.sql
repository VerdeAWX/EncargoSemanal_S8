-- =============================================================================
-- ACTIVIDAD SUMATIVA SEMANA 8: APLICANDO CONTROL DE ACCESO A BASES DE DATOS
-- ASIGNATURA: Consulta de Bases de Datos (PRY2205)
-- CONTEXTO: DBMS COLLEGE - Gestión de Biblioteca
-- =============================================================================

-- =============================================================================
-- 1. USUARIO ADMIN (Oracle Cloud) / SYS o SYSTEM (Oracle XE)
-- =============================================================================
-- CASO 1: ESTRATEGIA DE SEGURIDAD (Creación de Usuarios, Roles y Privilegios)

-- Creación de usuarios
-- Nota: Ajustar DEFAULT TABLESPACE (DATA en Oracle Cloud / USERS en Oracle XE) según corresponda.
CREATE USER PRY2205_USER1 IDENTIFIED BY "Pry2205_User1_2026"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

CREATE USER PRY2205_USER2 IDENTIFIED BY "Pry2205_User2_2026"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA 100M ON DATA;

-- Privilegios básicos de conexión
GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;

-- Creación de roles
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

-- Asignación de privilegios de sistema al rol PRY2205_ROL_D (Dueño del esquema)
GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE INDEX TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

-- Asignación de privilegios de sistema al rol PRY2205_ROL_P (Desarrollador Caso 2)
GRANT CREATE SEQUENCE TO PRY2205_ROL_P;
GRANT CREATE PROCEDURE TO PRY2205_ROL_P;

-- Asignación de roles a los usuarios
GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;


-- =============================================================================
-- 2. USUARIO PRY2205_USER1 (Dueño / Owner del Esquema)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- EJECUCIÓN DE SCRIPT ANEXO
-- Aquí debe ejecutarse el script proporcionado en el anexo de la asignatura
-- para la creación y poblamiento de las tablas del modelo relacional.
-- -----------------------------------------------------------------------------

-- -----------------------------------------------------------------------------
-- CASO 1: ESTRATEGIA DE SINÓNIMOS Y PRIVILEGIOS DE OBJETO
-- -----------------------------------------------------------------------------

-- Creación de Sinónimos Públicos (para uso de PRY2205_USER2 en el Caso 2)
CREATE OR REPLACE PUBLIC SYNONYM SYN_PRESTAMO FOR PRY2205_USER1.PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_CARRERA FOR PRY2205_USER1.CARRERA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_LIBRO FOR PRY2205_USER1.LIBRO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_EJEMPLAR FOR PRY2205_USER1.EJEMPLAR;
CREATE OR REPLACE PUBLIC SYNONYM SYN_VALOR_MULTA_PRESTAMO FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_REBAJA_MULTA FOR PRY2205_USER1.REBAJA_MULTA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_DETALLE_PRESTAMO_MENSUAL FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

-- Creación de Sinónimos Privados (para uso interno de PRY2205_USER1 en el Caso 3)
CREATE OR REPLACE SYNONYM PRIV_DETALLE_PRESTAMO FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;
CREATE OR REPLACE SYNONYM PRIV_ALUMNO FOR PRY2205_USER1.ALUMNO;
CREATE OR REPLACE SYNONYM PRIV_CARRERA FOR PRY2205_USER1.CARRERA;
CREATE OR REPLACE SYNONYM PRIV_PRESTAMO FOR PRY2205_USER1.PRESTAMO;

-- Otorgamiento de privilegios de objeto al rol PRY2205_ROL_P (Principio de menor privilegio)
-- Solo se otorgan permisos sobre las tablas estrictamente necesarias para el Caso 2
GRANT SELECT ON PRY2205_USER1.PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.VALOR_MULTA_PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.REBAJA_MULTA TO PRY2205_ROL_P;
GRANT SELECT, INSERT ON PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL TO PRY2205_ROL_P;


-- =============================================================================
-- 3. USUARIO PRY2205_USER2 (Desarrollador Caso 2)
-- =============================================================================
-- CASO 2: CREACIÓN DE INFORME (DETALLE_PRESTAMO_MENSUAL)

-- Creación de secuencia para el número correlativo del informe
CREATE SEQUENCE SEQ_DET_PRESTAMO_MENSUAL
START WITH 1
INCREMENT BY 1
NOCACHE
NOCYCLE;

-- Inserción paramétrica en DETALLE_PRESTAMO_MENSUAL usando sinónimos públicos
INSERT INTO SYN_DETALLE_PRESTAMO_MENSUAL (
    CORRELATIVO,
    FECHA_PROCESO,
    PRESTAMOID,
    LIBRO,
    EJEMPLARID,
    ALUMNO,
    CARRERA,
    DIAS_ATRASO_DEVOLUCION,
    VALOR_MULTA
)
SELECT 
    SEQ_DET_PRESTAMO_MENSUAL.NEXTVAL AS CORRELATIVO,
    q.FECHA_PROCESO,
    q.PRESTAMOID,
    q.LIBRO,
    q.EJEMPLARID,
    q.ALUMNO,
    q.CARRERA,
    q.DIAS_ATRASO_DEVOLUCION,
    q.VALOR_MULTA
FROM (
    SELECT 
        TO_CHAR(SYSDATE, 'MM/YYYY') AS FECHA_PROCESO,
        p.PRESTAMOID AS PRESTAMOID,
        l.NOMBRE_LIBRO AS LIBRO,
        p.EJEMPLAR_EJEMPLARID AS EJEMPLARID,
        INITCAP(a.NOMBRE || ' ' || a.APATERNO || ' ' || a.AMATERNO) AS ALUMNO,
        c.DESCRIPCION AS CARRERA,
        CASE 
            WHEN p.FECHA_ENTREGA IS NOT NULL AND p.FECHA_ENTREGA > p.FECHA_TERMINO 
                THEN ROUND(p.FECHA_ENTREGA - p.FECHA_TERMINO, 0)
            ELSE 0
        END AS DIAS_ATRASO_DEVOLUCION,
        ROUND(
            NVL(vmp.VALOR_MULTA, 0) * (1 - NVL(rm.PORC_REBAJA_MULTA, 0) / 100),
            0
        ) AS VALOR_MULTA
    FROM SYN_PRESTAMO p
    INNER JOIN SYN_LIBRO l 
        ON p.EJEMPLAR_LIBROID = l.LIBROID
    INNER JOIN SYN_EJEMPLAR e 
        ON p.EJEMPLAR_LIBROID = e.LIBRO_LIBROID 
       AND p.EJEMPLAR_EJEMPLARID = e.EJEMPLARID
    INNER JOIN SYN_ALUMNO a 
        ON p.ALUMNO_ALUMNOID = a.ALUMNOID
    INNER JOIN SYN_CARRERA c 
        ON a.CARRERA_CARRERAID = c.CARRERAID
    LEFT JOIN SYN_VALOR_MULTA_PRESTAMO vmp 
        ON (CASE 
                WHEN p.FECHA_ENTREGA IS NOT NULL AND p.FECHA_ENTREGA > p.FECHA_TERMINO 
                    THEN ROUND(p.FECHA_ENTREGA - p.FECHA_TERMINO, 0)
                ELSE 0
            END) BETWEEN vmp.CANT_DIAS_INI AND vmp.CANT_DIAS_TER
    LEFT JOIN SYN_REBAJA_MULTA rm 
        ON c.CARRERAID = rm.CARRERA_CARRERAID
    WHERE TO_CHAR(p.FECHA_INICIO, 'MM/YYYY') = TO_CHAR(ADD_MONTHS(SYSDATE, -12), 'MM/YYYY')
    ORDER BY p.PRESTAMOID ASC
) q;

COMMIT;

-- Verificación de los datos insertados ordenados por correlativo
SELECT 
    CORRELATIVO,
    FECHA_PROCESO,
    PRESTAMOID,
    LIBRO,
    EJEMPLARID,
    ALUMNO,
    CARRERA,
    DIAS_ATRASO_DEVOLUCION,
    VALOR_MULTA
FROM SYN_DETALLE_PRESTAMO_MENSUAL
ORDER BY CORRELATIVO ASC;


-- =============================================================================
-- 4. USUARIO PRY2205_USER1 (Optimización y Vista)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- CASO 3.1: CREACIÓN DE VISTA VW_RESUMEN_PRESTAMO_MENSUAL
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW VW_RESUMEN_PRESTAMO_MENSUAL AS
SELECT 
    ROW_NUMBER() OVER (ORDER BY d.CARRERA ASC) AS CORRELATIVO,
    d.FECHA_PROCESO AS FECHA_PROCESO,
    d.CARRERA AS CARRERA,
    (
        SELECT COUNT(a.ALUMNOID)
        FROM PRIV_ALUMNO a
        INNER JOIN PRIV_CARRERA c2 ON a.CARRERA_CARRERAID = c2.CARRERAID
        WHERE UPPER(c2.DESCRIPCION) = UPPER(d.CARRERA)
    ) AS TOTAL_ALUMNOS_CARRERA,
    COUNT(DISTINCT d.ALUMNO) AS TOTAL_ALUMNOS_SOLICITA_LIBRO,
    SUM(CASE WHEN d.DIAS_ATRASO_DEVOLUCION = 0 THEN 1 ELSE 0 END) AS TOTAL_DEVOL_EN_PLAZO,
    SUM(CASE WHEN d.DIAS_ATRASO_DEVOLUCION > 0 THEN 1 ELSE 0 END) AS TOTAL_DEVOL_FUERA_PLAZO,
    ROUND(SUM(NVL(d.VALOR_MULTA, 0)), 0) AS VALOR_TOTAL_MULTA
FROM PRIV_DETALLE_PRESTAMO d
WHERE d.FECHA_PROCESO = TO_CHAR(SYSDATE, 'MM/YYYY')
GROUP BY d.FECHA_PROCESO, d.CARRERA
ORDER BY d.CARRERA ASC;

-- Consulta de verificación de la vista
SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;


-- -----------------------------------------------------------------------------
-- CASO 3.2: CREACIÓN DE ÍNDICES PARA OPTIMIZAR PLAN DE EJECUCIÓN
-- -----------------------------------------------------------------------------
-- Índices creados tras analizar el Plan de Ejecución (F10) para evitar TABLE ACCESS FULL
-- en las columnas utilizadas en filtros WHERE, agrupaciones GROUP BY y cruces JOIN.

CREATE INDEX IDX_DET_PRESTAMO_FEC_CARR 
ON DETALLE_PRESTAMO_MENSUAL (FECHA_PROCESO, CARRERA);

CREATE INDEX IDX_ALUMNO_CARRERA 
ON ALUMNO (CARRERA_CARRERAID);

CREATE INDEX IDX_CARRERA_DESCRIPCION 
ON CARRERA (UPPER(DESCRIPCION));
