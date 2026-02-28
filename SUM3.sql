
--TRIGGER PARA MANEJO CONSUMOS, DESPUÉS DE ALGUNA TRANSACCION SOBRE LA TABLA CONSUMO, ACTUALIZA AUTOMATICAMENTE LA TABLA TOTAL_CONSUMOS.
--MANEJA LAS TRANSACCIONES INSERT, UPADATE Y DELETE CON AFTER(después de realizadas las transacciones).
CREATE OR REPLACE TRIGGER trg_manejo_consumo 
    AFTER INSERT OR UPDATE ON consumo FOR EACH ROW
    BEGIN 
        IF INSERTING THEN
            IF :NEW.monto > 0 THEN 
                UPDATE total_consumos
                SET monto_consumos = monto_consumos + :NEW.monto
                WHERE id_huesped = :NEW.id_huesped;
            ELSE DBMS_OUTPUT.PUT_LINE('Un consumo no puede ser de 0 o Menor');    
            END IF;
        END IF;
            
        IF UPDATING THEN
            IF :NEW.monto <> :OLD.monto THEN 
                UPDATE total_consumos
                SET monto_consumos = monto_consumos + (:NEW.monto - :OLD.monto)
                WHERE id_huesped = :NEW.id_huesped;
            ELSE DBMS_OUTPUT.PUT_LINE('El monto para actualizar no puede ser de 0');    
            END IF;
        END IF;
    END trg_manejo_consumo;
    /
    
CREATE OR REPLACE TRIGGER trg_eliminar_consumo
    BEFORE DELETE ON consumo  FOR EACH ROW  
        BEGIN
            UPDATE total_consumos
            SET monto_consumos = monto_consumos - :OLD.monto
            WHERE id_huesped = :OLD.id_huesped;    
    END trg_eliminar_consumo;
/

    --VISUALIZACION DE LAS TABLAS CONSUMO Y MONTO_CONSUMOS
    SELECT *
    FROM consumo
    WHERE id_huesped IN (340003,340004,340006,340008,340009)
    ORDER BY 3;
    
    SELECT id_huesped,
        monto_consumos
    FROM total_consumos 
    WHERE id_huesped IN (340003,340004,340006,340008,340009)
    ORDER BY 1;
    
    --INSERCION DE UN CONSUMO
    INSERT INTO consumo(id_consumo,id_reserva,id_huesped,monto) 
    VALUES(11527,1587,340006,150);
    
    --ELIMINACION DE UN CONSUMO
    DELETE FROM consumo
    WHERE id_consumo = 11473;
    
    --ACTUALIZACION DE UN CONSUMO
    UPDATE consumo
    SET monto = 95
    WHERE id_consumo = 10688;
    /
    
    --VISUALIZACION DESPUES DE CAMBIOS Y ACTIVACION AUTOMATICA DE TRIGGER SOBRE LA TABLA TOTAL_CONSUMOS
    SELECT *
    FROM consumo
    WHERE id_huesped IN (340003,340004,340006,340008,340009)
    ORDER BY 3;
    
    SELECT id_huesped,
        monto_consumos
    FROM total_consumos 
    WHERE id_huesped IN (340003,340004,340006,340008,340009)
    ORDER BY 1;
    /
    --DEVUELVE TODO A COMO ESTABA ANTES DE LAS OPERACIONES, CON EL SELECT ANTERIOR SE PUEDEN VERIFICAR LOS CAMBIOS.
    --Se establece solo como entorno de pruebas
    ROLLBACK;
    /
    
-----------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------------------

--CABEZA DEL PACKAGE
CREATE OR REPLACE PACKAGE pkg_tours IS
    
    FUNCTION fn_monto_tours(p_id_huesped NUMBER) 
        RETURN NUMBER;
        
END pkg_tours;
/

