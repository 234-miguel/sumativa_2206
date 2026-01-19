SET SERVEROUTPUT ON

TRUNCATE TABLE USUARIO_CLAVE;

DECLARE
    -- VARIABLE BIND 
    
    v_fecha_proceso DATE := SYSDATE;

    -- VARIABLES %TYPE (mínimo 3, como pide la guía)

    v_id_emp        EMPLEADO.ID_EMP%TYPE;
    v_run           EMPLEADO.NUMRUN_EMP%TYPE;
    v_dv            EMPLEADO.DVRUN_EMP%TYPE;
    v_pnombre       EMPLEADO.PNOMBRE_EMP%TYPE;
    v_appaterno     EMPLEADO.APPATERNO_EMP%TYPE;
    v_sueldo        EMPLEADO.SUELDO_BASE%TYPE;
    v_fec_nac       EMPLEADO.FECHA_NAC%TYPE;
    v_fec_cont      EMPLEADO.FECHA_CONTRATO%TYPE;
    v_estado_civil  ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;

  
    -- VARIABLES DE PROCESO
   
    v_usuario   VARCHAR2(50);
    v_clave     VARCHAR2(50);
    v_anios     NUMBER;
    v_contador  NUMBER := 0;
    v_total_emp NUMBER;

BEGIN
   
    -- Total de empleados 

    SELECT COUNT(*)
    INTO v_total_emp
    FROM EMPLEADO
    WHERE ID_EMP BETWEEN 100 AND 320;

    -- Iteración por empleado 
    
    FOR i IN 100..320 LOOP
        BEGIN
            
            -- Obtener datos del empleado
            
            SELECT e.ID_EMP,
                   e.NUMRUN_EMP,
                   e.DVRUN_EMP,
                   e.PNOMBRE_EMP,
                   e.APPATERNO_EMP,
                   e.SUELDO_BASE,
                   e.FECHA_NAC,
                   e.FECHA_CONTRATO,
                   ec.NOMBRE_ESTADO_CIVIL
            INTO   v_id_emp,
                   v_run,
                   v_dv,
                   v_pnombre,
                   v_appaterno,
                   v_sueldo,
                   v_fec_nac,
                   v_fec_cont,
                   v_estado_civil
            FROM EMPLEADO e
            JOIN ESTADO_CIVIL ec
              ON e.ID_ESTADO_CIVIL = ec.ID_ESTADO_CIVIL
            WHERE e.ID_EMP = i;

            
            -- Años trabajados (cálculo en PL/SQL)
           
            v_anios := ROUND(MONTHS_BETWEEN(v_fecha_proceso, v_fec_cont) / 12);

           
            -- Generación de nombre de usuario
            
            v_usuario :=
                   LOWER(SUBSTR(v_estado_civil, 1, 1)) ||
                   LOWER(SUBSTR(v_pnombre, 1, 3)) ||
                   LENGTH(v_pnombre) ||
                   '*' ||
                   SUBSTR(v_sueldo, -1) ||
                   v_dv ||
                   v_anios ||
                   CASE
                       WHEN v_anios < 10 THEN 'X'
                       ELSE ''
                   END;

            
            -- Generación de CLAVE
       
            v_clave :=
                   SUBSTR(v_run, 3, 1) ||
                   (EXTRACT(YEAR FROM v_fec_nac) + 2) ||
                   (SUBSTR(v_sueldo, -3) - 1) ||
                   LOWER(
                       CASE
                           WHEN UPPER(v_estado_civil) IN ('CASADO','ACUERDO DE UNION CIVIL')
                               THEN SUBSTR(v_appaterno, 1, 2)
                           WHEN UPPER(v_estado_civil) IN ('DIVORCIADO','SOLTERO')
                               THEN SUBSTR(v_appaterno, 1, 1) || SUBSTR(v_appaterno, -1)
                           WHEN UPPER(v_estado_civil) = 'VIUDO'
                               THEN SUBSTR(v_appaterno, -3, 2)
                           WHEN UPPER(v_estado_civil) = 'SEPARADO'
                               THEN SUBSTR(v_appaterno, -2)
                       END
                   ) ||
                   v_id_emp ||
                   TO_CHAR(v_fecha_proceso, 'MMYYYY');

      
            -- Inserción en tabla destino
            
            INSERT INTO USUARIO_CLAVE
            VALUES (v_id_emp, v_run, v_dv,
                    v_pnombre || ' ' || v_appaterno,
                    v_usuario, v_clave);

            v_contador := v_contador + 1;

        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                NULL; 
        END;
    END LOOP;

    
    -- Confirmación de transacción (validación final)
    
    IF v_contador = v_total_emp THEN
        COMMIT;
        DBMS_OUTPUT.PUT_LINE('Proceso finalizado correctamente.');
        DBMS_OUTPUT.PUT_LINE('Empleados procesados: ' || v_contador);
    ELSE
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Error: cantidad de empleados no coincide.');
    END IF;

END;
/


