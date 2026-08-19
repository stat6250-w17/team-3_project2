/* Adapted from STAT6250-01_w17-team-3_project2_data_preparation.sas
   + STAT6250-01_w17-team-3_project2_data_analysis_by_AD.sas (team-3_project2, stat6250-w17)

   Original scripts pull 8 .xls files over HTTP (proc http / proc import dbms=xls)
   from bart.gov / a filebin.ca mirror, then build a "barf" (Bay Area Ridership
   File) dataset of station-level ridership percentages and a "ho" (HomeOrigin)
   dataset of station-level rider demographics, interleave them into
   barf_interlv, and run PROC CORR / PROC MEANS / PROC PRINT research
   questions against it (data_analysis_by_AD.sas).

   This bundle keeps the retain/keep column lists and the DATA/PROC logic
   verbatim, and replaces the network fetch with inline DATALINES shaped like
   the real barf/ho extracts (same column names, same station-code scheme,
   fabricated station-level percentages) so the script runs standalone. */

* --- mock 'barf' (Bay Area Ridership File): station x demographic-% matrix ---;
* real script builds this via proc import dbms=xls then a data step with retain/keep UID RM EN ... WS and set bart_raw;
data barf;
    input UID RM EN EP NB BK AS MA;
    datalines;
1 10.7 140.3 106.9 87.7 441.5 105.5 160.2
2 160.1 20.7 116.1 99.7 971.5 172.6 291.5
3 115.5 116.7 13.3 60.3 755.5 88.3 137.3
4 90.2 88.4 55.1 22.8 310.6 64.9 102.4
5 55.8 210.9 175.3 140.2 88.6 205.7 310.1
;
run;

* --- mock 'ho' (HomeOrigin demographic survey): station x rider-frequency/income-% ---;
* real script's ho data step retains and keeps UID Code_2 Name NO_V through W_BUS_APP, set from ho_raw;
data ho;
    length Code_2 $2 Name $30;
    input UID Code_2 $ Name $ NO_V MORE_V HIGH_FREQ AB_AV_FREQ AV_FREQ BEL_AV_FREQ LOW_FREQ Walk Workplace;
    datalines;
1 RM Richmond 0.137 0.863 0.646 0.195 0.103 0.031 0.025 0.041 0.512
2 EN El_Cerrito_del_Norte 0.073 0.927 0.583 0.221 0.106 0.051 0.040 0.028 0.487
3 EP El_Cerrito_Plaza 0.056 0.944 0.605 0.173 0.117 0.042 0.062 0.019 0.455
4 NB North_Berkeley 0.091 0.909 0.512 0.201 0.140 0.088 0.059 0.152 0.398
5 BK Berkeley 0.062 0.938 0.701 0.150 0.095 0.033 0.021 0.301 0.610
;
run;

* --- stack ho 6x to match barf row count for the interleave step (as upstream does) ---;
data mult_cat;
    set ho ho ho ho ho ho;
run;

* --- horizontal one-to-one interleave of barf with the (over-stacked) ho, as upstream does ---;
data barf_interlv;
    set work.barf;
    set work.mult_cat;
run;

* --- sort by descending workplace, used by the SK bundle in this same PR ---;
proc sort data = barf_interlv out = barf_interlv_wrkplace_sort;
    by DESCENDING workplace;
run;

*******************************************************************************;
* Research Question: correlation between % riders with no vehicle and
  % high-frequency riders (verbatim from data_analysis_by_AD.sas);
*******************************************************************************;
TITLE1 "Research Question: For each station is there is a correlation between
the percentage of riders with no vehicle and percentage of high frequency riders"
;

TITLE2 "Rationale:This would help us to find if the percentage of riders with no
vehicle are also part of high frequency riders"
;

PROC CORR
    DATA = barf_interlv;
    VAR NO_V HIGH_FREQ;
RUN;

TITLE;

*******************************************************************************;
* Research Question: stations with min/max percentage of low frequency riders
  (verbatim from data_analysis_by_AD.sas);
*******************************************************************************;
TITLE2 "Research Question: Find the stations which has the highest percentage
of low frequency riders ?"
;

PROC MEANS
    DATA=barf_interlv NOPRINT MEAN;
    ID name;
    VAR LOW_FREQ;
    OUTPUT
    OUT =  TEMP_MEAN_LOW_FREQ (DROP = _TYPE_ _FREQ_  NAME);
RUN;

PROC PRINT
    DATA= TEMP_MEAN_LOW_FREQ NOOBS LABEL ;
    WHERE _STAT_ = 'MAX';
    LABEL _STAT_ = 'Highest percentage of low frequency riders';
    BY _STAT_;
RUN;

title;
