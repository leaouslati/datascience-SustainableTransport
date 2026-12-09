# DAX Measures

All measures used in `citibike_dashboard.pbix`. They live in three tables of the Power BI data model:

| Table | Measures | Used for |
|---|---|---|
| `fact_trip` | 10 | Demand: trips, departures, arrivals, rider mix, net flow |
| `dim_station` | 8 | Recommendation: busy-station cutoff, funnel, candidate score, map styling |
| `fact_availability` | 7 | Availability: how often stations were empty or full, map colours |

**Two thresholds are used throughout:**
- A station is **busy** if it is in the top **100** by total activity (`demand_rank`, adjustable with the `Busy Cutoff` parameter).
- A station has a **problem** if it was empty or full in at least **25%** of its status reports.

---

## `fact_trip`: demand

### Total Trips
Number of trip rows in the current filter.
```dax
COUNTROWS(fact_trip)
```

### Departures
Trips that start at a station. Same count as Total Trips, but it is counted through the start-station relationship, so per station it means "trips leaving here".
```dax
[Total Trips]
```

### Arrivals
Trips that end at a station. It switches to the second relationship (`end_station_id` to `dim_station[station_id]`).
```dax
CALCULATE([Departures], USERELATIONSHIP(fact_trip[end_station_id], dim_station[station_id]))
```

### Total Activity
Departures plus arrivals. This is the number we rank stations by for demand.
```dax
[Departures] + [Arrivals]
```

### Avg Trips per Day
Trips divided by the number of distinct days in the current filter.
```dax
DIVIDE([Total Trips], DISTINCTCOUNT(dim_date[day_date]))
```

### Avg Trip Minutes
Average trip duration, converted from seconds to minutes.
```dax
DIVIDE(AVERAGE(fact_trip[duration_sec]), 60)
```

### Casual Trips
Trips made by casual riders (not members). `KEEPFILTERS` keeps any rider-type filter the user has already selected.
```dax
CALCULATE([Total Trips], KEEPFILTERS(fact_trip[member_casual] = "casual"))
```

### Casual %
Share of trips made by casual riders.
```dax
DIVIDE([Casual Trips], [Total Trips])
```

### Net Flow
Departures minus arrivals. Positive means more bikes leave the station than arrive, negative means more arrive than leave.
```dax
[Departures] - [Arrivals]
```

### Net Flow Extreme
Gives 1 to the 5 stations with the highest net flow and the 5 with the lowest, and 0 to every other station. Used to highlight the extremes in a chart.
```dax
VAR ValidStations =
    FILTER(
        ALL(dim_station[station_name]),
        NOT ISBLANK(dim_station[station_name])
    )
VAR HighRank =
    RANKX(ValidStations, [Net Flow], , DESC)
VAR LowRank =
    RANKX(ValidStations, [Net Flow], , ASC)
RETURN
    IF(
        NOT ISBLANK(SELECTEDVALUE(dim_station[station_name]))
        && (HighRank <= 5 || LowRank <= 5),
        1,
        0
    )
```

---

## `fact_availability`: how often stations were empty or full

Each row of `fact_availability` is one station, with its number of valid status reports (`reports`) and how many of them were empty, full, or either.

### Report Count
Total number of valid status reports.
```dax
SUM(fact_availability[reports])
```

### % Empty
Share of reports with no bikes available.
```dax
DIVIDE(SUM(fact_availability[empty]), [Report Count])
```

### % Full
Share of reports with no free docks.
```dax
DIVIDE(SUM(fact_availability[full]), [Report Count])
```

### % Empty or Full
Share of reports that were empty or full. A report that was both is counted once.
```dax
DIVIDE(SUM(fact_availability[empty_or_full]), [Report Count])
```

### % Stations Often Full
Of the stations that have reports, the share that were full in at least 25% of them.
```dax
VAR WithData = FILTER(VALUES(dim_station[station_id]), [Report Count] > 0)
RETURN DIVIDE(COUNTROWS(FILTER(WithData, [% Full] >= 0.25)), COUNTROWS(WithData))
```

