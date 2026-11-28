SET SERVEROUTPUT ON

CREATE OR REPLACE PROCEDURE naive_doctor_booking(
  p_patient_id IN NUMBER,
  p_doctor_id IN NUMBER,
  p_visit_date IN DATE
) IS
  v_qty NUMBER;
  v_new_id NUMBER;
BEGIN
  SELECT available_qty INTO v_qty FROM doctors
  WHERE doctor_id=p_doctor_id;
  DBMS_OUTPUT.PUT_LINE('Naive read qty='||v_qty||
    ' at '||TO_CHAR(SYSTIMESTAMP,'HH24:MI:SS.FF'));
  DBMS_SESSION.SLEEP(10);
  UPDATE doctors SET available_qty=v_qty-1
  WHERE doctor_id=p_doctor_id;
  v_new_id:=appointment_seq.NEXTVAL;
  INSERT INTO appointments(
    appointment_id,patient_id,doctor_id,visit_date,slot_no,
    fee,status,appointment_type
  ) SELECT v_new_id,p_patient_id,p_doctor_id,p_visit_date,1,
           fee,'ACTIVE','NEW'
  FROM doctors WHERE doctor_id=p_doctor_id;
  COMMIT;
END;
/

CREATE OR REPLACE PROCEDURE lock_doctor_booking(
  p_patient_id IN NUMBER,
  p_doctor_id IN NUMBER,
  p_visit_date IN DATE
) IS
  v_qty NUMBER;
  v_new_id NUMBER;
BEGIN
  SELECT available_qty INTO v_qty FROM doctors
  WHERE doctor_id=p_doctor_id
  FOR UPDATE;
  DBMS_SESSION.SLEEP(10);
  IF v_qty<1 THEN
    RAISE_APPLICATION_ERROR(-20020,'No free slot');
  END IF;
  UPDATE doctors SET available_qty=v_qty-1
  WHERE doctor_id=p_doctor_id;
  v_new_id:=appointment_seq.NEXTVAL;
  INSERT INTO appointments(
    appointment_id,patient_id,doctor_id,visit_date,slot_no,
    fee,status,appointment_type
  ) SELECT v_new_id,p_patient_id,p_doctor_id,p_visit_date,1,
           fee,'ACTIVE','NEW'
  FROM doctors WHERE doctor_id=p_doctor_id;
  COMMIT;
END;
/

CREATE OR REPLACE PROCEDURE atomic_doctor_booking(
  p_patient_id IN NUMBER,
  p_doctor_id IN NUMBER,
  p_visit_date IN DATE,
  p_success OUT VARCHAR2
) IS
  v_new_id NUMBER;
BEGIN
  UPDATE doctors SET available_qty=available_qty-1
  WHERE doctor_id=p_doctor_id AND available_qty>=1;
  IF SQL%ROWCOUNT<>1 THEN
    RAISE_APPLICATION_ERROR(-20021,'No free slot');
  END IF;
  v_new_id:=appointment_seq.NEXTVAL;
  INSERT INTO appointments(
    appointment_id,patient_id,doctor_id,visit_date,slot_no,
    fee,status,appointment_type
  ) SELECT v_new_id,p_patient_id,p_doctor_id,p_visit_date,1,
           fee,'ACTIVE','NEW'
  FROM doctors WHERE doctor_id=p_doctor_id;
  COMMIT;
  p_success:='SUCCESS';
END;
/

CREATE OR REPLACE PROCEDURE serializable_doctor_booking(
  p_patient_id IN NUMBER,
  p_doctor_id IN NUMBER,
  p_visit_date IN DATE
) IS
  v_qty NUMBER;
  v_new_id NUMBER;
  v_try NUMBER:=0;
BEGIN
  LOOP
    v_try:=v_try+1;
    BEGIN
      SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
      SELECT available_qty INTO v_qty FROM doctors
      WHERE doctor_id=p_doctor_id;
      DBMS_SESSION.SLEEP(1);
      UPDATE doctors SET available_qty=v_qty-1
      WHERE doctor_id=p_doctor_id;
      v_new_id:=appointment_seq.NEXTVAL;
      INSERT INTO appointments(
        appointment_id,patient_id,doctor_id,visit_date,slot_no,
        fee,status,appointment_type
      ) SELECT v_new_id,p_patient_id,p_doctor_id,p_visit_date,1,
               fee,'ACTIVE','NEW'
      FROM doctors WHERE doctor_id=p_doctor_id;
      COMMIT;
      EXIT;
    EXCEPTION
      WHEN OTHERS THEN
        IF SQLCODE=-8177 AND v_try<3 THEN
          ROLLBACK;
        ELSE
          RAISE;
        END IF;
    END;
  END LOOP;
END;
/

CREATE OR REPLACE PROCEDURE unsafe_patient_search(p_text IN VARCHAR2) IS
  v_sql VARCHAR2(4000);
  v_cur SYS_REFCURSOR;
  v_id NUMBER;
  v_name VARCHAR2(100);
BEGIN
  v_sql:='SELECT patient_id,patient_name FROM opd_patients WHERE patient_name='''||p_text||'''';
  OPEN v_cur FOR v_sql;
  LOOP
    FETCH v_cur INTO v_id,v_name;
    EXIT WHEN v_cur%NOTFOUND;
    DBMS_OUTPUT.PUT_LINE(v_id||'|'||v_name);
  END LOOP;
  CLOSE v_cur;
END;
/

CREATE OR REPLACE PROCEDURE safe_patient_search(p_text IN VARCHAR2) IS
  v_cur SYS_REFCURSOR;
  v_id NUMBER;
  v_name VARCHAR2(100);
BEGIN
  OPEN v_cur FOR
    'SELECT patient_id,patient_name FROM opd_patients WHERE patient_name=:p'
    USING p_text;
  LOOP
    FETCH v_cur INTO v_id,v_name;
    EXIT WHEN v_cur%NOTFOUND;
    DBMS_OUTPUT.PUT_LINE(v_id||'|'||v_name);
  END LOOP;
  CLOSE v_cur;
END;
/
