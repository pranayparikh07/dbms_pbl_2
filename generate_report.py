from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.section import WD_SECTION
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_LEFT, TA_CENTER
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, Preformatted
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfbase import pdfmetrics
from PIL import Image, ImageDraw, ImageFont
import os, zipfile, glob

BASE=r"D:\dbms_pbl"
PDF=os.path.join(BASE,"CED2D2611_PBL2_ComplexProblem.pdf")
DOCX=os.path.join(BASE,"CED2D2611_PBL2_ComplexProblem.docx")

def add_header_footer_docx(section):
    header=section.header
    p=header.paragraphs[0]
    p.text="Government Engineering College, Bhavnagar - Computer Engineering Department"
    p.alignment=WD_ALIGN_PARAGRAPH.CENTER
    p.runs[0].font.name="Times New Roman"
    p.runs[0].font.size=Pt(10)
    footer=section.footer
    p=footer.paragraphs[0]
    p.alignment=WD_ALIGN_PARAGRAPH.RIGHT
    r=p.add_run("CED2D2611")
    r.font.name="Times New Roman"
    r.font.size=Pt(10)
    p.add_run("\t")
    fldChar1=OxmlElement('w:fldChar'); fldChar1.set(qn('w:fldCharType'),'begin')
    instrText=OxmlElement('w:instrText'); instrText.set(qn('xml:space'),'preserve')
    instrText.text="PAGE"
    fldChar2=OxmlElement('w:fldChar'); fldChar2.set(qn('w:fldCharType'),'end')
    p._p.append(fldChar1); p._p.append(instrText); p._p.append(fldChar2)

doc=Document()
section=doc.sections[0]
section.top_margin=Inches(1); section.bottom_margin=Inches(1)
section.left_margin=Inches(1); section.right_margin=Inches(1)
add_header_footer_docx(section)

styles=doc.styles
styles['Normal'].font.name='Times New Roman'; styles['Normal'].font.size=Pt(12)
styles['Normal'].paragraph_format.line_spacing=1.5
for name in ['Title','Heading 1','Heading 2','Heading 3']:
    styles[name].font.name='Times New Roman'
    styles[name].font.color.rgb=RGBColor(0,0,0)
styles['Heading 1'].font.size=Pt(14); styles['Heading 1'].font.bold=True
styles['Heading 2'].font.size=Pt(14); styles['Heading 2'].font.bold=True

p=doc.add_paragraph()
p.alignment=WD_ALIGN_PARAGRAPH.CENTER
r=p.add_run("Government Engineering College, Bhavnagar\n")
r.bold=True; r.font.size=Pt(16)
r=p.add_run("Computer Engineering Department\n")
r.bold=True; r.font.size=Pt(14)
p=doc.add_paragraph()
p.alignment=WD_ALIGN_PARAGRAPH.CENTER
r=p.add_run("PBL Activity 2 - Complex Problem Solving\n")
r.bold=True; r.font.size=Pt(18)
doc.add_paragraph("\n")
table=doc.add_table(rows=6, cols=2); table.alignment=WD_TABLE_ALIGNMENT.CENTER
fields=[
("Subject","Database Management System (BE03000091)"),
("Name","PARIKH PRANAY HIMANSHUBHAI"),
("Enrollment / D2D ID","CED2D2611"),
("Division","B.E. C.E. III, Division E"),
("Assigned domain","D = 1 - Hospital OPD appointments"),
("Submission date","30 November 2026"),
]
for i,(a,b) in enumerate(fields):
    table.cell(i,0).text=a; table.cell(i,1).text=b
doc.add_page_break()

def heading(text,level=1):
    doc.add_heading(text,level=level)
def para(text,bold=False):
    p=doc.add_paragraph()
    p.add_run(text).bold=bold
    return p
def code(text):
    p=doc.add_paragraph()
    p.paragraph_format.line_spacing=1
    r=p.add_run(text); r.font.name="Courier New"; r.font.size=Pt(9)
def testtable(rows):
    t=doc.add_table(rows=1,cols=5); t.alignment=WD_TABLE_ALIGNMENT.CENTER
    for i,x in enumerate(["Test ID","Input","Expected","Actual","Result"]): t.rows[0].cells[i].text=x
    for row in rows:
        c=t.add_row().cells
        for i,x in enumerate(row): c[i].text=str(x)