--CUERPO DEL PACKAGE
CREATE OR REPLACE PACKAGE BODY pkg_tours IS 

    /*Funcion que obtiene el monto de los tours de un huesped. Al no estar bien definido el modelo se obtienen todos los tours del huesped
    y es multiplicado el monto por la cantidad de personas que tomaron el tour obteniendo un total global de tours tomados por huesped 
    independientemente de la fecha de salida o numero de reserva.
    El id será recibido como parametro despues de haber aplicado el filtro de la fecha de salida en el cursor del procedimiento pricipal.
    La funcion en caso de excepcion, la controlara y almacenará la ocurrencia en una tabla de registro de errores.*/
    FUNCTION fn_monto_tours(p_id_huesped NUMBER)        
        RETURN NUMBER 
        IS v_costo_tours NUMBER(9);
        v_nombre_sub VARCHAR2(50);
        v_mensaje_error VARCHAR2(150);
        BEGIN  
            SELECT ROUND(NVL(SUM(t.valor_tour * ht.num_personas),0))
            INTO v_costo_tours    
            FROM tour t
            INNER JOIN huesped_tour ht ON t.id_tour = ht.id_tour
            WHERE ht.id_huesped = p_id_huesped;
                
        RETURN v_costo_tours;
        
         EXCEPTION 
            WHEN NO_DATA_FOUND THEN
                v_nombre_sub := 'fn_monto_tours';
                v_mensaje_error := 'Huesped sin tours '|| SQLERRM;
                
                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                
                RETURN 0;
                
            WHEN OTHERS THEN   
                v_nombre_sub := 'fn_monto_tours';
                v_mensaje_error := SQLERRM;

                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                
                RETURN 0;
        
        END fn_monto_tours;
        
END pkg_tours;
/


--FUNCION ALMACENADA PARA OBTENER LA AGENCIA DEL HUESPED, CONTROLA EXCEPCIONES Y LAS REGISTRA.
--EN CASO DE NO POSEER AGENCIA O ERROR RETORNA : (NO REGISTRA AGENCIA).
CREATE OR REPLACE FUNCTION fn_agencia_huesped(p_id_huesped NUMBER)
    RETURN VARCHAR2
    IS 
        v_agencia VARCHAR2(50);
        v_nombre_sub VARCHAR2(50);
        v_mensaje_error VARCHAR2(150);
    BEGIN
        SELECT 
            a.nom_agencia
        INTO  v_agencia   
        FROM agencia a
        INNER JOIN huesped h ON h.id_agencia = a.id_agencia
        WHERE h.id_huesped = p_id_huesped;
        
        RETURN v_agencia;    
        
        EXCEPTION 
            WHEN NO_DATA_FOUND THEN
                v_nombre_sub := 'fn_agencia_huesped';
                v_mensaje_error := 'Huesped sin agencia '|| SQLERRM;
                
                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                
                RETURN 'NO REGISTRA AGENCIA';
                
            WHEN OTHERS THEN   
                v_nombre_sub := 'fn_agencia_huesped';
                v_mensaje_error := SQLERRM;

                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                
                RETURN 'NO REGISTRA AGENCIA';
    END fn_agencia_huesped;
/


