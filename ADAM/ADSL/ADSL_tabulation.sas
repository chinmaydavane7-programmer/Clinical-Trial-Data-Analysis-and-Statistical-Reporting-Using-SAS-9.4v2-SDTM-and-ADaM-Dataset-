/*==================================================================
ADSL - Subject-Level Analysis Dataset
==================================================================*/

libname ADAM_DS v9 "/home/u64544991/ANALGEZIA_HCL/DATASETS/ADAM_DATASET";

/* Create empty ADSL dataset using PROC SQL */
proc sql;
	create table empty_adsl
   (STUDYID char(15) label="Study Identifier", USUBJID char(25) 
		label="Unique Subject Identifier", SUBJID char(7) 
		label="Subject Identifier for the Study", SITEID char(7) 
		label="Study Site Identifier", COUNTRY char(3) label="Country", BRTHDT int 8 
		label="Date of Birth", AGE int 8 label="Age", AGEU char(10) 
		label="Age Units", AGEGR1 char(40) label="Pooled Age Group 1", AGEGR1N int 8 
		label="Pooled Age Group 1 (N)", SEX char(2) label="Sex", RACE char(80) 
		label="Race", RACEOTH char(40) label="Race, Other, Specify", RANDDT int 8 
		label="Date of Randomization", TRTSDT int 8 
		label="Date of First Exposure to Treatment", TRTEDT int 8 
		label="Date of Last Exposure to Treatment", ARM char(40) 
		label="Description of Planned Arm", TRT01P char(40) 
		label="Planned Treatment for Period 01", TRT01A char(40) 
		label="Actual Treatment for Period 01", TRT01PN int 8 
		label="Planned Treatment for Period 01 (N)", TRT01AN int 8 
		label="Actual Treatment for Period 01 (N)", ITTFL char(1) 
		label="Intent-To-Treat Population Flag", SAFFL char(1) 
		label="Safety Population Flag", RESPFL char(1) 
		label="Efficacy Responder Flag", TRTSDTF char(1) 
		label="Date of First Exposure Imput. Flag", TRTEDTF char(1) 
		label="Date of Last Exposure Imput. Flag", RANDFL char(1) 
		label="Randomized Population Flag");
quit;

/* Transpose SUPPDM (QNAM values -> columns: ORACE, RANDDTC)*/
proc transpose data=sdtm_ds.suppdm out=suppdm_trans(drop=_:);
	by usubjid;
	var qval;
	id qnam;
	idlabel qlabel;
run;

/* Transpose XP (visit values -> columns: Baseline, Month 3, Month 6) */
proc transpose data=sdtm_ds.xp out=xp_trans(drop=_:);
	by usubjid;
	var xpstresn;
	id visit;
	idlabel visit;
run;

/* Change from baseline + Efficacy Responder Flag */
data chg_base;
	set xp_trans;

	if ^missing('Month 6'n) and ^missing(Baseline) then
		chg='month 6'n - Baseline;
	else
		chg=.;

	/* Creating the efficacy responder flag */
	if ^missing(chg) and chg <=-2 then
		resp_eff_fl='Y';
	else if missing(chg) then
		resp_eff_fl='';
	else
		resp_eff_fl='N';
run;

/* Combine DM + SUPPDM_TRANS + CHG_BASE */
proc sql;
	create table dm_suppdm_xp as select a.*, b.randdtc, b.orace, c.resp_eff_fl 
		from sdtm_ds.dm as a left join work.suppdm_trans as b on a.usubjid=b.usubjid 
		left join chg_base as c on a.usubjid=c.usubjid;
quit;

/* Create final ADSL (temporary dataset) */
data adsl (keep=STUDYID USUBJID SUBJID SITEID COUNTRY BRTHDT AGE AGEU AGEGR1 
		AGEGR1N SEX RACE RACEOTH RANDDT TRTSDT TRTEDT ARM TRT01P TRT01A TRT01PN 
		TRT01AN ITTFL SAFFL RESPFL TRTSDTF TRTEDTF RANDFL);
	set empty_adsl dm_suppdm_xp;

	/* Commenting out variables that come in from the dm_suppdm_xp dataset */
	/* STUDYID */
	/* USUBJID */
	/* SUBJID  */
	/* SITEID  */
	/* COUNTRY */
	format brthdt RANDDT TRTSDT TRTEDT yymmdd10.;
	BRTHDT=input(brthdtc, yymmdd10.);

	/* AGE  */
	/* AGEU */
	if age<55 then
		do;
			AGEGR1='<55 Years';
			AGEGR1N=1;
		end;
	else
		do;
			AGEGR1='>=55 Years';
			AGEGR1N=2;
		end;

	/* SEX  */
	/* RACE */
	RACEOTH=strip(orace);
	RANDDT=input(randdtc, yymmdd10.);

	/* Treatment start date (impute month/day from RFSTDTC if partial) */
	if length(RFXSTDTC) < 10 then
		do;
			TRTSDT=input(RFSTDTC, yymmdd10.);
			TRTSDTF='M';
		end;
	else
		TRTSDT=input(RFXSTDTC, yymmdd10.);

	/* Treatment end date (impute day from RFPENDTC if partial) */
	if length(RFXENDTC) < 10 then
		do;
			TRTEDT=input(RFPENDTC, yymmdd10.);
			TRTEDTF='D';
		end;
	else
		TRTEDT=input(RFXENDTC, yymmdd10.);

	/* ARM */
	TRT01P=strip(arm);
	TRT01A=strip(arm);

	if strip(arm)='Placebo' then
		do;
			TRT01PN=0;
			TRT01AN=0;
		end;
	else
		do;
			TRT01PN=1;
			TRT01AN=1;
		end;

	if ^missing(RANDDT) then
		ITTFL='Y';
	else
		ITTFL='N';

	if ^missing(TRTSDT) then
		SAFFL='Y';
	else
		SAFFL='N';
	RESPFL=resp_eff_fl;

	if ^missing(RANDDT) then
		RANDFL='Y';
	else
		RANDFL='N';
run;

/* Save to ADaM library create library ADaM first in SAS Studio */
data adam_ds.adsl;
	set adsl;
run;