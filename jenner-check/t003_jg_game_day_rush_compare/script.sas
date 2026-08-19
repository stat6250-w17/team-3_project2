/* Adapted from STAT6250-01_w17-team-3_project2_data_preparation.sas
   + STAT6250-01_w17-team-3_project2_data_analysis_by_JG.sas (team-3_project2, stat6250-w17)

   Original sorts the Sept 30 2016 (Giants game day) and Mar 31 2016
   (control/no-game day) hourly origin-destination extracts by exit station
   and hour, filters to the SF financial-district stations (Montgomery,
   Embarcadero) and Civic Center during AM/PM rush windows, accumulates
   total exits per station with a first./last. BY-group running sum, then
   MERGEs the AM and PM totals (renaming tot_num on each side) to compute
   percent change, and separately compares 2pm ridership on the game day vs.
   the control day. data_analysis_by_JG.sas then PROC PRINTs each result.
   This bundle replaces the network-fetched hourly extracts with inline
   DATALINES shaped like the real DATE/HOUR/ENTRY/EXIT/NUM columns and keeps
   the DATA/PROC logic (sort, first./last. accumulation, merge+rename,
   percent-change formula) verbatim. */

* --- mock hourly exit extract, Sept 30 2016 (game day): financial-district + civic center stations ---;
data sep30;
    length EXIT $4;
    input DATE HOUR EXIT $ NUM;
    format DATE date9.;
    datalines;
20726 7 MONT 88
20726 8 MONT 140
20726 9 MONT 95
20726 14 MONT 260
20726 16 MONT 130
20726 17 MONT 175
20726 18 MONT 110
20726 7 EMBR 70
20726 8 EMBR 120
20726 9 EMBR 80
20726 14 EMBR 240
20726 16 EMBR 105
20726 17 EMBR 150
20726 18 EMBR 90
20726 7 CIVC 40
20726 8 CIVC 65
20726 9 CIVC 50
20726 14 CIVC 210
;
run;

* --- mock hourly exit extract, Mar 31 2016 (control / no-game day) ---;
data mar31;
    length EXIT $4;
    input DATE HOUR EXIT $ NUM;
    format DATE date9.;
    datalines;
20544 7 MONT 82
20544 8 MONT 130
20544 9 MONT 90
20544 14 MONT 205
20544 16 MONT 122
20544 17 MONT 168
20544 18 MONT 104
20544 7 EMBR 66
20544 8 EMBR 112
20544 9 EMBR 76
20544 14 EMBR 198
20544 16 EMBR 98
20544 17 EMBR 141
20544 18 EMBR 84
20544 7 CIVC 37
20544 8 CIVC 60
20544 9 CIVC 46
20544 14 CIVC 172
;
run;

* --- sort BART exit data during a Giants game and during the off season, as upstream does ---;
proc sort data=sep30 out=arrv;
    by exit;
run;
proc sort data=mar31 out=arrv_off;
    by exit;
run;

* --- sort game-day exits by exit + hour, then split into AM/PM rush + civic-center windows ---;
proc sort data=sep30 out=temp_a;
    by exit hour;
run;
data f_dist_stns_rush;
    set temp_a;
    where exit in ('MONT', 'EMBR') and hour in (7, 8, 9);
run;

data f_dist_stns_rush_pm;
    set temp_a;
    where exit in ('MONT', 'EMBR') and hour in (16, 17, 18);
run;

* --- accumulate total AM exits per station (first./last. running-sum pattern from upstream) ---;
data m_rush;
    set f_dist_stns_rush;
    by exit hour;
    if first.exit then tot_num=0;
    tot_num+num;
    if last.exit and last.hour;
run;

* --- accumulate total PM exits per station, same pattern ---;
data pm_rush;
    set f_dist_stns_rush_pm;
    by exit hour;
    if first.exit then tot_num=0;
    tot_num+num;
    if last.exit and last.hour;
run;

* --- 2pm exits on the control day vs the game day, for the ridership-bump comparison ---;
data pop_avg_off;
    set arrv_off;
    by hour;
    where exit in ('MONT', 'EMBR', 'CIVC') and hour in (14);
    do;
        no_game_ridership+num;
    end;
    if last.hour then
    do;
        output;
    end;
run;
data pop_avg_game;
    set arrv;
    by hour;
    where exit in ('MONT', 'EMBR', 'CIVC') and hour in (14);
    do;
        game_ridership+num;
    end;
    if last.hour then
    do;
        output;
    end;
run;
data match_merge_records;
    set pop_avg_game;
    set pop_avg_off;
    prcnt_chng = ((game_ridership - no_game_ridership)/no_game_ridership) * 100;
    keep prcnt_chng;
run;

* --- merge AM and PM rush totals (rename+merge pattern from upstream) to compute percent change ---;
data compare_am_pm_rush;
    merge m_rush (rename=(tot_num=am_tot_num)) pm_rush (rename=(tot_num=pm_tot_num));
    percent_change = ((pm_tot_num-am_tot_num)/am_tot_num)*100;
    keep exit percent_change;
run;

*******************************************************************************;
* Research Question: game-day vs normal-weekday ridership bump, financial
  district (verbatim from data_analysis_by_JG.sas);
*******************************************************************************;
title1
"Research Question: Does BART ridership significantly differ from normal weekday operations as compared to operations during an afternoon when the San Francisco Giants baseball team is having a downtown baseball game at ATT Park?"
;

proc print data=match_merge_records label noobs;
    label
        prcnt_chng = "Percent Change of BART Ridership During Baseball Game vs Normal Weekday:"
    ;
run;

title;

proc print data=pop_avg_off (keep = no_game_ridership) label noobs;
    label
        no_game_ridership = "Normal BART Exits - Weekday"
    ;
run;

proc print data=pop_avg_game (keep = game_ridership) label noobs;
    label
        game_ridership = "Game Day BART Exits - Weekday"
    ;
run;

*******************************************************************************;
* Research Question: Embarcadero/Montgomery AM vs PM rush-hour exit comparison
  (verbatim from data_analysis_by_JG.sas);
*******************************************************************************;
title1
"Research Question: How do ridership station exits compare (i.e. % change) for both Embarcadero and Montgomery Street stations with respect to morning and evening rush hours?"
;

proc print data=m_rush (keep = exit tot_num) label noobs;
    label
        tot_num = "Total # of Morning Exits"
        exit = "Station"
    ;
run;

title;

proc print data=pm_rush (keep = exit tot_num) label noobs;
    label
        tot_num = "Total # of Evening Exits"
        exit = "Station"
    ;
run;

proc print data=compare_am_pm_rush (keep = exit percent_change) label noobs;
    label
        percent_change = "% Change - Ridership"
        exit           = "Station"
    ;
run;

title;