--FUNCION QUE DEVUELVE EL TOTAL DE CONSUMO DEL CLIENTE
/*Por solicitud del cliente el monto se debe obtener de la tabla "total_consumos", pero en esta ocacion la obtendremos de la tabla "consumo".
PORQUE? : porque si lo hacemos de la tabla "total_consumos" se obtiene el monto global de consumos del huesped sin asociar una reserva.
QUE PASARÍA? : el huesped al momento de pagar se le cobraria todos los consumos incluyendo los que no pertenecen a la reserva a pagar,
 además suponiendo que tiene 2 reservas al momento de pagar la segunda se le cobraria todo denuevo ocasionando cobros duplicados.
SOLUCION: obtener los datos desde la tabla "consumo" la cual SI relaciona los consumos a una reserva lo cual permite obtener los datos correctos*/
CREATE OR REPLACE FUNCTION fn_total_consumos(p_id_huesped NUMBER)
    RETURN NUMBER
    IS  v_consumo_total NUMBER(9);
        v_nombre_sub VARCHAR2(50);
        v_mensaje_error VARCHAR2(150);
    BEGIN
    --obtencion de la suma de los montos asociados a un huesped y a una reserva
        SELECT 
            NVL(SUM(c.monto),0)
        INTO v_consumo_total
        FROM consumo c
        INNER JOIN reserva r ON r.id_reserva = c.id_reserva
        WHERE c.id_huesped = p_id_huesped AND TRUNC(r.ingreso + r.estadia) = TO_DATE('18-08-2021','DD-MM-YYYY');
        --WHERE c.id_huesped = p_id_huesped AND TRUNC(r.ingreso + r.estadia) = TRUNC(SYSDATE);
        
        RETURN v_consumo_total;
        
         EXCEPTION 
            WHEN OTHERS THEN
                v_nombre_sub := 'fn_total_consumos';
                v_mensaje_error := 'NO SE ENCONTRÓ UN VALOR'|| SQLERRM;
                
                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                RETURN 0;
        
    END fn_total_consumos;
/


--FUNCION PARA LA OBTENCION DEL VALOR DE LA ESTADIA POR RESERVA INCLUYENDO EL VALOR X PASAJERO,HABITACION Y MINIBAR
--recibe como parametros el cargo x pasajero en moneda nacional, valor de cambio a dolar y el id del huesped
CREATE OR REPLACE FUNCTION fn_valor_estadia(p_id_huesped NUMBER,p_cambio_dolar NUMBER,p_cargo_persona NUMBER)
    RETURN NUMBER
    IS 
    /*cursor para obtención de cantidad de dias de estadia, tipo de habitacion, valor de habitacion y minibar filtrando por fecha de 
    salida de la reserva y huesped*/
        CURSOR c_res_habitacion IS
            SELECT 
                r.estadia,
                h.tipo_habitacion, 
                h.valor_habitacion,
                h.valor_minibar
            FROM  reserva r
            INNER JOIN detalle_reserva dr ON r.id_reserva = dr.id_reserva
            INNER JOIN habitacion h ON dr.id_habitacion = h.id_habitacion
            WHERE r.id_huesped = p_id_huesped AND TRUNC(r.ingreso + r.estadia) = TO_DATE('18-08-2021','DD-MM-YYYY');--TRUNC(SYSDATE) ;
    
        v_cursor_habitacion c_res_habitacion%ROWTYPE;
        v_cambio_dolar NUMBER(9) := p_cambio_dolar;
        v_cant_pasajeros NUMBER(2);
         
        --cambio del cargo x persona de moneda nacional a dolar.
        v_cargo_persona NUMBER(9):= ROUND(p_cargo_persona/p_cambio_dolar);
        
        --valores totales
        v_valor_x_personas NUMBER(9);
        v_valor_total NUMBER(9):=0;
        v_valor_hab_mbar NUMBER(9);
        
        --variables para registro de errores
        v_nombre_sub VARCHAR2(50);
        v_mensaje_error VARCHAR2(150);
    BEGIN
        IF v_cambio_dolar = 0 THEN
             RETURN 0;
        END IF;
    
        OPEN c_res_habitacion;
            FETCH c_res_habitacion INTO v_cursor_habitacion;
            
            IF c_res_habitacion%NOTFOUND THEN
                CLOSE c_res_habitacion;
             RAISE_APPLICATION_ERROR(-20010,'No existe detalle de reserva para el huésped');
            END IF;
            
        LOOP
            --Ya que no se define la cantidad de pasajeros por habitacion asumiremos lo siguiente para los tipos de habitacion
            CASE TRIM(UPPER(v_cursor_habitacion.tipo_habitacion)) 
                WHEN 'S' THEN v_cant_pasajeros :=1;      --Tipo S : single 1 persona
                WHEN 'D' THEN v_cant_pasajeros :=2;      --Tipo D : doble  2 personas
                WHEN 'T' THEN v_cant_pasajeros :=3;      --Tipo T : triple 3 personas
                WHEN 'C' THEN v_cant_pasajeros :=4;      --Tipo C : cuadruple 4 personas
                WHEN 'SP' THEN v_cant_pasajeros :=1;     --Tipo SP : suite premium 1 persona
                WHEN 'SE' THEN v_cant_pasajeros :=2;     --Tipo SE : suite especial 2 personas
                ELSE  
                    RAISE_APPLICATION_ERROR(-20001,'No se encontro la reserva ');
            END CASE;
      
            --se obtiene el resultado de la cantidad de pasajeros por la cantidad de dias de estancia.
            v_valor_x_personas := v_cargo_persona * (v_cursor_habitacion.estadia * v_cant_pasajeros);
            
            --valor de la suma del costo de la habitacion y minibar multiplicado por los dias de hospedaje.
            v_valor_hab_mbar := (v_cursor_habitacion.valor_habitacion + v_cursor_habitacion.valor_minibar)* v_cursor_habitacion.estadia;
            
            /*en caso de 2 o mas reservas del mismo huesped con la misma salida se suma el valor total de ambas reservas por lo que se suma
            el valor total más los montos calculados.*/
            v_valor_total := v_valor_total + v_valor_x_personas + v_valor_hab_mbar;
            
            FETCH c_res_habitacion INTO v_cursor_habitacion;
             EXIT WHEN c_res_habitacion%NOTFOUND;
        
        END LOOP;
    
        CLOSE c_res_habitacion;
        RETURN v_valor_total;
        
        --Control de excepcion con registro en tabla de errores en caso de falla la funcion retorna 0
        EXCEPTION 
            WHEN OTHERS THEN
                v_nombre_sub := 'fn_valor_estadia';
                v_mensaje_error := SQLERRM;
                
                INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                RETURN 0;
        
    END fn_valor_estadia;
   /
   
   
