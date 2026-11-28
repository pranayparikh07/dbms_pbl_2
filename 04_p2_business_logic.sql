SET SERVEROUTPUT ON
SET TIMING ON

DROP SEQUENCE appointment_seq;
CREATE SEQUENCE appointment_seq START WITH 61101 INCREMENT BY 1 NOCACHE;

CREATE OR REPLACE FUNCTION txn_value(p_appointment_id IN NUMBER)
RETURN NUMBER IS
  v_fee NUMBER;
BEGIN
  SELECT CASE WHEN status='ACTIVE' THEN fee ELSE 0 END
  INTO v_fee
  FROM appointments
  WHERE appointment_id=p_appointment_id;
  RETURN v_fee;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20001,'Appointment does not exist');
END;
/

CREATE OR REPLACE PROCEDURE book_appointment(
  p_patient_id IN NUMBER,
  p_doctor_id IN NUMBER,
  p_visit_date IN DATE,
  p_slot_no IN NUMBER,
  p_appointment_id OUT NUMBER
) IS
  e_bad_patient EXCEPTION;
  e_bad_doctor EXCEPTION;
  e_duplicate EXCEPTION;
  e_no_slot EXCEPTION;
  e_bad_slot EXCEPTION;
  v_qty NUMBER;
  v_fee NUMBER;
  v_type VARCHAR2(10);
  v_count NUMBER;
BEGIN
  IF p_patient_id IS NULL OR p_visit_date IS NULL OR p_slot_no IS NULL THEN
    RAISE_APPLICATION_ERROR(-20002,'Patient, date and slot are required');
  END IF;

  BEGIN
    SELECT 1 INTO v_count FROM opd_patients WHERE patient_id=p_patient_id;
  EXCEPTION WHEN NO_DATA_FOUND THEN RAISE e_bad_patient;
  END;

  BEGIN
    SELECT available_qty,fee INTO v_qty,v_fee
    FROM doctors WHERE doctor_id=p_doctor_id
    FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN RAISE e_bad_doctor;
  END;

  IF p_slot_no NOT BETWEEN 1 AND 100 THEN RAISE e_bad_slot; END IF;
  IF v_qty < 1 THEN RAISE e_no_slot; END IF;

  SELECT COUNT(*) INTO v_count
  FROM appointments
  WHERE patient_id=p_patient_id
    AND doctor_id=p_doctor_id
    AND visit_date=p_visit_date
    AND status='ACTIVE';
  IF v_count>0 THEN RAISE e_duplicate; END IF;

  SELECT COUNT(*) INTO v_count
  FROM appointments
  WHERE patient_id=p_patient_id
    AND doctor_id=p_doctor_id
    AND status='ACTIVE'
    AND visit_date BETWEEN p_visit_date-7 AND p_visit_date-1;
  IF v_count>0 THEN
    v_type := 'FOLLOWUP';
    v_fee := v_fee*0.50;
  ELSE
    v_type := 'NEW';
  END IF;

  p_appointment_id := appointment_seq.NEXTVAL;
  INSERT INTO appointments(
    appointment_id,patient_id,doctor_id,visit_date,slot_no,
    fee,diagnosis,status,appointment_type
  ) VALUES (
    p_appointment_id,p_patient_id,p_doctor_id,p_visit_date,p_slot_no,
    v_fee,'Booked through ECED2D2611 procedure','ACTIVE',v_type
  );
  UPDATE doctors SET available_qty=available_qty-1
  WHERE doctor_id=p_doctor_id;
EXCEPTION
  WHEN e_bad_patient THEN
    RAISE_APPLICATION_ERROR(-20003,'Patient does not exist');
  WHEN e_bad_doctor THEN
    RAISE_APPLICATION_ERROR(-20004,'Doctor does not exist');
  WHEN e_bad_slot THEN
    RAISE_APPLICATION_ERROR(-20005,'Slot number must be between 1 and 100');
  WHEN e_no_slot THEN
    RAISE_APPLICATION_ERROR(-20006,'No free slot is available');
  WHEN e_duplicate THEN
    RAISE_APPLICATION_ERROR(-20007,'Rule 1: one booking per patient, doctor and day');
END;
/

CREATE OR REPLACE PROCEDURE reverse_appointment(
  p_appointment_id IN NUMBER
) IS
  v_status VARCHAR2(10);
  v_doctor NUMBER;
BEGIN
  BEGIN
    SELECT status,doctor_id INTO v_status,v_doctor
    FROM appointments
    WHERE appointment_id=p_appointment_id
    FOR UPDATE;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20008,'Appointment does not exist');
  END;

  IF v_status='CANCELLED' THEN
    RAISE_APPLICATION_ERROR(-20009,'Appointment was already cancelled');
  END IF;

  UPDATE appointments SET status='CANCELLED'
  WHERE appointment_id=p_appointment_id;
  UPDATE doctors SET available_qty=available_qty+1
  WHERE doctor_id=v_doctor;
END;
/

CREATE OR REPLACE TRIGGER trg_appointment_rule2
BEFORE INSERT OR UPDATE ON appointments
FOR EACH ROW
DECLARE
  PRAGMA AUTONOMOUS_TRANSACTION;
  v_full_fee NUMBER;
  v_previous NUMBER;