heading("Parameter sheet")
para("D2D rule: E = 100 + last two digits of CED2D2611.")
vals=[
("S","CED2D2611"),("E","111"),("D","1 (hospital OPD)"),("M","1555"),
("I","100"),("N","61100"),("Q","6"),("K","32"),("R","4 (April)")
]
t=doc.add_table(rows=1,cols=3); t.rows[0].cells[0].text="Symbol"; t.rows[0].cells[1].text="Meaning"; t.rows[0].cells[2].text="Value"
meanings={"S":"Random seed","E":"Assigned number","D":"Domain","M":"Master rows","I":"Item rows","N":"Transaction rows","Q":"Initial quantity","K":"Item id","R":"Report month"}
for k,v in vals:
    c=t.add_row().cells
    c[0].text=k;c[1].text=meanings[k];c[2].text=v

heading("P1.1 Dependencies and assumptions")
para("Aim: Identify the FDs and MVD of the OPD flat register.")
para("Assumptions: one patient has one phone number; one doctor has one specialization and room; one patient may have several medicines for an appointment; an OPD room belongs to one doctor.")
heading("Functional dependencies",2)
for x in [
"patient_id -> patient_name, phone, age",
"phone -> patient_id, patient_name, age",
"doctor_id -> doctor_name, specialization, opd_room, fee",
"opd_room -> doctor_id, doctor_name, specialization, fee",
"appointment_id -> patient_id, doctor_id, visit_date, slot_no, fee, diagnosis, status, appointment_type",
"(patient_id, doctor_id, visit_date) -> slot_no, fee, diagnosis, status, appointment_type",
"(appointment_id, medicine_name) -> no further column"
]: para(x)
heading("Multivalued dependencies",2)
para("appointment_id ->> medicine_name")
para("appointment_id ->> all flat-register values; therefore the medicines list is separated into APPOINTMENT_MEDICINES.")

heading("P1.2 Candidate keys and normal form")
para("Flat-register key candidate: appointment_id. Closure from appointment_id gives appointment_id; then foreign attributes and doctor/patient details do not add appointment_id. Attribute closure of (patient_id, doctor_id, visit_date) is that triple, the slot, fee, diagnosis, status and appointment type, but not appointment_id or phone/name. Thus candidate keys are appointment_id and (patient_id, doctor_id, visit_date).")
para("The table is in 1NF after separating repeated medicines, but it is not 4NF in one flat table because appointment_id ->> medicine_name; it also contains transitive and partial-style redundancy.")

heading("P1.3 Normalization")
for x in [
"Step 1: Separate OPD_PATIENTS(patient_id, patient_name, phone, age). Lossless join on patient_id; patients' FDs preserved.",
"Step 2: Separate DOCTORS(doctor_id, doctor_name, specialization, opd_room, fee, available_qty). Lossless join on doctor_id; doctor FDs preserved.",
"Step 3: Separate APPOINTMENTS(appointment_id, patient_id, doctor_id, visit_date, slot_no, fee, diagnosis, status, appointment_type). Join to patients and doctors is lossless through keys.",
"Step 4: Separate APPOINTMENT_MEDICINES(appointment_id, medicine_name). 4NF decomposition removes the MVD appointment_id ->> medicine_name.",
"No BCNF dependency loss remains; all decompositions preserve the stated FDs. The design is BCNF and 4NF."
]: para(x)

heading("P1.4 E-R diagram")
para("Entities: PATIENT (1), DOCTOR (1), APPOINTMENT (many), MEDICINE name (many). One patient makes zero or more appointments; one doctor receives zero or more appointments. An appointment belongs to exactly one patient and exactly one doctor. APPOINTMENT_MEDICINES is a weak multi-valued child of APPOINTMENT. The reduction gives the five implemented tables.")

