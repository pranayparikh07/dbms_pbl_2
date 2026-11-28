SET SQLPROMPT "_USER> "
SET TIMING ON
SET SERVEROUTPUT ON

UPDATE doctors SET available_qty=6 WHERE doctor_id=32;
COMMIT;

SAVEPOINT sp0;
UPDATE doctors SET available_qty=available_qty-1 WHERE doctor_id=32;
SAVEPOINT sp1;
UPDATE opd_patients SET age=age+1 WHERE patient_id=1555;
SAVEPOINT sp2;
UPDATE appointments SET diagnosis='Savepoint test' WHERE appointment_id=61101;
INSERT INTO opd_patients(patient_id,patient_name,phone,age)
VALUES(999999,'Recovery Test','9000000999',30);
SELECT 'after_four_dml' step, (SELECT available_qty FROM doctors WHERE doctor_id=32) qty,
       (SELECT age FROM opd_patients WHERE patient_id=1555) age
FROM dual;

ROLLBACK TO sp1;
SELECT 'after_rollback_sp1' step, (SELECT available_qty FROM doctors WHERE doctor_id=32) qty,
       (SELECT age FROM opd_patients WHERE patient_id=1555) age
FROM dual;
COMMIT;

DECLARE v_before NUMBER;
BEGIN
  SELECT COUNT(*) INTO v_before FROM appointments
  WHERE EXTRACT(MONTH FROM visit_date)=4;
  DBMS_OUTPUT.PUT_LINE('Month 4 count before delete='||v_before);
END;
/

DELETE FROM appointments
WHERE EXTRACT(MONTH FROM visit_date)=4;
COMMIT;

SELECT COUNT(*) AS after_delete
FROM appointments
WHERE EXTRACT(MONTH FROM visit_date)=4;

SELECT COUNT(*) AS flashback_count
FROM appointments AS OF TIMESTAMP(SYSTIMESTAMP-INTERVAL '5' MINUTE)
WHERE EXTRACT(MONTH FROM visit_date)=4;