### Stations With Availability Problem
Number of stations that were empty or full at least once.
```dax
COUNTROWS(FILTER(VALUES(dim_station[station_id]), [Report Count] > 0 && [% Empty or Full] > 0))
```

### Busy % Full
`% Full` shown only for busy stations (demand rank 100 or better) that have reports. Other stations show blank.
```dax
VAR Rnk = SELECTEDVALUE(dim_station[demand_rank])
RETURN IF(NOT ISBLANK(Rnk) && Rnk <= 100 && [Report Count] > 0, [% Full])
```

### All Hours Activity
Total activity ignoring the hour filter, so a station's overall size stays visible when one hour is selected.
```dax
CALCULATE([Total Activity], REMOVEFILTERS(dim_hour))
```

### Map Colour
Colour of a station on the map:
- Light grey: no reports, or never empty or full.
- Dark blue (`#1D3F8F`): full at least as often as empty.
- Orange (`#E08A1E`): empty more often than full.
```dax
SWITCH(TRUE(), ISBLANK([% Empty or Full]), "#C9D3E0", [% Empty or Full] = 0, "#C9D3E0", [% Full] >= [% Empty], "#1D3F8F", "#E08A1E")
```

---

## `dim_station`: recommendation

These measures answer the guiding question: which busy stations are often full or empty, and are the stations around them under pressure too.

### Cutoff
How many top stations count as busy. Reads the `Busy Cutoff` parameter and falls back to 100.
```dax
SELECTEDVALUE('Busy Cutoff'[Value], 100)
```

### Funnel Count
Number of stations at each step of the funnel on Page 3. The step comes from `Funnel Stage[Stage No]`:
1. Busy stations (demand rank within the cutoff)
2. Busy stations with enough status reports
3. Of those, stations that were empty or full at least once
4. Of those, stations that were empty or full in at least 25% of reports
```dax
VAR Cut = [Cutoff]
VAR Busy = FILTER(ALL(dim_station), NOT ISBLANK(dim_station[demand_rank]) && dim_station[demand_rank] <= Cut)
VAR WithData = FILTER(Busy, dim_station[Enough Reports] = TRUE())
VAR AnyProblem = FILTER(WithData, [% Empty or Full] > 0)
VAR Often = FILTER(AnyProblem, [% Empty or Full] >= 0.25)
RETURN SWITCH(SELECTEDVALUE('Funnel Stage'[Stage No]), 1, COUNTROWS(Busy), 2, COUNTROWS(WithData), 3, COUNTROWS(AnyProblem), 4, COUNTROWS(Often))
```

### In Scope
1 if the station is busy and has enough status reports, otherwise 0.
```dax
VAR Rnk = SELECTEDVALUE(dim_station[demand_rank])
RETURN IF(NOT ISBLANK(Rnk) && Rnk <= [Cutoff] && SELECTEDVALUE(dim_station[Enough Reports]) = TRUE(), 1, 0)
```

### Is Candidate
1 if the station is in scope and was empty or full in at least 25% of its reports. These are the candidate areas for expansion.
```dax
IF([In Scope] = 1 && [% Empty or Full] >= 0.25, 1, 0)
```

### Nearby Share
Share of the stations nearby that are also often full.
```dax
DIVIDE(SELECTEDVALUE(dim_station[nearby_often_full]), SELECTEDVALUE(dim_station[nearby_stations]))
```

### Priority Score
Ranks the candidates: 100 times the station's `% Full` times its Nearby Share. A higher score means the station is full more often and its neighbours are under pressure too. Non-candidates get no score.
```dax
IF([Is Candidate] = 1, 100 * [% Full] * [Nearby Share])
```

### Nearby Text
Text for tooltips, for example "3 of 8" (nearby stations that are often full, out of all nearby stations).
```dax
SELECTEDVALUE(dim_station[nearby_often_full]) & " of " & SELECTEDVALUE(dim_station[nearby_stations])
```

### Dot Colour
Colour of a station dot: dark blue for candidates, grey for the rest.
```dax
IF([Is Candidate] = 1, "#1D3F8F", "#8F9DB8")
```