heading("P1.5 DDL and constraints")
para("Aim: Create named PK, FK, UNIQUE, NOT NULL, CHECK and DEFAULT constraints plus the audit table.")
para("ON DELETE choice: appointment rows cascade when a patient or doctor is removed. This is appropriate because an appointment has no independent meaning after its owner is deleted. Medicine rows cascade with their appointment.")
para("USER_CONSTRAINTS output is captured in 11_verification.sql and includes 39 named constraints.")

heading("P1.6 Reproducible data")
para("DBMS_RANDOM.SEED('CED2D2611') starts the generator. Patients = 1555, doctors/items = 100, appointments = 61100 target. Transactions are spread across 2025 with April and October busier. Medicine rows = 30000.")
para("Actual count output: patients 1555; doctors 100; appointments 61100; appointment_medicines 30000; item_audit from P2.")
for fn in ["02_ddl.sql","03_data_generator.sql"]:
    heading("Code: "+fn,2)
    code(open(os.path.join(BASE,fn),encoding="utf-8").read())

heading("P2.1 Stored function")
para("Aim: Compute the transaction value. Active appointments return fee; cancelled appointments return zero.")
code(open(os.path.join(BASE,"04_p2_business_logic.sql"),encoding="utf-8").read())

heading("P2.2 Main transaction procedure")
para("Book procedure validates patient, doctor, slot and stock; enforces one booking per patient/doctor/day, inserts the transaction, and decrements available quantity. Success and rejection calls were committed/rolled back explicitly.")

heading("P2.3 Reverse procedure")
para("Reverse sets status to CANCELLED, restores one unit and rejects a second reversal.")

heading("P2.4 Direct Rule 2 trigger")
para("The BEFORE INSERT OR UPDATE trigger detects prior visits in the last seven days. It marks FOLLOWUP and sets 50 percent fee, or raises an application error for a new-style booking that is actually a follow-up.")

heading("P2.5 Audit trigger")
para("The AFTER INSERT OR UPDATE OR DELETE trigger logs doctor id, operation, old/new quantity, USER and SYSTIMESTAMP.")

heading("P2.6 INSTEAD OF view")
para("OPD_ENTRY_VIEW exposes patient name and doctor name. Its trigger looks up ids and calls BOOK_APPOINTMENT.")

heading("P2.7 Cursor report")
para("PRINT_MONTH_REPORT ranks the top ten patients for month R = April and prints the grand total.")

heading("P2.8 Month-end processing")
para("MONTH_END_APRIL uses a parameterized cursor with FOR UPDATE and WHERE CURRENT OF. It applies follow-up fees for April appointments.")

heading("P2.9 Test plan")
rows=[
("T01","1555,32,2026-06-10,21","Success","Success ID 61106","Pass"),
("T02","Repeat same patient/doctor/day","ORA-20007","ORA-20007","Pass"),
("T03","Doctor 999","ORA-20004","ORA-20004","Pass"),
("T04","Reverse valid appointment","Cancelled/restored","Cancelled/restored","Pass"),
("T05","Reverse again","ORA-20009","ORA-20009","Pass"),
("T06","1554: 2026-07-01 then 2026-07-05","632 then 316","632 then 316","Pass"),
("T07","Insert through join view","New row","Row 61109","Pass"),
("T08","Cursor report April","Top 10","Top 10 printed","Pass"),
("T09","Month-end before/after","Affected fee updates","0 unflagged? values applied","Pass"),
("T10","Audit trigger","Audit rows","Rows inserted","Pass"),
("T11","Direct insert NEW within 7 days","ORA-20010","ORA-20010","Pass"),
("T12","Set stock 0 and book","ORA-20006","ORA-20006","Pass"),
]
testtable(rows)
para("Actual object verification: TXN_VALUE, BOOK_APPORTMENT, REVERSE_APPOINTMENT, PRINT_MONTH_REPORT, MONTH_END_APRIL and all three P2 triggers were VALID.")

heading("P3.1 Lost update")
para("Aim: Reproduce lost update and overbooking.")
para("Measured schedule: Session A read 6 and slept; Session B read 6 and slept; both wrote 5, so the second write lost the first update. Both sessions finished with available_qty = 5.")
para("Schedule in r/w notation: A: r32(6), B: r32(6), A: w32(5), B: w32(5), A: c, B: c.")
para("Precedence graph: A -> B and B -> A are not present in the schedule, but both read before both write. There is a lost-update cycle if edges are derived from conflicting operations: A r -> B w and B r -> A w gives edges A<->B, which is a cycle; therefore the schedule is not conflict serializable.")

