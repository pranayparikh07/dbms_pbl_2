SET SERVEROUTPUT ON
SET TIMING ON

DECLARE
  v_seed CONSTANT VARCHAR2(30) := 'CED2D2611';
  v_patient NUMBER;
  v_doctor NUMBER;
  v_appt NUMBER;
  v_month NUMBER;
  v_day NUMBER;
  v_slot NUMBER;
  v_fee NUMBER;
  v_old_qty NUMBER;
BEGIN
  EXECUTE IMMEDIATE 'ALTER TRIGGER trg_appointment_rule2 DISABLE';
  DBMS_RANDOM.SEED(v_seed);

  DELETE FROM appointment_medicines;
  DELETE FROM appointments;
  DELETE FROM doctors;
  DELETE FROM opd_patients;
  DELETE FROM item_audit;
  COMMIT;

  FOR i IN 1..1555 LOOP
    INSERT INTO opd_patients(patient_id,patient_name,phone,age)
    VALUES (
      i,
      CASE MOD(i-1,12)
        WHEN 0 THEN 'Aarav'
        WHEN 1 THEN 'Pranay'
        WHEN 2 THEN 'Hasti'
        WHEN 3 THEN 'Dhvani'
        WHEN 4 THEN 'Jayti'
        WHEN 5 THEN 'Mansi'
        WHEN 6 THEN 'Shreya'
        WHEN 7 THEN 'Krishaben'
        WHEN 8 THEN 'Tirth'
        WHEN 9 THEN 'Mahim'
        WHEN 10 THEN 'Khushali'
        ELSE 'Sandip'
      END||' '||
      CASE MOD(i*7+TRUNC(i/10),12)
        WHEN 0 THEN 'Shah'
        WHEN 1 THEN 'Patel'
        WHEN 2 THEN 'Parikh'
        WHEN 3 THEN 'Rathod'
        WHEN 4 THEN 'Trivedi'
        WHEN 5 THEN 'Gondaliya'
        WHEN 6 THEN 'Makwana'
        WHEN 7 THEN 'Maru'
        WHEN 8 THEN 'Parmar'
        WHEN 9 THEN 'Vaghela'
        WHEN 10 THEN 'Vyas'
        ELSE 'Bhatt'
      END,
      '9'||LPAD(TO_CHAR(MOD(i*7919,1000000000)),9,'0'),
      TRUNC(DBMS_RANDOM.VALUE(5,91))
    );
  END LOOP;

  FOR i IN 1..100 LOOP
    INSERT INTO doctors(
      doctor_id,doctor_name,specialization,opd_room,fee,available_qty
    ) VALUES (
      i,
      'Dr. '||
      CASE MOD(i*5+TRUNC(i/11),12)
        WHEN 0 THEN 'Shah'
        WHEN 1 THEN 'Patel'
        WHEN 2 THEN 'Parikh'
        WHEN 3 THEN 'Rathod'
        WHEN 4 THEN 'Trivedi'
        WHEN 5 THEN 'Gondaliya'
        WHEN 6 THEN 'Makwana'
        WHEN 7 THEN 'Maru'
        WHEN 8 THEN 'Parmar'
        WHEN 9 THEN 'Vaghela'
        WHEN 10 THEN 'Vyas'
        ELSE 'Bhatt'
      END||' '||i,
      CASE MOD(i*7,6)
        WHEN 0 THEN 'General Medicine'
        WHEN 1 THEN 'Cardiology'
        WHEN 2 THEN 'Orthopedics'
        WHEN 3 THEN 'Dermatology'
        WHEN 4 THEN 'Pediatrics'
        ELSE 'Neurology'
      END,
      'OPD-'||LPAD(i,3,'0'),
      300 + MOD(i*73,501),
      CASE WHEN i=32 THEN 6 ELSE 20+MOD(i*17,31) END
    );
  END LOOP;

  FOR i IN 1..61100 LOOP
    v_patient := 1 + MOD(TRUNC(DBMS_RANDOM.VALUE(0,1555)),1555);
    v_doctor := CASE
                  WHEN MOD(i,10)=0 THEN 32
                  WHEN MOD(i,7)=0 THEN MOD(i*3,100)+1
                  ELSE 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,100)),100)
                END;
    v_month := CASE
                 WHEN MOD(i,13)=0 THEN 4
                 WHEN MOD(i,19)=0 THEN 10
                 ELSE 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,12)),12)
               END;
    v_day := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,28)),28);
    v_slot := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,100)),100);
    v_fee := 300+MOD(v_doctor*73,501);

    BEGIN
      INSERT INTO appointments(
        appointment_id,patient_id,doctor_id,visit_date,slot_no,
        fee,diagnosis,status,appointment_type
      ) VALUES (
        i,v_patient,v_doctor,
        TO_DATE(v_day||'-'||v_month||'-2025','DD-MM-YYYY'),
        v_slot,v_fee,
        CASE MOD(i,5)
          WHEN 0 THEN 'Routine checkup'
          WHEN 1 THEN 'Follow-up review'
          WHEN 2 THEN 'Pain and fever'
          WHEN 3 THEN 'Blood pressure review'
          ELSE 'Consultation'
        END,
        CASE WHEN MOD(i,41)=0 THEN 'CANCELLED' ELSE 'ACTIVE' END,
        CASE WHEN MOD(i,3)=0 THEN 'FOLLOWUP' ELSE 'NEW' END
      );
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN NULL;
    END;
  END LOOP;

  <<fill_exact_count>>
  LOOP
    SELECT COUNT(*) INTO v_appt FROM appointments;
    EXIT WHEN v_appt>=61100;
    v_patient := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,1555)),1555);
    v_doctor := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,100)),100);
    v_month := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,12)),12);
    v_day := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,28)),28);
    v_slot := 1+MOD(TRUNC(DBMS_RANDOM.VALUE(0,100)),100);
    v_fee := 300+MOD(v_doctor*73,501);
    BEGIN
      SELECT NVL(MAX(appointment_id),0)+1 INTO v_appt FROM appointments;
      INSERT INTO appointments(
        appointment_id,patient_id,doctor_id,visit_date,slot_no,
        fee,diagnosis,status,appointment_type
      ) VALUES (
        v_appt,v_patient,v_doctor,
        TO_DATE(v_day||'-'||v_month||'-2025','DD-MM-YYYY'),
        v_slot,v_fee,'Fill for exact 61100 rows','ACTIVE','NEW'
      );
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN NULL;
    END;
  END LOOP fill_exact_count;

  FOR i IN 1..30000 LOOP
    BEGIN
      SELECT appointment_id
      INTO v_appt
      FROM appointments
      WHERE appointment_id >= 1+MOD(i*7919,61100)
        AND ROWNUM = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        SELECT MIN(appointment_id) INTO v_appt FROM appointments;
    END;
    IF v_appt IS NOT NULL THEN
    BEGIN
      INSERT INTO appointment_medicines(appointment_id,medicine_name)
      VALUES(v_appt,
        CASE MOD(i,6)
          WHEN 0 THEN 'Paracetamol'
          WHEN 1 THEN 'Amoxicillin'
          WHEN 2 THEN 'Cetirizine'
          WHEN 3 THEN 'Omeprazole'
          WHEN 4 THEN 'Amlodipine'
          ELSE 'Vitamin D'
        END);
    EXCEPTION
      WHEN DUP_VAL_ON_INDEX THEN NULL;
    END;
    END IF;
  END LOOP;

  COMMIT;
  EXECUTE IMMEDIATE 'ALTER TRIGGER trg_appointment_rule2 ENABLE';
  DBMS_OUTPUT.PUT_LINE('Generator complete');
END;
/
