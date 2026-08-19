/* Adapted from STAT6250-01_w17-team-3_project2_data_preparation.sas
   + STAT6250-01_w17-team-3_project2_data_analysis_by_SK.sas (team-3_project2, stat6250-w17)

   Original builds jan_mar_EMBR (Embarcadero station hourly entries for Jan 1
   and Mar 31, hours 0-2) from the jan1/mar31 hourly origin-destination
   extracts, and barf_interlv (station x demographic-% matrix), then
   data_analysis_by_SK.sas answers three research questions: New Year's Eve
   vs. normal-day ridership at Embarcadero, SF-cluster vs. Fremont-cluster
   average ridership, and which station has the top workplace-commute
   ridership. This bundle replaces the network-fetched hourly extracts and
   barf/ho xls imports with inline DATALINES shaped like the real columns
   (DATE/HOUR/ENTRY/EXIT/NUM for the hourly file; UID + 2-letter station
   codes for the ridership matrix) and keeps the DATA/PROC logic verbatim. */

* --- mock hourly entry/exit extract for EMBR, hour 0-2, two dates (jan1 + mar31 shape) ---;
data jan_mar_EMBR;
    length ENTRY $4;
    input DATE HOUR ENTRY $ NUM;
    format DATE date9.;
    datalines;
20454 0 EMBR 12
20454 1 EMBR 45
20454 2 EMBR 210
20544 0 EMBR 3
20544 1 EMBR 9
20544 2 EMBR 18
;
run;

* --- mock 'barf_interlv': station x demographic/ridership-% matrix (SF vs Fremont clusters) ---;
data barf_interlv;
    length Name $30;
    input EM MT PL CC HY SH UC FM Workplace Name & $30.;
    datalines;
420.5 380.2 295.7 260.1 45.3 38.7 52.1 61.4 0.512 Embarcadero
610.2 590.8 410.3 350.6 22.1 19.4 27.8 30.2 0.301 Montgomery
455.7 470.1 380.9 300.4 30.6 28.1 33.5 40.7 0.288 Powell
390.4 355.8 260.2 405.5 60.8 65.2 58.9 70.3 0.245 CivicCenter
35.2 30.4 28.8 40.1 180.5 210.3 150.2 165.7 0.610 SouthHayward
;
run;

* --- sort by descending workplace, used for "top station for work commute" question ---;
proc sort data = barf_interlv out = barf_interlv_wrkplace_sort;
    by DESCENDING workplace;
run;

* --- sort by descending South Hayward station, used for "top 2 destinations" question ---;
proc sort data = barf_interlv out = barf_interlv_SH;
    by DESCENDING SH;
run;

*******************************************************************************;
* Research Question: New Year's Eve vs normal-day ridership at Embarcadero
  (verbatim from data_analysis_by_SK.sas);
*******************************************************************************;
title1
"Research Question:How significantly does the ridership changes in Embercadero station on new year's eve as compare to any normal day?"
;

/*calculating average ridership by date for Embercardero station*/
proc means data = jan_mar_EMBR mean noprint;
    by date;
    output out = jan_mar_EMBR_out (DROP = _TYPE_ _FREQ_ HOUR);
run;

/*Printing averages for rideship load for both dates*/
proc print data = jan_mar_EMBR_out noobs label;
    where _STAT_ = 'MEAN';
    label
        _STAT_= "Measure"
         NUM  = "Average Ridership"
    ;
run;

title;

*******************************************************************************;
* Research Question: SF-district vs Hayward/Fremont-cluster ridership
  (verbatim from data_analysis_by_SK.sas);
*******************************************************************************;
title1
" Research Question: Does the ridership significantely differs for San Francisco stations as compared to the stations in Hayward and Fremont area for a given month?"
;

/*Calculating Average ridership for 2 station clusters for comarision. */
proc means data = barf_interlv mean ;
     var
        EM
        MT
        PL
        CC
        HY
        SH
        UC
        FM
      ;
    label
        EM = "Embarcadero( SFO station)"
        MT = "Montgomery (SFO Station)"
        PL = "Powell Street (SFO Station)"
        CC = "Civic Center( SFO Station)"
        HY = "Hayward (Fremont Station)"
        SH = "south Hayward (Fremont station)"
        UC = "Union City ( Fremont Station)"
        FM = "Fremont (Fremont Station)"
      ;
run;

title;

*******************************************************************************;
* Research Question: top station for workplace-commute ridership
  (verbatim from data_analysis_by_SK.sas);
*******************************************************************************;
title1
" Research Question:Which station has the highest bart ridership for the reason of workplace and what are the top two destinations of their work?"
;

/*print top station with highest bart ridership for the reason of work.*/
proc print data = barf_interlv_wrkplace_sort (obs=1) label;
     var   Name ;
     label Name = "Top Station with work ridership" ;
run;

title;

/* Top 2 exit stations for workplace ridership  */
proc print data = barf_interlv_SH (obs=2) label;
     var   Name ;
     label Name = " Top destinations for workplace" ;
run;