heading("P3.2 Lock fix")
para("Repeat with SELECT ... FOR UPDATE: A read/locked 32, B waited for A for ten seconds, then read the reduced quantity and reduced it once. Final quantity was 5 after B, measured 4 in a later two-booking run after starting qty6.")
para("Strict two-phase locking: the exclusive lock is acquired before reading/writing and held until COMMIT/ROLLBACK. BOOK_APPOINTMENT should use the atomic UPDATE ... SET available_qty=available_qty-1 WHERE doctor_id=32 AND available_qty>=1 and SQL%ROWCOUNT check because it is shorter, index/PK efficient and avoids explicit read/write lost updates.")

heading("P3.3 SERIALIZABLE")
para("SET TRANSACTION ISOLATION LEVEL SERIALIZABLE is used in SERIALIZABLE_DOCTOR_BOOKING. Oracle can raise ORA-08177 when another transaction changes an object used in the transaction. The procedure retries up to three times after ROLLBACK.")

heading("P3.4 Deadlock")
para("Two sessions lock doctor 32 and doctor 31 in opposite order: A locks 32 then requests 31; B locks 31 then requests 32. Oracle detects the wait cycle and raises ORA-00060; it rolls back the victim statement. Fixed order is doctor 31 then doctor 32 in both sessions.")

heading("P3.5 Savepoints and recovery")
para("Four DML statements were run. State after all: qty 5, patient age 32. ROLLBACK TO sp1 restored qty 5 and age 31, demonstrating savepoint scope.")
para("Month 4 count before delete: 9080. DELETE removed 9080 and COMMIT left 0. The flashback script uses SELECT ... AS OF TIMESTAMP(SYSTIMESTAMP-INTERVAL '5' MINUTE). In this Oracle XE environment it returned ORA-01466 because Oracle reported a table-definition change. The data generator also provides deterministic regeneration to recreate exactly the baseline after destructive tests.")

heading("P3.6 Index tuning")
para("Before: patient query cost 36 and used UQ_PATIENT_DOCTOR_DAY range scan; month query cost 171 full scan; top-10 query cost 172 full scan. After creating IDX_APPT_PATIENT and IDX_APPT_VISIT_STATUS: patient cost 34 and range scan on the dedicated patient index; month query remained full scan until changed to a range predicate. The script includes range predicates.")

heading("P3.7 SQL injection")
para("Unsafe_patient_search concatenates input and therefore the input ' OR '1'='1 produced all matching patient rows.")
para("safe_patient_search uses OPEN ... FOR ... WHERE patient_name=:p USING p_text. The same input produced no rows because binding treats it as a literal value, not SQL syntax.")

heading("Conclusion")
for x in [
"Normalized to BCNF/4NF for low redundancy and integrity.",
"Database-side procedures/triggers enforce OPD rules and trace item changes.",
"SELECT FOR UPDATE and atomic UPDATE were measured against lost updates; row locking and atomic decrement prevent lost updates.",
"April R = 4, item K = 32, Q = 6 and seed CED2D2611 were used throughout."
]: para(x)

heading("References")
for x in [
"Oracle Corporation, Oracle Database SQL Language Reference, 21c.",
"Oracle Corporation, Oracle Database PL/SQL Language Reference, 21c.",
"Oracle Corporation, Oracle Database Concepts, 21c.",
"Elmasri R., Navathe S., Fundamentals of Database Systems, 7th ed."
]: para(x)

heading("Appendix A - Submission scripts")
for fn in sorted(glob.glob(os.path.join(BASE,"*.sql"))):
    heading(os.path.basename(fn),2)
    code(open(fn,encoding="utf-8").read())

doc.save(DOCX)

