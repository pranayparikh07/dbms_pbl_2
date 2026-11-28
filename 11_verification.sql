SET SQLPROMPT "ECED2D2611> "
SET TIMING ON
SET SERVEROUTPUT ON

SELECT 'patients' table_name,COUNT(*) row_count FROM opd_patients
UNION ALL SELECT 'doctors',COUNT(*) FROM doctors
UNION ALL SELECT 'appointments',COUNT(*) FROM appointments
UNION ALL SELECT 'appointment_medicines',COUNT(*) FROM appointment_medicines
UNION ALL SELECT 'item_audit',COUNT(*) FROM item_audit;

SELECT * FROM opd_patients FETCH FIRST 5 ROWS ONLY;
SELECT * FROM doctors FETCH FIRST 5 ROWS ONLY;
SELECT * FROM appointments FETCH FIRST 5 ROWS ONLY;
SELECT * FROM appointment_medicines FETCH FIRST 5 ROWS ONLY;
SELECT * FROM item_audit FETCH FIRST 5 ROWS ONLY;

SELECT table_name,constraint_name,constraint_type,search_condition
FROM user_constraints
WHERE table_name IN (
  'OPD_PATIENTS','DOCTORS','APPOINTMENTS','APPOINTMENT_MEDICINES','ITEM_AUDIT'
)
ORDER BY table_name,constraint_type,constraint_name;

SELECT object_name,object_type
FROM user_objects
WHERE object_type IN ('FUNCTION','PROCEDURE')
AND object_name IN (
  'TXN_VALUE','BOOK_APPOINTMENT','REVERSE_APPOINTMENT',
  'PRINT_MONTH_REPORT','MONTH_END_APRIL'
);

SELECT trigger_name,status FROM user_triggers
ORDER BY trigger_name;

SELECT object_name,object_type,status
FROM user_objects
WHERE status='INVALID';
