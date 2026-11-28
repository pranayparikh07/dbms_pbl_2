SET SQLPROMPT "ECED2D2611> "
SET TIMING ON
SET SERVEROUTPUT ON

UPDATE doctors SET available_qty=6 WHERE doctor_id=32;
DELETE FROM appointments WHERE appointment_id>=61101;
COMMIT;

DECLARE v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('T01 success');
  book_appointment(1555,32,DATE '2026-06-10',21,v_id);
  DBMS_OUTPUT.PUT_LINE('New appointment id='||v_id);
END;
/
COMMIT;

DECLARE v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('T02 duplicate rejection');
  book_appointment(1555,32,DATE '2026-06-10',22,v_id);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

DECLARE v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('T03 invalid doctor rejection');
  book_appointment(1555,999,DATE '2026-06-11',22,v_id);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

SELECT appointment_id,patient_id,doctor_id,visit_date,fee,status
FROM appointments WHERE appointment_id>=61101 ORDER BY appointment_id;

DECLARE v_id NUMBER;
BEGIN
  SELECT MIN(appointment_id) INTO v_id
  FROM appointments WHERE appointment_id>=61101;
  DBMS_OUTPUT.PUT_LINE('T04 reverse success');
  reverse_appointment(v_id);
END;
/
COMMIT;

DECLARE v_id NUMBER;
BEGIN
  SELECT MIN(appointment_id) INTO v_id
  FROM appointments WHERE appointment_id>=61101;
  DBMS_OUTPUT.PUT_LINE('T05 reverse twice rejection');
  reverse_appointment(v_id);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
ROLLBACK;

DECLARE v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('T06 Rule 2 follow-up 50 percent');
  book_appointment(1554,32,DATE '2026-07-01',31,v_id);
  book_appointment(1554,32,DATE '2026-07-05',32,v_id);
END;
/
COMMIT;

SELECT patient_id,visit_date,fee,appointment_type,status
FROM appointments
WHERE patient_id=1554 AND visit_date>=DATE '2026-07-01'
ORDER BY visit_date;

INSERT INTO opd_entry_view(patient_name,doctor_name,visit_date,slot_no,status,appointment_type)
SELECT patient_name,(SELECT doctor_name FROM doctors WHERE doctor_id=32),
       DATE '2026-08-01',41,'ACTIVE','NEW'
FROM opd_patients
WHERE patient_id=1553;

SELECT * FROM opd_entry_view
WHERE visit_date=DATE '2026-08-01';
COMMIT;

BEGIN
  DBMS_OUTPUT.PUT_LINE('T09 cursor report');
  print_month_report(4);
END;
/

SELECT COUNT(*) FROM appointments WHERE EXTRACT(MONTH FROM visit_date)=4;
BEGIN DBMS_OUTPUT.PUT_LINE('T10 month-end'); month_end_april; END;
/
SELECT COUNT(*) FROM appointments WHERE EXTRACT(MONTH FROM visit_date)=4;

SELECT txn_value(MIN(appointment_id)) AS transaction_value
FROM appointments WHERE appointment_id>=61101;

BEGIN
  DBMS_OUTPUT.PUT_LINE('T11 direct INSERT Rule 2 rejection');
  INSERT INTO appointments(
    appointment_id,patient_id,doctor_id,visit_date,slot_no,fee,status,appointment_type
  ) VALUES (
    appointment_seq.NEXTVAL,1554,32,DATE '2026-07-03',55,632,'ACTIVE','NEW'
  );
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
ROLLBACK;

DECLARE v_id NUMBER;
BEGIN
  DBMS_OUTPUT.PUT_LINE('T12 no stock rejection');
  UPDATE doctors SET available_qty=0 WHERE doctor_id=32;
  COMMIT;
  book_appointment(1555,32,DATE '2026-12-01',61,v_id);
EXCEPTION WHEN OTHERS THEN DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/
ROLLBACK;
UPDATE doctors SET available_qty=6 WHERE doctor_id=32;
COMMIT;

SELECT * FROM item_audit ORDER BY audit_id DESC FETCH FIRST 20 ROWS ONLY;

SELECT object_name,object_type,status
FROM user_objects
WHERE object_type IN ('FUNCTION','PROCEDURE','TRIGGER','VIEW','SEQUENCE')
ORDER BY object_type,object_name;