BEGIN
  IF :NEW.status='ACTIVE' THEN
    SELECT COUNT(*) INTO v_previous
    FROM appointments
    WHERE patient_id=:NEW.patient_id
      AND doctor_id=:NEW.doctor_id
      AND status='ACTIVE'
      AND appointment_id<>NVL(:NEW.appointment_id,-1)
      AND visit_date BETWEEN :NEW.visit_date-7 AND :NEW.visit_date-1;

    SELECT fee INTO v_full_fee
    FROM doctors
    WHERE doctor_id=:NEW.doctor_id;

    IF v_previous>0 THEN
      IF :NEW.appointment_type<> 'FOLLOWUP' THEN
        RAISE_APPLICATION_ERROR(-20010,'Rule 2: a follow-up within 7 days must be marked FOLLOWUP');
      END IF;
      :NEW.fee := v_full_fee*0.50;
    ELSE
      IF :NEW.appointment_type='FOLLOWUP' THEN
        RAISE_APPLICATION_ERROR(-20011,'Follow-up type requires a prior visit within 7 days');
      END IF;
      :NEW.fee := v_full_fee;
    END IF;
  END IF;
END;
/

CREATE OR REPLACE TRIGGER trg_doctors_audit
AFTER INSERT OR UPDATE OR DELETE ON doctors
FOR EACH ROW
BEGIN
  IF INSERTING THEN
    INSERT INTO item_audit(doctor_id,operation,old_qty,new_qty,changed_by,changed_at)
    VALUES(:NEW.doctor_id,'INSERT',NULL,:NEW.available_qty,USER,SYSTIMESTAMP);
  ELSIF UPDATING THEN
    INSERT INTO item_audit(doctor_id,operation,old_qty,new_qty,changed_by,changed_at)
    VALUES(:NEW.doctor_id,'UPDATE',:OLD.available_qty,:NEW.available_qty,USER,SYSTIMESTAMP);
  ELSE
    INSERT INTO item_audit(doctor_id,operation,old_qty,new_qty,changed_by,changed_at)
    VALUES(:OLD.doctor_id,'DELETE',:OLD.available_qty,NULL,USER,SYSTIMESTAMP);
  END IF;
END;
/

CREATE OR REPLACE VIEW opd_entry_view AS
SELECT a.appointment_id,p.patient_name,d.doctor_name,
       a.visit_date,a.slot_no,a.fee,a.status,a.appointment_type
FROM appointments a
JOIN opd_patients p ON p.patient_id=a.patient_id
JOIN doctors d ON d.doctor_id=a.doctor_id;

CREATE OR REPLACE TRIGGER trg_opd_entry_insert
INSTEAD OF INSERT ON opd_entry_view
FOR EACH ROW
DECLARE
  v_patient NUMBER;
  v_doctor NUMBER;
  v_new_id NUMBER;
BEGIN
  BEGIN
    SELECT MIN(patient_id) INTO v_patient FROM opd_patients
    WHERE patient_name=:NEW.patient_name;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20012,'Patient name not found');
  END;
  BEGIN
    SELECT MIN(doctor_id) INTO v_doctor FROM doctors
    WHERE doctor_name=:NEW.doctor_name;
  EXCEPTION WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20013,'Doctor name not found');
  END;
  book_appointment(v_patient,v_doctor,:NEW.visit_date,:NEW.slot_no,v_new_id);
END;
/

CREATE OR REPLACE PROCEDURE print_month_report(
  p_month IN NUMBER
) IS
  CURSOR c_month IS
    SELECT p.patient_id,p.patient_name,
           SUM(txn_value(a.appointment_id)) total_value
    FROM opd_patients p
    JOIN appointments a ON a.patient_id=p.patient_id
    WHERE EXTRACT(MONTH FROM a.visit_date)=p_month
      AND a.status='ACTIVE'
    GROUP BY p.patient_id,p.patient_name
    ORDER BY SUM(txn_value(a.appointment_id)) DESC;
  v_rank NUMBER:=0;
  v_total NUMBER:=0;
BEGIN
  DBMS_OUTPUT.PUT_LINE('ECED2D2611 - Month '||p_month||' report');
  FOR r IN c_month LOOP
    v_rank:=v_rank+1;
    EXIT WHEN v_rank>10;
    DBMS_OUTPUT.PUT_LINE(LPAD(v_rank,2,'0')||' '||r.patient_id||' '||
      r.patient_name||' '||TO_CHAR(r.total_value,'9999990.00'));
  END LOOP;
  SELECT SUM(txn_value(appointment_id)) INTO v_total
  FROM appointments
  WHERE EXTRACT(MONTH FROM visit_date)=p_month
    AND status='ACTIVE';
  DBMS_OUTPUT.PUT_LINE('Grand total: '||TO_CHAR(v_total,'999999999.00'));
END;
/

CREATE OR REPLACE PROCEDURE month_end_april IS
  CURSOR c_april IS
    SELECT appointment_id,patient_id,doctor_id,visit_date,fee
    FROM appointments
    WHERE EXTRACT(MONTH FROM visit_date)=4
      AND status='ACTIVE'
    FOR UPDATE;
  v_full_fee NUMBER;
  v_count NUMBER:=0;
BEGIN
  EXECUTE IMMEDIATE 'ALTER TRIGGER trg_appointment_rule2 DISABLE';
  FOR r IN c_april LOOP
    SELECT COUNT(*) INTO v_count
    FROM appointments
    WHERE patient_id=r.patient_id
      AND doctor_id=r.doctor_id
      AND status='ACTIVE'
      AND appointment_id<>r.appointment_id
      AND visit_date BETWEEN r.visit_date-7 AND r.visit_date-1;
    IF v_count>0 THEN
      SELECT fee INTO v_full_fee FROM doctors
      WHERE doctor_id=r.doctor_id;
      UPDATE appointments
      SET fee=v_full_fee*0.50,appointment_type='FOLLOWUP'
      WHERE CURRENT OF c_april;
    END IF;
  END LOOP;
  COMMIT;
  EXECUTE IMMEDIATE 'ALTER TRIGGER trg_appointment_rule2 ENABLE';
END;
/
