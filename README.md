# Sustainability Data Project: Citi Bike NYC (Theme 5, Sustainable Transport)

**Guiding question:** Where would new bike-share stations be used most?

Course: CSC463 Intro to Data Science. 

## 1. Data sources

| Source | What it is | Size |
|---|---|---|
| Citi Bike trip data, January 2025 | 3 CSV files (`202501-citibike-tripdata_1.csv` to `_3.csv`) | 2,124,475 trips |
| Citi Bike GBFS `station_information` | JSON with station id, short name, name, coordinates, capacity | 2,519 stations |
| Citi Bike GBFS `station_status` | JSON snapshots of bike and dock availability, collected on 28 Nov 2026 | 44 snapshots, 110,836 records |

Snapshots were collected with `cleaning/scripts/collect_station_snapshots.py` about every 12 minutes. They cover daytime only (about 08:49 to 17:16 New York time), so they describe daytime availability, not a full day.

Raw files are kept untouched in `data/raw/`.

**Large files (not in Git, download links):**
- `data/raw/citibike_january_2025/`: https://s3.amazonaws.com/tripdata/202501-citibike-tripdata.zip
- `data/clean/trips/trips_clean.csv`: LINK_TO_ADD
- `data/clean/snapshots/station_status_clean.json`: LINK_TO_ADD

## 2. Folder layout

```
data/
  raw/                 original trip CSVs, station information, snapshots (untouched)
  clean/
    trips/             trips_clean.csv
    stations/          station_information_clean.csv
    snapshots/         station_status_clean.json
cleaning/
  scripts/             step1_time.py, step2_ids.py, step3_stations.py, step4_json.py,
                       collect_station_snapshots.py
  notebooks/           01a, 01b, 01c (trips), 02, 03 (JSON)
  logs/                one cleaning log per step
  profiles/            data profiles and documentation
  before_after/        before/after tables and charts
```

## 3. Cleaning steps

Steps 1, 2 and 3 are run on the trips **in this order**, because each step depends on the one before it. Step 4 works on the JSON files and is separate.

| Step | Script | Notebook | Log | What it does |
|---|---|---|---|---|
| 1 | `step1_time.py` | `01a_trips_time_coordinates.ipynb` | `log_1_time_coordinates.csv` | Removes 207 trips from Dec 2024 and 268 trips longer than 24 h. Sets 7 invalid coordinate pairs to missing. Adds `duration_sec`, `start_hour`, `start_weekday`, `start_date`. Flags 4,631 short round trips (under 2 min, same station). 475 rows removed in total. |
| 2 | `step2_ids.py` | `01b_trips_station_ids.ipynb` | `log_2_station_ids.csv` | Standardizes station ids (pads one-decimal ids with a zero, strips spaces and trailing underscores). Distinct ids go from 2,277 to 2,183. Collapses double spaces in station names and fixes 4 inconsistent names. |
| 3 | `step3_stations.py` | `01c_trips_stations.ipynb` | `log_3_stations.csv` | Removes 327 system/test trips. Recovers 347 missing end ids from a unique station name. Flags missing ids and 159 New Jersey trips (83 Jersey City, 76 Hoboken). |
| 4 | `step4_json.py` | `02_station_information.ipynb`, `03_station_snapshots.ipynb` | `log_4_json.csv` | Cleans the station information and the 44 status snapshots. Adds UTC and New York timestamps. Flags 1,760 invalid and 2,162 stale reports. Nothing is removed. Matches trip station ids to the station table on `short_name`. |

Row counts through the trip chain: raw 2,124,475 → step 1 2,124,000 → step 2 2,124,000 → step 3 **2,123,673**.

Profiles and documentation are in `cleaning/profiles/` and before/after comparisons in `cleaning/before_after/`.

## 4. How to reproduce

1. Clone the repository.
2. Download the 3 raw trip CSVs and place them in `data/raw/`.
3. Run the trip chain on all 3 files, in order: `step1_time.clean`, then `step2_ids.clean`, then `step3_stations.clean`. Read the station id columns as text (`dtype=str`). The result is saved to `data/clean/trips/trips_clean.csv`.
4. Run `02_station_information.ipynb`, then `03_station_snapshots.ipynb`. This produces the station table and the cleaned snapshots, using `step4_json.py`.
5. Check that the row counts match the table above.



## 5. Known limits

- 3,688 trips still have no end station id and 564 have no start id. They are flagged, not removed.
- 66 trip station ids have no match in the station table (96.98% matched). 7 of them are system or test stations and the rest are historical stations.
- 28 New Jersey stations are included in the station table. Trips involving them are flagged with `new_jersey_trip`.
- Station snapshots cover daytime only on a single day.
- Scooter fields are empty in the status feed and are out of project scope.


## 7. Team

| Person | Role in Phase 1 |
|---|---|
| Person 1 | LEA OUSLATI: time, duration and coordinate cleaning |
| Person 2 | MAYAR KASSAR: station id and name standardization |
| Person 3 | INTISSAR SOULEIMAN: system/test trips, missing stations, New Jersey flags |
| Person 4 | REEM NASSIF: station JSON information and status snapshots |

## 8. References

- Citi Bike System Data: https://citibikenyc.com/system-data
- GBFS specification: https://github.com/MobilityData/gbfs