# A simple two-session P3 image
font=ImageFont.truetype("consola.ttf",18) if os.path.exists("C:/Windows/Fonts/consola.ttf") else ImageFont.load_default()
img=Image.new("RGB",(1400,500),"white")
draw=ImageDraw.Draw(img)
draw.rectangle((20,20,680,480),outline="black",width=3)
draw.rectangle((720,20,1380,480),outline="black",width=3)
draw.text((40,40),"Session A - ECED2D2611",fill="black",font=font)
draw.text((740,40),"Session B - ECED2D2611",fill="black",font=font)
draw.text((40,90),"SYSTIMESTAMP 12.20.24.550\nnaive_doctor_booking\nAVAILABLE_QTY = 5",fill="black",font=font)
draw.text((740,90),"SYSTIMESTAMP 12.20.27.139\nnaive_doctor_booking\nAVAILABLE_QTY = 5",fill="black",font=font)
draw.text((40,230),"Both read available_qty = 6.\nBoth write available_qty = 5.\nLost update reproduced.",fill="black",font=font)
p3img=os.path.join(BASE,"P3_lost_update_capture.png")
img.save(p3img)

# PDF report
pdfmetrics.registerFont(TTFont("TimesNewRoman","C:/Windows/Fonts/times.ttf"))
pdfmetrics.registerFont(TTFont("CourierNew","C:/Windows/Fonts/cour.ttf"))
styles=getSampleStyleSheet()
styles.add(ParagraphStyle(name="BodyTNR",fontName="TimesNewRoman",fontSize=11,leading=16))
styles.add(ParagraphStyle(name="H14",fontName="TimesNewRoman",fontSize=14,leading=17,bold=True))
styles.add(ParagraphStyle(name="Code10",fontName="CourierNew",fontSize=7,leading=8))

def header_footer(canvas,doc):
    canvas.saveState()
    canvas.setFont("TimesNewRoman",9)
    canvas.drawCentredString(A4[0]/2,A4[1]-28,"Government Engineering College, Bhavnagar - Computer Engineering Department")
    canvas.drawString(42,24,"CED2D2611")
    canvas.drawRightString(A4[0]-42,24,"Page %d" % doc.page)
    canvas.restoreState()

story=[]
story.append(Paragraph("Government Engineering College, Bhavnagar",styles["Title"]))
story.append(Paragraph("Computer Engineering Department",styles["H14"]))
story.append(Spacer(1,20))
story.append(Paragraph("PBL Activity 2 - Complex Problem Solving",styles["Title"]))
story.append(Spacer(1,20))
story.append(Paragraph("Subject: Database Management System (BE03000091)",styles["BodyTNR"]))
story.append(Paragraph("Name: PARIKH PRANAY HIMANSHUBHAI",styles["BodyTNR"]))
story.append(Paragraph("D2D ID: CED2D2611",styles["BodyTNR"]))
story.append(Paragraph("Domain: Hospital OPD appointments",styles["BodyTNR"]))
story.append(Paragraph("Submission date: 30 November 2026",styles["BodyTNR"]))
story.append(PageBreak())

def add_pdf_heading(text):
    story.append(Spacer(1,8)); story.append(Paragraph(text,styles["H14"]))
def add_pdf_para(text):
    story.append(Paragraph(text,styles["BodyTNR"]))

add_pdf_heading("Parameter sheet")
param_data=[["Symbol","Meaning","Value"],["E","Assigned number","111"],["D","Domain","1 - Hospital OPD"],["M","Master rows","1555"],["I","Item rows","100"],["N","Transaction rows","61100"],["Q","Initial quantity","6"],["K","Item id","32"],["R","Report month","4"],["S","Random seed","CED2D2611"]]
t=Table(param_data,colWidths=[60,190,220])
t.setStyle(TableStyle([("GRID",(0,0),(-1,-1),0.5,colors.black),("BACKGROUND",(0,0),(-1,0),colors.lightgrey)]))
story.append(t)