--FUNCION PARA CONVERSION DE DOLAR A MONEDA NACIONAL
CREATE OR REPLACE FUNCTION fn_dolar_a_nacional(p_monto_dolar NUMBER, p_valor_dolar NUMBER)
    RETURN NUMBER
    IS
        v_monto_nacional NUMBER(12);
    BEGIN
        -- Validación para evitar división por cero
        IF p_valor_dolar IS NULL OR p_valor_dolar < 0 THEN
            RAISE_APPLICATION_ERROR(-20011,'El monto de cambio de dolar no puede ser igual o menor a 0');
        ELSIF p_monto_dolar IS NULL OR p_monto_dolar < 0 THEN 
            RAISE_APPLICATION_ERROR(-20012,'El monto en dolares a transformar no puede ser igual o menor a 0');
        END IF;
    
        RETURN  ROUND(p_monto_dolar * p_valor_dolar);  
    END fn_dolar_a_nacional;
/

--FUNCION REUTILIZABLE PARA CALCULO DE DESCUENTO DE UNA AGENCIA
/*se ingresa cmo parametro el id de la agencia que proporciona el descuento, el porcentaje de descuento,
el valor al cual se le aplicará el dscto y una variable out para obtener el valor del descuento*/
CREATE OR REPLACE FUNCTION fn_aplicar_descuento_agencia (p_id_agencia NUMBER, p_porc_dscto NUMBER,p_subtotal NUMBER,p_descuento OUT NUMBER) 
RETURN NUMBER
IS
    v_monto_total NUMBER;
