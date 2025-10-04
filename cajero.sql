SET SERVEROUTPUT ON
-----------------------------------------------------------------------------------------------
-- Crear la tabla Cajero
CREATE TABLE CAJERO(
    MONEDA FLOAT PRIMARY KEY,
    CANTIDAD INTEGER CHECK (CANTIDAD >= 0)
    );

-----------------------------------------------------------------------------------------------
-- Se insertan los valores en la tabla Cajero (moneda / Cantidad)
DECLARE
    TYPE TABLA IS TABLE OF NUMBER INDEX BY BINARY_INTEGER;
    TB TABLA;
BEGIN
    --
    TB(1):=5; -- valor del indice setea en 5
    TB(2):=2; -- valor del indice setea en 2
    TB(3):=1; -- valor del indice setea en 1
    FOR I IN REVERSE -2..2 LOOP
        FOR J IN 1..3 LOOP
            INSERT INTO CAJERO VALUES(POWER(10, I) * TB(J), 100);
        END LOOP;
    END LOOP;
END;
/

-----------------------------------------------------------------------------------------------
--Crear una copia de la tabla cajero
CREATE TABLE CAJERO_BK AS SELECT * FROM CAJERO;

SELECT * FROM CAJERO; --Probando las tabla
SELECT * FROM CAJERO_BK; --Probando la tabla BK

-----------------------------------------------------------------------------------------------
-- Función para chequear que la moneda exista en la tabla cajero
CREATE OR REPLACE FUNCTION chequear_moneda(p_moneda NUMBER) RETURN BOOLEAN IS
    numero NUMBER;
BEGIN
    SELECT COUNT(*) INTO numero FROM CAJERO WHERE MONEDA = p_moneda; --Selección de elementos
    IF numero = 0 THEN
        RETURN FALSE;
    END IF;
    RETURN TRUE;
END;
/

-----------------------------------------------------------------------------------------------
--Usando bloque anónimo revisar la existencia de la moneda en la tabla
DECLARE
    resultado BOOLEAN;
BEGIN
    resultado:= chequear_moneda(21);
    IF resultado THEN
        DBMS_OUTPUT.PUT_LINE('Existe la moneda');
    ELSE
        DBMS_OUTPUT.PUT_LINE('No existe la moneda');
    END IF;
END;
/

