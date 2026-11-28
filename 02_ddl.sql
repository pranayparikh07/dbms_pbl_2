SET SQLPROMPT "_USER> "
SET TIMING ON
SET SERVEROUTPUT ON
ALTER SESSION SET NLS_DATE_FORMAT='DD-MON-YYYY';
ALTER SESSION SET NLS_TIMESTAMP_FORMAT='DD-MON-YYYY HH24:MI:SS';

DROP TABLE appointment_medicines CASCADE CONSTRAINTS;
DROP TABLE appointments CASCADE CONSTRAINTS;
DROP TABLE item_audit CASCADE CONSTRAINTS;
DROP TABLE doctors CASCADE CONSTRAINTS;
DROP TABLE opd_patients CASCADE CONSTRAINTS;
DROP SEQUENCE appointment_seq;

CREATE TABLE opd_patients (
  patient_id   NUMBER CONSTRAINT pk_opd_patients PRIMARY KEY,
  patient_name VARCHAR2(100) CONSTRAINT nn_patient_name NOT NULL,
  phone        VARCHAR2(15) CONSTRAINT nn_patient_phone NOT NULL,
  age          NUMBER CONSTRAINT ck_patient_age CHECK (age BETWEEN 1 AND 110),
  CONSTRAINT uq_patient_phone UNIQUE (phone)
);

CREATE TABLE doctors (
  doctor_id        NUMBER CONSTRAINT pk_doctors PRIMARY KEY,
  doctor_name      VARCHAR2(100) CONSTRAINT nn_doctor_name NOT NULL,
  specialization   VARCHAR2(60) CONSTRAINT nn_specialization NOT NULL,
  opd_room         VARCHAR2(20) CONSTRAINT nn_opd_room NOT NULL,
  fee              NUMBER(10,2) CONSTRAINT nn_doctor_fee NOT NULL,
  available_qty    NUMBER DEFAULT 6 CONSTRAINT nn_doctor_available NOT NULL,
  CONSTRAINT ck_doctor_fee CHECK (fee >= 0),
  CONSTRAINT ck_doctor_available CHECK (available_qty >= 0),
  CONSTRAINT uq_doctor_room UNIQUE (opd_room)
);

CREATE TABLE appointments (
  appointment_id   NUMBER CONSTRAINT pk_appointments PRIMARY KEY,
  patient_id       NUMBER CONSTRAINT nn_appointment_patient NOT NULL,
  doctor_id        NUMBER CONSTRAINT nn_appointment_doctor NOT NULL,
  visit_date       DATE CONSTRAINT nn_visit_date NOT NULL,
  slot_no          NUMBER CONSTRAINT nn_slot_no NOT NULL,
  fee              NUMBER(10,2) CONSTRAINT nn_appointment_fee NOT NULL,
  diagnosis        VARCHAR2(200),
  status           VARCHAR2(10) DEFAULT 'ACTIVE'
                   CONSTRAINT nn_appointment_status NOT NULL,
  appointment_type VARCHAR2(10) DEFAULT 'NEW'
                   CONSTRAINT nn_appointment_type NOT NULL,
  CONSTRAINT fk_appointment_patient FOREIGN KEY (patient_id)
    REFERENCES opd_patients(patient_id) ON DELETE CASCADE,
  CONSTRAINT fk_appointment_doctor FOREIGN KEY (doctor_id)
    REFERENCES doctors(doctor_id) ON DELETE CASCADE,
  CONSTRAINT uq_patient_doctor_day UNIQUE (patient_id, doctor_id, visit_date),
  CONSTRAINT ck_slot_no CHECK (slot_no BETWEEN 1 AND 100),
  CONSTRAINT ck_fee CHECK (fee >= 0),
  CONSTRAINT ck_status CHECK (status IN ('ACTIVE','CANCELLED')),
  CONSTRAINT ck_appointment_type CHECK (appointment_type IN ('NEW','FOLLOWUP'))
);

CREATE TABLE appointment_medicines (
  appointment_id NUMBER CONSTRAINT nn_appt_medicine_appt NOT NULL,
  medicine_name  VARCHAR2(100) CONSTRAINT nn_medicine_name NOT NULL,
  CONSTRAINT pk_appointment_medicines PRIMARY KEY (appointment_id, medicine_name),
  CONSTRAINT fk_medicine_appointment FOREIGN KEY (appointment_id)
    REFERENCES appointments(appointment_id) ON DELETE CASCADE
);

CREATE TABLE item_audit (
  audit_id       NUMBER GENERATED ALWAYS AS IDENTITY
                 CONSTRAINT pk_item_audit PRIMARY KEY,
  doctor_id      NUMBER,
  operation      VARCHAR2(10) CONSTRAINT nn_audit_operation NOT NULL,
  old_qty        NUMBER,
  new_qty        NUMBER,
  changed_by     VARCHAR2(100) CONSTRAINT nn_audit_user NOT NULL,
  changed_at     TIMESTAMP CONSTRAINT nn_audit_time NOT NULL,
  CONSTRAINT ck_audit_operation CHECK (operation IN ('INSERT','UPDATE','DELETE'))
);

CREATE SEQUENCE appointment_seq START WITH 61101 INCREMENT BY 1 NOCACHE;