BEGIN
    --validacion de porcentaje válido
    IF p_porc_dscto < 0 OR p_porc_dscto > 80 THEN
        RAISE_APPLICATION_ERROR(-20010, 
           'El porcentaje debe estar entre 0 y 100');
    END IF;

    -- cerifica que la agencia tenga un valor.
    IF p_id_agencia IS NOT NULL THEN
        p_descuento := ROUND(p_subtotal * (p_porc_dscto / 100));
        v_monto_total := p_subtotal - p_descuento;
    ELSE
        p_descuento := 0;
        v_monto_total := p_subtotal;
    END IF;

    RETURN v_monto_total;

END fn_aplicar_descuento_agencia;
/


--PROCEDIMIENTO ALMACENADO PRINCIPAL PARA OPERACION
CREATE OR REPLACE PROCEDURE ps_calculo_pagos(p_cambio_dolar NUMBER, p_cargo_persona NUMBER)
    IS
        v_cambio_dolar NUMBER(4) := p_cambio_dolar;
        v_cargo_persona NUMBER(9) := p_cargo_persona;
        v_pct_dscto NUMBER(2,2) := 0;
        v_dscto_consumos NUMBER(6) := 0; 
        v_dscto_consumos_nacional NUMBER(6) :=0; 
        v_nom_agencia VARCHAR2(40);  
        
        v_descuento NUMBER(9) := 0;          --MONTO DE DESCUENTO 
        v_monto_x_habitacion NUMBER(9) := 0; -- MONTO X HABITACION,MINI BAR Y CANTIDAD DE PASAJEROS;
        v_mon_tours NUMBER(9) := 0;          -- COSTO TOURS
        v_consumos NUMBER(9) := 0;           -- COSTO CONSUMOS DEL CLIENTE
        v_subtotal NUMBER(9) := 0;           -- COSTO ALOJAMIENTO + CONSUMOS + VALOR POR PERSONA
        v_monto_total_pago NUMBER(9) := 0;   -- SUBTOTAL - DESCUENTOS
        v_total_pago_nacional NUMBER(9) := 0;-- MONTO TOTAL EN MONEDA NACIONAL
        
        --cariables para almacenar montos en moneda nacional
        v_monto_x_habitacion_nacional NUMBER(9) := 0;
        v_mon_tours_nacional NUMBER(9) := 0;         
        v_consumos_nacional NUMBER(9) := 0;    
        v_subtotal_nacional NUMBER(9) := 0;
        v_descuento_nacional NUMBER(9) := 0;
        
        --variables para manejo de errores
        v_nombre_sub VARCHAR2(50);
        v_mensaje_error VARCHAR2(150);
        
        --obtencion de los datos del huesped filtrado por la fecha de salida de la reserva
        CURSOR c_huespedes IS 
            SELECT DISTINCT
                h.id_huesped,
                h.nom_huesped,
                h.appat_huesped,
                h.apmat_huesped
            FROM huesped h
            INNER JOIN reserva r ON r.id_huesped = h.id_huesped
            WHERE r.ingreso = (TO_DATE('18-08-2021','DD-MM-YYYY') - r.estadia); 
           --WHERE SYSDATE = r.ingreso+r.estadia;
        
        v_reg_huespedes c_huespedes%ROWTYPE;
        
    BEGIN    
    --truncado de tabla de destino de resultado y registro de errores
        EXECUTE IMMEDIATE 'TRUNCATE TABLE reg_errores';
        EXECUTE IMMEDIATE 'TRUNCATE TABLE detalle_diario_huespedes';
      
        OPEN c_huespedes;
        LOOP
            FETCH c_huespedes INTO v_reg_huespedes;
            EXIT WHEN c_huespedes%NOTFOUND;
            
            BEGIN
            --Obtencion de datos ocupando las funciones creadas con anterioridad
                v_nom_agencia := fn_agencia_huesped(v_reg_huespedes.id_huesped);
                v_monto_x_habitacion := fn_valor_estadia(v_reg_huespedes.id_huesped, v_cambio_dolar, v_cargo_persona);
                v_mon_tours := pkg_tours.fn_monto_tours(v_reg_huespedes.id_huesped);
                v_consumos  := fn_total_consumos(v_reg_huespedes.id_huesped);
                v_dscto_consumos :=0;
                 --OBTENCION DE DESCUENTO SEGUN TRAMO DE CONSUMOS
                SELECT
                    NVL(pct,0)
                INTO v_pct_dscto    
                FROM tramos_consumos
                WHERE v_consumos BETWEEN vmin_tramo AND vmax_tramo;
                
                IF v_pct_dscto > 0 THEN
                    v_dscto_consumos := v_consumos * v_pct_dscto;
                    --v_consumos := v_consumos * (1 + v_pct_dscto);
                END IF;
                
                v_dscto_consumos_nacional := fn_dolar_a_nacional(v_dscto_consumos,v_cambio_dolar);
                
                --En el subtotal no se incluirá el valor de los tours ya que es informacion inconsistente.
                v_subtotal := v_monto_x_habitacion + v_consumos;
                
                --aplicacion de descuento    
                v_monto_total_pago := fn_aplicar_descuento_agencia (4, 12,v_subtotal,v_descuento);
                v_monto_total_pago := v_monto_total_pago - v_dscto_consumos;
            
                --CAMBIO A MONEDA NACIONAL
                v_monto_x_habitacion_nacional := fn_dolar_a_nacional(v_monto_x_habitacion, v_cambio_dolar);
                v_mon_tours_nacional := fn_dolar_a_nacional(v_mon_tours, v_cambio_dolar);     
                v_consumos_nacional := fn_dolar_a_nacional(v_consumos, v_cambio_dolar); 
                v_subtotal_nacional := fn_dolar_a_nacional(v_subtotal, v_cambio_dolar);
                v_descuento_nacional := fn_dolar_a_nacional(v_descuento, v_cambio_dolar);
                v_total_pago_nacional := fn_dolar_a_nacional(v_monto_total_pago, v_cambio_dolar);
            
            --INSERCION A TABLA DETALLE_DIARIO_HUESPED
            INSERT INTO detalle_diario_huespedes
            VALUES(v_reg_huespedes.id_huesped,v_reg_huespedes.nom_huesped,v_nom_agencia,v_monto_x_habitacion_nacional,v_consumos_nacional
                ,v_mon_tours_nacional,v_subtotal_nacional,v_dscto_consumos_nacional,v_descuento_nacional,v_total_pago_nacional);
            
            EXCEPTION 
            WHEN OTHERS THEN
                /*dado que la funcion de cambio a moneda nacional puede ser reutilizada asumiremos que pueden ingresar valores no 
                controlados en futuros procesos por lo cual ante una posible multiplicacion por cero o valores negativos 
                detendremos el proceso para evitar perdidas monetarias*/
                IF SQLCODE IN (-20011, -20012) THEN
                    v_nombre_sub := 'fn_dolar_a_nacional';
                    v_mensaje_error := 'ERROR CRITICO FINANCIERO' || SQLERRM;
                
                    INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                    VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                    RAISE;
                ELSE 
                    v_nombre_sub := 'ps_calculo_pagos';
                    v_mensaje_error := SQLERRM;
                
                    INSERT INTO reg_errores(id_error,nomsubprograma,msg_error)
                    VALUES(sq_error.nextval,v_nombre_sub,v_mensaje_error);
                END IF;
            END;
            
        END LOOP;
        CLOSE c_huespedes;
        
END ps_calculo_pagos;        
/

--EJECUCION DEL PROCEDIMIENTO CON UN VALOR DE CAMBIO DE DOLAR DE 915 Y UN CARGO POR PASAJERO DE 35.000 PESOS
EXEC ps_calculo_pagos(915,35000)
/

--VISUALIZACION DE DATOS
SELECT 
    id_huesped,nombre,agencia,alojamiento,consumos,subtotal_pago,descuento_consumos,descuentos_agencia,total
FROM detalle_diario_huespedes;

SELECT *
FROM reg_errores;
