/* mock rows standing in for PD_HCP_Universe_Condensed_2 (one row per NPI_Name) */
data PD_HCP_Universe_Condensed_2;
   length NpiName_unique $80;
   input NpiName_unique $ COMT_TRx_num PD_TRx_num CD_LD_TRx_num;
   Total_TRx = sum(COMT_TRx_num, PD_TRx_num, CD_LD_TRx_num);
   datalines;
1001_AA 12 40 55
1002_BB 0 25 30
1003_CC 7 18 22
1004_DD 30 90 120
1005_EE 3 11 14
1006_FF 0 0 0
1007_GG 18 52 66
1008_HH 5 20 25
1009_II 9 33 41
1010_JJ 22 61 80
1011_KK 1 6 8
1012_LL 14 37 47
1013_MM 0 4 5
1014_NN 26 70 99
1015_OO 8 29 35
1016_PP 2 9 12
1017_QQ 11 31 40
1018_RR 16 44 58
1019_SS 4 15 19
1020_TT 6 23 28
;
run;

%let excel_folder=.;

/* Export_Excel.sas from Macros.zip, unchanged */
/* Macro to export to Excel */
/* dataset_name is the input dataset name that will be exported to Excel*/
/* excel_file_name is the Excel file name of the output Excel file; Optional: default is dataset_name */
/* Sheet_name is the Excel sheet name in the output Excel file; Optional: default is "Sheet1" */

%macro export_excel (dataset_name=, excel_file_name=&dataset_name., sheet_name=Sheet1);

PROC EXPORT DATA= &dataset_name.
            dbms=xlsx  
            OUTFILE= "&excel_folder.\&excel_file_name." 
            REPLACE;
     SHEET="&sheet_name."; 
RUN; 

%mend export_excel;

/******************* Decile Macro **************************
Last Updated: Sep 14, 2009

decile(indata=, decile_var=, num_groups=, outvar=, outdata=);

Inputs:
1) indata: input dataset
2) decile_var: variable used for deciling (TRxs etc)
3) num_groups: number of groups to be created. num_groups = 10 for deciling, = 5 for quintiling
4) outvar: variable to store the decile information. This variable will be added in the output dataset. Should be different from all vars in input dataset.
5) outdata: output dataset
******************* Decile Macro **************************/

%macro decile(indata=, decile_var=, num_groups=, outvar=, outdata=);


/* Get the sum of the deciling variable assigned to each decile */
proc sql;
   select sum(&decile_var.)/&num_groups. into: decile_sum_var
   from &indata.;
quit;

%put Total across all respondents is &decile_sum_var.;

/* Sort the data in the descending order of the variable used for deciling */
proc sort data=&indata. out=&outdata.;
   by descending &decile_var.;
run;

/* Assign deciles */
data &outdata.;
   set &outdata.;

   retain cumul_sum;
   retain prev_value;
   retain &outvar.;

   if _N_ = 1 then do;
      cumul_sum = 0;
	  prev_value = 0;
	  &outvar. = &num_groups;
   end;
   
   /* When the cumulative value of the variable crosses another threshold, update the decile value.
      However, if the variable value is same as of the previous record, keep the same decile to avoid 
      assigning different decile values for 2 records with same value for the decile variable */
      
   if  cumul_sum > (1+ &num_groups. - &outvar.)* &decile_sum_var. then do;
       if &decile_var. ne prev_value then &outvar. = &outvar. - 1;
   end;

   cumul_sum = cumul_sum + &decile_var.;

   prev_value = &decile_var.;

   /* Set the decile to 0 for all nonwriters */
   if &decile_var. <= 0 then &outvar. = 0;

   drop cumul_sum prev_value;
run;

/* Run decile summary */
proc means data = &outdata. nway noprint missing;
   class &outvar. ;
   var &decile_var.;
   output out=&outvar._summ sum= min= max= N= / autoname;
run;

%export_excel (dataset_name = &outvar._summ);

%mend decile;

%decile(indata=PD_HCP_Universe_Condensed_2, decile_var=COMT_TRx_num, num_groups=10, outvar=COMT_TRx_dec,
outdata=PD_HCP_Universe_Condensed_3);

%decile(indata=PD_HCP_Universe_Condensed_3, decile_var=PD_TRx_num, num_groups=10, outvar=PD_TRx_dec,
outdata=PD_HCP_Universe_Condensed_4);

%decile(indata=PD_HCP_Universe_Condensed_4, decile_var=CD_LD_TRx_num, num_groups=10, outvar=CD_LD_TRx_dec,
outdata=PD_HCP_Universe_Condensed_5);

%decile(indata=PD_HCP_Universe_Condensed_5, decile_var=Total_TRx, num_groups=10, outvar=Total_TRx_dec,
outdata=PD_HCP_Universe_Condensed_Final);

proc print data=PD_HCP_Universe_Condensed_Final;
run;
