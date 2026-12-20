/*==================================================================
ADAE - Adverse Events Analysis Dataset
==================================================================*/
/* empty adae_data */
proc sql;
	create table empty_adae

(STUDYID char(15) label="Study Identifier", USUBJID char(25) 
		label="Unique Subject Identifier", SITEID char(7) 
		label="Study Site Identifier", COUNTRY char(3) label="Country", AESEQ int 8 
		label="Sequence Number", AGE int 8 label="Age", AGEGR1N int 8 
		label="Pooled Age Group 1 (N)", AGEGR1 char(40) label="Pooled Age Group 1", 
		SEX char(2) label="Sex", TRTAN int 8 label="Actual Treatment (N)", TRTA 
		char(40) label="Actual Treatment", AETERM char(200) 
		label="Reported Term for the Adverse Event", AEDECOD char(200) 
		label="Dictionary-Derived Term", AEBODSYS char(200) 
		label="Body System or Organ Class", ASTDT int 8 label="Analysis Start Date", 
		AENDT int 8 label="Analysis End Date", ASTDY int 8 
		label="Analysis Start Relative Day", AENDY int 8 
		label="Analysis End Relative Day", AESEV char(40) label="Severity/Intensity", 
		AESEVN int 8 label="Severity/Intensity (N)", AESER char(40) 
		label="Serious Event", AEACN char(40) 
		label="Action Taken with Study Treatment", AEREL char(40) label="Causality", 
		AERELN int 8 label="Causality (N)", CQ01NAM char(200) label="CQ 01 Name", 
		RELGR1 char(15) label="Pooled Causality Group 1", RELGR1N int 8 
		label="Pooled Causality Group 1 (N)", TRTEMFL char(1) 
		label="Treatment Emergent Flag", SAFFL char(1) 
		label="Safety Population Flag");
quit;

/* Create informats for AESEVN and AERELN */
proc format;
	invalue aesevn 'MILD'=1 'MODERATE'=2 'SEVERE'=3;
	invalue aereln 'NOT RELATED'=0 'POSSIBLY RELATED'=1 'PROBABLY RELATED'=2;
run;

/* Combine SDTM AE with ADaM ADSL */
proc sql;
	create table ae_adsl as select a.*, b.siteid, b.country, b.age, b.ageu, 
		b.agegr1n, b.agegr1, b.sex, b.saffl, b.trt01a, b.trt01an, b.trtsdt, b.trtedt 
		from sdtm_ds.ae as a left join adam_ds.adsl as b on a.usubjid=b.usubjid;
quit;

/* Create final ADAE dataset */
data adae (keep=STUDYID USUBJID SITEID COUNTRY AESEQ AGE AGEGR1N AGEGR1 SEX 
		TRTAN TRTA AETERM AEDECOD AEBODSYS ASTDT AENDT ASTDY AENDY AESEV AESEVN AESER 
		AEACN AEREL AERELN CQ01NAM RELGR1 RELGR1N TRTEMFL SAFFL);
	set empty_adae ae_adsl;
	format astdt aendt yymmdd10.;

	/* Commenting out variables that come in from the ae_adsl dataset */
	/* STUDYID */
	/* USUBJID */
	/* SITEID  */
	/* COUNTRY */
	/* AESEQ   */
	/* AGE     */
	/* AGEGR1N */
	/* AGEGR1  */
	/* SEX     */
	TRTAN=TRT01AN;
	TRTA=TRT01A;

	/* AETERM   */
	/* AEDECOD  */
	/* AEBODSYS */
	ASTDT=input(AESTDTC, yymmdd10.);
	AENDT=input(AEENDTC, yymmdd10.);

	/* ASTDY */
	if ^missing(ASTDT) and ASTDT < TRTSDT then
		ASTDY=ASTDT-TRTSDT;
	else if ^missing(ASTDT) then
		ASTDY=ASTDT-TRTSDT+1;
	else
		ASTDY=.;

	/* AENDY */
	if ^missing(AENDT) and AENDT < TRTSDT then
		AENDY=AENDT-TRTSDT;
	else if ^missing(AENDT) then
		AENDY=AENDT-TRTSDT+1;
	else
		AENDY=.;

	/* AESEV */
	AESEVN=input(aesev, aesevn.);

	/* AESER */
	/* AEACN */
	/* AEREL */
	AERELN=input(aerel, aereln.);

/* CQ01NAM */
	if index(AEDECOD, 'PAIN') or index(AEDECOD, 'ACHE') then
		CQ01NAM='PAIN EVENT';
	else
		CQ01NAM='';

/* RELGR1 RELGR1N */
	if AEREL='NOT RELATED' then
		do;
			RELGR1='NOT RELATED';
			RELGR1N=0;
		end;
	else
		do;
			RELGR1='RELATED';
			RELGR1N=1;
		end;

/* TRTEMFL */
	if ASTDT >=TRTSDT and ASTDT <=TRTEDT then
		TRTEMFL='Y';
	else
		TRTEMFL='';

	/* SAFFL */
run;

data adam_ds.adae;
	set adae;
run;