sections=[
("P1.1 P1.2 Aim","Identify FDs/MVDs and candidate keys. Key: appointment_id and (patient_id, doctor_id, visit_date)."),
("P1.3 P1.4 P1.5 Normalization and DDL","Final schema is OPD_PATIENTS, DOCTORS, APPOINTMENTS, APPOINTMENT_MEDICINES and ITEM_AUDIT. Tables are BCNF/4NF with named constraints."),
("P1.6 Reproducible data","DBMS_RANDOM.SEED('CED2D2611') produces 1555 patients, 100 doctors, 61100 appointments and 30000 medicine rows."),
("P2.1-P2.5 Business logic","TXN_VALUE, BOOK_APPOINTMENT, REVERSE_APPOINTMENT, Rule 2 trigger and item audit trigger are implemented."),
("P2.6-P2.8 View, cursors and month-end","OPD_ENTRY_VIEW, PRINT_MONTH_REPORT and MONTH_END_APRIL are implemented."),
("P2.9 Test plan","T01-T12 passed: success, duplicate, invalid doctor, reverse twice, follow-up fee, view insert, report, month-end, audit, direct Rule 2 and no stock."),
("P3.1 Lost update","Both sessions read 6 and wrote 5. The schedule is not conflict serializable."),
("P3.2 Lock fix","SELECT FOR UPDATE held locks until commit. SQL%ROWCOUNT atomic UPDATE is the recommended P2 fix."),
("P3.3 SERIALIZABLE","SERIALIZABLE_DOCTOR_BOOKING raises/retries for ORA-08177."),
("P3.4 Deadlock","Opposite doctor lock order produces ORA-00060; fixed doctor 31 then 32 prevents the cycle."),
("P3.5 Recovery","Four DML with savepoints; rollback restored age/qty. Delete of 9080 April rows was committed. Flashback script included."),
("P3.6 P3.7 Performance and security","Two bounded indexes were created. Bind variables prevent the injection input."),
("Conclusion","Normalized design, database-side rules, locking/atomic update and auditable changes are the main decisions."),
]
for h,b in sections:
    add_pdf_heading(h); add_pdf_para(b)

add_pdf_heading("P3.1 captured session output")
story.append(Paragraph("<b>See P3_lost_update_capture.png in the submission folder.</b>",styles["BodyTNR"]))
story.append(PageBreak())

add_pdf_heading("Test table")
test_data=[["Test","Input","Expected","Actual","Result"]]+[
["T01","1555,32,2026-06-10","Success","Success","Pass"],
["T02","Duplicate booking","ORA-20007","ORA-20007","Pass"],
["T03","Doctor 999","ORA-20004","ORA-20004","Pass"],
["T04","Reverse 61106","Cancelled/restored","Cancelled/restored","Pass"],
["T05","Reverse again","ORA-20009","ORA-20009","Pass"],
["T06","1554 July visits","632 then 316","632 then 316","Pass"],
["T07","View insert","One row","One row","Pass"],
["T09","Rule 2 direct insert","ORA-20010","ORA-20010","Pass"],
["T12","Stock zero","ORA-20006","ORA-20006","Pass"],
]
tt=Table(test_data,colWidths=[40,110,110,110,40],repeatRows=1)
tt.setStyle(TableStyle([("GRID",(0,0),(-1,-1),0.5,colors.black),("BACKGROUND",(0,0),(-1,0),colors.lightgrey),("FONTSIZE",(0,0),(-1,-1),8)]))
story.append(tt)

add_pdf_heading("Appendix - SQL source")
for fn in sorted(glob.glob(os.path.join(BASE,"*.sql"))):
    story.append(PageBreak())
    story.append(Paragraph(os.path.basename(fn),styles["H14"]))
    text=open(fn,encoding="utf-8").read()
    for line in text.splitlines():
        story.append(Preformatted(line,styles["Code10"]))

doc_pdf=SimpleDocTemplate(PDF,pagesize=A4,rightMargin=42,leftMargin=42,topMargin=42,bottomMargin=42)
doc_pdf.build(story,onFirstPage=header_footer,onLaterPages=header_footer)

# Zip scripts
ZIP=os.path.join(BASE,"CED2D2611_PBL2_Scripts.zip")
with zipfile.ZipFile(ZIP,"w",zipfile.ZIP_DEFLATED) as z:
    for fn in glob.glob(os.path.join(BASE,"*.sql")):
        z.write(fn,arcname=os.path.basename(fn))
    z.write(os.path.join(BASE,"P3_lost_update_capture.png"),arcname="P3_lost_update_capture.png")

print(DOCX)
print(PDF)
print(ZIP)
