/*==================================================================
XP - Finding Pains
==================================================================*/
/*Creating an empty XP dataset with proc sql*/
proc sql;
	create table empty_xp 
	(studyid char(15) label='Study Identifier', domain char(2) 
		label='Domain Abbreviation', usubjid char(25) 
		label='Unique Subject Identifier', xpseq int label='Sequence Number', 
		xptestcd char(8) label='Pain Test Short Name', xptest char(40) 
		label='Pain Test Name', xporres char(200) 
		label='Result or Finding in Original Units', xpstresc char(200) 
		label='Character Result/Finding in Std Format', xpstresn int 
		label='Numeric Result/Finding in Std Format', epoch char(40) label='Epoch', 
		visitnum int label='Visit Number', visit char(40) label='Visit Name', xpblfl 
		char(2) label='Baseline Flag', xpdtc char(16) 
		label='Date/Time of Collection', xpdy int label='Study Day of Collection');
quit;

/* creating custom formats */
proc format;
	value pain 0='None' 1='Mild' 2='Moderate' 3='Severe';
	value visit 0='Baseline' 1='Month 3' 2='Month 6';
run;

/* creating temporary dataset for siteid usubjid visit xpblfl variables or can copy code from DM_tabulation */
data pain(drop=randomizedt month3dt month6dt painbase pain3mo pain6mo);
	set ct_rawdt.pain;
	length siteid $7 usubjid $25 visit $40 xpblfl $2;

/*copying the logic from the DM domain for the identifier variables*/
	if subject >=700 then
		siteid='700';
	else if subject >=600 then
		siteid='600';
	else if subject >=500 then
		siteid='500';
	else if subject >=400 then
		siteid='400';
	else if subject >=300 then
		siteid='300';
	else if subject >=200 then
		siteid='200';
	else if subject >=100 then
		siteid='100';
	else
		siteid='NA';
	studyid='XYZ123';
	usubjid=cats(studyid, siteid, put(subject, 3.));

/*Defining the arrays*/
	array dates[3] randomizedt month3dt month6dt;
	array score[3] painbase pain3mo pain6mo;

/*Processing the arrays using a DO loop*/
	do i=1 to 3;
		visitnum=i-1;
		visit=put(visitnum, visit.);

		if visitnum=0 then
			xpblfl='Y';
		else
			xpblfl='';

/*accounting for the missing dates and pain scores*/
		if ^missing(dates[i]) and ^missing(score[i]) then
			do;
				_xporres=score[i];
				_xpstresc=put(_xporres, pain.);
				_xpstresn=_xporres;
				_xpdtc=put(dates[i], yymmdd10.);
				output;
			end;
	end;
run;

/* merging the dataset using proc sql */
proc sql;
	create table pain_dm as select p.*, d.rfstdtc from work.pain as p left join 
		sdtm_ds.dm as d on p.usubjid=d.usubjid;
quit;

proc sort data=pain_dm;
	by usubjid _xpdtc;
run;

/* creating final XP domain */
data xp(keep=STUDYID DOMAIN USUBJID XPSEQ XPTESTCD XPTEST XPORRES XPSTRESC 
		XPSTRESN EPOCH VISITNUM VISIT XPBLFL XPDTC XPDY);
	set empty_xp pain_dm;
	by USUBJID;

	/*STUDYID */
	DOMAIN='XP';

	/*USUBJID */
	if first.USUBJID then
		XPSEQ=.;
	XPSEQ+1;
	XPTESTCD='XPAIN';
	XPTEST='Pain Score';
	XPORRES=put(_xporres, 1.);
	XPSTRESC=_xpstresc;
	XPSTRESN=_xpstresn;
	XPDTC=_xpdtc;

	/* EPOCH XPDY */
	if input(XPDTC, yymmdd10.) < input(rfstdtc, yymmdd10.) then
		do;
			EPOCH='SCREENING';
			XPDY=input(XPDTC, yymmdd10.) - input(rfstdtc, yymmdd10.);
		end;
	else if input(XPDTC, yymmdd10.) >=input(rfstdtc, yymmdd10.) then
		do;
			EPOCH='TREATMENT';
			XPDY=input(XPDTC, yymmdd10.) - input(rfstdtc, yymmdd10.) +

1;
		end;
	else
		do;
			EPOCH='';
			XPDY=.;
		end;

	/*VISITNUM */
	/*VISIT */
	/*XPBLFL */
run;

proc sort data=xp out=sdtm_ds.xp;
	by studyid usubjid xptestcd xpdtc;
run;