-----------------------------------------------------------------------------------------------
--Función para recibir un monto y descomponerlo, usando formato (# para concatenar)
CREATE OR REPLACE FUNCTION DESCOMPONER_MONTO(monto2 NUMBER) RETURN VARCHAR2 IS
    CURSOR C1 IS SELECT * FROM CAJERO ORDER BY MONEDA DESC;
    --Declarando variables correspondientes a los campos de la consulta
    v_moneda CAJERO.MONEDA%TYPE;
    v_cantidad CAJERO.CANTIDAD%TYPE;
    v_monto_descompuesto VARCHAR2(100) := '';
    v_resto NUMBER := 0;
    MONTO NUMBER := MONTO2;
    -- Declarando las EXCEPCIONES
    no_hay_vuelto EXCEPTION;
    falta_dinero EXCEPTION;

BEGIN
    -- Aquí vamos a comprobar que el vuelto no es negativo
    IF MONTO = 0 THEN
        RETURN '0-0#';
    END IF;
    IF MONTO < 0 THEN
        RAISE falta_dinero;
    END IF;

    --Se abre cursor
    OPEN C1;
    LOOP
        FETCH C1 INTO v_moneda, v_cantidad;
        EXIT WHEN C1%NOTFOUND;
        IF v_moneda <= MONTO THEN
            v_resto := FLOOR(MONTO / v_moneda); --Resto, cuanto dinero debe devolver
            IF v_cantidad >= v_resto THEN
                MONTO := MONTO - (v_resto * v_moneda);
                v_monto_descompuesto := (v_monto_descompuesto || v_resto || '-' || v_moneda || '#');
            END IF;
        END IF;
    END LOOP;
    CLOSE C1; -- Cierro cursor

    -- Si aun no tengo vuelto para dar, se debe a que no hay dinero suficiente en la caja
    IF MONTO > 0 THEN
        RAISE no_hay_vuelto;
    END IF;
    RETURN v_monto_descompuesto;

EXCEPTION -- Haciendo uso de las excepciones
    WHEN no_hay_vuelto THEN
        RETURN 'No hay vuelto suficiente.';
    WHEN falta_dinero THEN
        RETURN 'Falta dinero por pagar, solo entregaste ' || MONTO || '€';
END;
/

-----------------------------------------------------------------------------------------------
--Probando la función descomponer_monto
DECLARE
    resultado VARCHAR2(100);
BEGIN
    resultado := DESCOMPONER_MONTO(250); -- 1-200#1-50#
    DBMS_OUTPUT.PUT_LINE(resultado);
END;
/

-----------------------------------------------------------------------------------------------
--Revisando propiedades del Instr / Substr:
--Buscando primera coincidencia con Instr (primer #)
DECLARE
    v_monto VARCHAR2(100):= '1-200#3-50#2-2#';
BEGIN
    DBMS_OUTPUT.PUT_LINE(INSTR(v_monto, '#'));
END;
/

--Recortando la cadena con subsrt (1-200#)
DECLARE
    v_monto VARCHAR2(100):= '1-200#3-50#2-2#';
BEGIN
    DBMS_OUTPUT.PUT_LINE(SUBSTR(v_monto, 1,6));
END;
/

-----------------------------------------------------------------------------------------------
--Procedimiento para cobrar, se le entrega monto y valor a pagar
CREATE OR REPLACE PROCEDURE COBRAR(p_monto VARCHAR2, p_valor_pagar NUMBER) IS
    --Declarando las tablas
    TYPE TABLA IS TABLE OF NUMBER INDEX BY BINARY_INTEGER; -- TABLE -> como un dict en python
    tabla_recibido TABLA;
    tabla_vuelto TABLA;
    v_key BINARY_INTEGER; --Se utilizará para recorrer las tablas

    --Asignando variables
    v_monto VARCHAR2(100):= p_monto;
    v_corte NUMBER(10):= 0; -- Cortes con SUBSTR
    v_monto_total NUMBER(20) := 0;
    v_vuelto NUMBER(10) := 0;
    v_vuelto_str VARCHAR2(20) := 0;

    --Asignando variables auxiliares
    v_monto_aux VARCHAR2(10);
    v_cantidad_aux NUMBER(10);
    v_denominacion_aux NUMBER(10);

    -- Variable para consultar disponibilidad de cantidades
    v_cantidad_disponible CAJERO.CANTIDAD%TYPE; -- funciona TABLA.CAMPO

    --Asignando EXCEPCIONES
    moneda_no_existe EXCEPTION;
    no_hay_vuelto EXCEPTION;
    falta_dinero EXCEPTION;

BEGIN
    --Para limpiar la tabla antes de usar, luego vamos a rellenar tabla_recibido
    tabla_recibido.DELETE;

    WHILE INSTR(v_monto,'#')> 1 LOOP  -- Asegura que esté vacío ---> LENGTH(v_monto, '#') INSTR(v_monto, '#')
        --Separando cadenas
        v_corte:= INSTR(v_monto,'#');
        v_monto_aux:= SUBSTR(v_monto, 1,v_corte -1); --1-200
        v_monto:= SUBSTR(v_monto, v_corte + 1); --3-50#2-2#

        --Separando y asignando valores de cantidad y denominación (moneda)
        v_corte := INSTR(v_monto_aux,'-');
        v_cantidad_aux := TO_NUMBER(SUBSTR(v_monto_aux,1,v_corte -1)); -- 1
        v_denominacion_aux := SUBSTR(v_monto_aux,v_corte +1) * 100; --200 / se multiplica para no trabajar con decimales

        --Para verificar si el tipo de moneda existe
        IF CHEQUEAR_MONEDA(v_denominacion_aux/100) THEN
            --se agrega el lugar a asignar y devuelve null en caso de no haber nada
            tabla_recibido(v_denominacion_aux) := v_cantidad_aux;
            v_monto_total := v_monto_total + (v_cantidad_aux * (v_denominacion_aux / 100));
        ELSE
            RAISE moneda_no_existe; --Generar excepción "moneda no existe"
        END IF;
    END LOOP;

    -----------------------------------------------------------------------------------------------
    --Declarando el vuelto y transformarlo a char, se usa función descomponer
    v_vuelto :=  v_monto_total - p_valor_pagar;
    v_vuelto_str := DESCOMPONER_MONTO(v_vuelto); -- devuelve la cadena, comprobamos si es válido
    IF INSTR(v_vuelto_str, '#') = 0 THEN
        RAISE falta_dinero;
    END IF;

    IF v_vuelto = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Sin vuelto, pagaste la cantidad de dinero justa');
    END  IF;

    -----------------------------------------------------------------------------------------------
    --Para limpiar la tabla antes de usar, luego vamos a rellenar tabla_vuelto
    tabla_vuelto.DELETE;
    WHILE INSTR(v_vuelto_str, '#') > 1 LOOP --Asegura que esté vacío ---> LENGTH(v_monto, '#') INSTR(v_monto, '#')
        --Separando cadenas
        v_corte := INSTR(v_vuelto_str, '#');
        v_monto_aux := SUBSTR(v_vuelto_str, 1, v_corte - 1); --1-200
        v_vuelto_str := SUBSTR(v_vuelto_str, v_corte + 1); --3-50#2-2#

        --Separando y asignando valores de cantidad y denominación (moneda)
        v_corte := INSTR(v_monto_aux ,'-');
        v_cantidad_aux := TO_NUMBER(SUBSTR(v_monto_aux, 1, v_corte - 1));
        v_denominacion_aux := SUBSTR(v_monto_aux, v_corte +1) * 100; -- Evitar los indices decimales

        --Para verificar si el tipo de moneda existe
        IF CHEQUEAR_MONEDA(v_denominacion_aux/100) THEN
            -- se agrega el dinero a la tabla vuelto
            tabla_vuelto(v_denominacion_aux) := v_cantidad_aux;
        END IF;
    END LOOP;

    -----------------------------------------------------------------------------------------------
    -- Mostrando por pantalla la tabla de recibido
    v_key := tabla_recibido.LAST; --Muestra el ultimo
    DBMS_OUTPUT.PUT_LINE('Tabla Recibido');
    WHILE v_key IS NOT NULL LOOP
        DBMS_OUTPUT.PUT_LINE(v_key/100 || '->' || tabla_recibido(v_key));
        v_key := tabla_recibido.PRIOR(v_key); -- Inverso al next
    END LOOP;

        DBMS_OUTPUT.PUT_LINE('********');

    -- Mostrando por pantalla la tabla de vuelto
    v_key := tabla_vuelto.LAST;
    DBMS_OUTPUT.PUT_LINE('Tabla Vuelto');
    WHILE v_key IS NOT NULL LOOP
        DBMS_OUTPUT.PUT_LINE(v_key/100 || '->' || tabla_vuelto(v_key));
        v_key := tabla_vuelto.PRIOR(v_key); -- Inverso al next
    END LOOP;

    -----------------------------------------------------------------------------------------------
    -- Agregando el dinero a la tabla Cajero
    v_key := tabla_recibido.LAST; --Muestra el ultimo
    WHILE v_key IS NOT NULL LOOP
        UPDATE CAJERO
            SET CANTIDAD = CANTIDAD + tabla_recibido(v_key)
            WHERE MONEDA = (v_key/100);
        v_key := tabla_recibido.PRIOR(v_key);
    END LOOP;

    -- Quitando el dinero de la tabla Cajero
    v_key := tabla_vuelto.LAST;
    WHILE v_key IS NOT NULL LOOP
        UPDATE CAJERO
            SET CANTIDAD = CANTIDAD - tabla_vuelto(v_key)
            WHERE MONEDA = (v_key/100);
        v_key := tabla_vuelto.PRIOR(v_key);
    END LOOP;

    -----------------------------------------------------------------------------------------------
EXCEPTION
    WHEN moneda_no_existe THEN
        DBMS_OUTPUT.PUT_LINE('La denominación de ' || v_denominacion_aux/100 || '€ no existe' );
    WHEN no_hay_vuelto THEN
        DBMS_OUTPUT.PUT_LINE('No tenemos vuelto suficiente...');
    WHEN falta_dinero THEN
        DBMS_OUTPUT.PUT_LINE('Falta dinero...');
END;
/

-----------------------------------------------------------------------------------------------
-- Probando el procedimiento
DECLARE
    p_monto VARCHAR2(100) := '1-200#2-50#';
    p_valor_a_pagar NUMBER(10) := 300;
BEGIN
    COBRAR(p_monto, p_valor_a_pagar);
END;
/

EXEC COBRAR('1-200#', 57.2);
EXEC COBRAR('1-200#', 57.2);

SELECT * FROM CAJERO;
-----------------------------------------------------------------------------------------------
--Procedimiento para resetear la caja
CREATE OR REPLACE PROCEDURE RESET_CAJA IS
    CURSOR C1 IS SELECT MONEDA FROM CAJERO;
    v_moneda CAJERO.MONEDA%TYPE;
BEGIN
    OPEN C1;
    LOOP
        FETCH C1 INTO v_moneda;
        EXIT WHEN C1%NOTFOUND;
        UPDATE CAJERO
        SET CANTIDAD = 100 -- Se puede asignar otro monto por defecto
        WHERE MONEDA = v_moneda;
    END LOOP;
    DBMS_OUTPUT.PUT_LINE('Filas afectadas ' || C1%ROWCOUNT);
    CLOSE C1;
END;
/

EXECUTE RESET_CAJA;