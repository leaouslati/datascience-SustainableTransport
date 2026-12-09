# Sustainability Data Project: Citi Bike NYC (Theme 5, Sustainable Transport)

**Guiding question:** Where would new bike-share stations be used most?

Course project for CSC463 Introduction to Data Science. We combine one month of Citi Bike trips (PostgreSQL) with live station availability snapshots (MongoDB) to find busy stations that are often full or empty, and present the result in a three-page Power BI dashboard.

**Main finding:** the busiest stations that are most often full are in Williamsburg and in SoHo / Nolita / Grand Street. At the top of the list, `Metropolitan Ave & Bedford Ave` was full in 56.8% of reports and none of the ten candidates was ever empty, so the pressure is on docks, not on bikes. See `report/` for the full analysis and its limits.

---

## 1. What is in this repository

| Phase | What we did | Folder |
|---|---|---|
| 1. Data cleaning | Cleaned the trip CSVs, the station information JSON and 44 station status snapshots | `cleaning/` |
| 2. PostgreSQL | Relational schema, load script, 9 queries and 1 view | `sql/` |
| 3. MongoDB | Document schema, import script, 8 queries and 2 index analyses | `mongodb/` |
| 4. Integration | Joined the two databases to rank candidate stations | `integration/` |
| 5. Power BI | Three-page interactive dashboard | `powerbi/` |
| Report | Final report, slides | `report/` |
| Team | Who did what, signed by all members | `contributions.md` |

### Folder layout

```
README.md                  this file
contributions.md           who did what, signed by all members
data/
  raw/
    citibike_january_2025/     3 raw trip CSVs (download, not in Git)
    station_information/       GBFS station_information JSON (1 file)
    station_status_snapshots/  44 GBFS station_status snapshots, 28 Nov 2026
  clean/
    trips/                     trips_clean.csv (download, not in Git)
    stations/                  station_information_clean.csv, stations_from_trips.csv, station_id_mapping.csv
    snapshots/                  station_status_clean.json (download, not in Git)
cleaning/
  scripts/                     step1_time.py, step2_ids.py, step3_stations.py, step4_json.py,
                               collect_station_snapshots.py
  notebooks/                   01a, 01b, 01c (trips), 02, 03 (JSON) + notebooks_README.md
  logs/                        one cleaning log per step
  profiles/                    data profiles and cleaning decisions
  before_after/                before/after tables and charts
sql/                           schema.sql, calendar.sql, load.sql, views.sql, queries.sql, ER diagram
mongodb/                       schema.md, import/import_mongo.py, queries.js, index_analysis.md
integration/                   integration.py, station_integrated.csv, top10_candidates.csv, sql_nosql_comparison.md
powerbi/                       citibike_dashboard.pbix, dax_measures.md
report/                        report.pdf, slides.pdf
```

---

## 2. Data sources

| Source | What it is | Size |
|---|---|---|
| Citi Bike trip data, January 2025 | 3 CSV files (`202501-citibike-tripdata_1.csv` to `_3.csv`) | 2,124,475 trips |
| Citi Bike GBFS `station_information` | JSON with station id, short name, name, coordinates, capacity | 2,519 stations |
| Citi Bike GBFS `station_status` | JSON snapshots of bike and dock availability, collected on 28 Nov 2026 | 44 snapshots, 110,836 records |

The snapshots were collected with `cleaning/scripts/collect_station_snapshots.py` about every 12 minutes, from about 08:49 to 17:16 New York time. They describe daytime availability on one Saturday, not a full day. Raw files are kept untouched in `data/raw/`.

### Large files (download links)

These files are too big for a normal Git workflow, so they are shared in one Google Drive folder:

**Google Drive folder: https://drive.google.com/drive/folders/1GqDWL9AfYpyXkhA3_Fea-pEgGpO7XT3Z?usp=sharing**

| File in the Drive folder | Put it here | Needed for |
|---|---|---|
| `trips_clean.csv` | `data/clean/trips/trips_clean.csv` | Step 5 (PostgreSQL). Lets you skip steps 2 and 3. |
| `202501-citibike-tripdata_1.csv`, `_2.csv`, `_3.csv` | `data/raw/citibike_january_2025/` | Step 3 (rebuilding the cleaned trips). Same files as the official download below. |
| `station_status_clean.json` | `data/clean/snapshots/` | Step 6 (MongoDB). Not stored in Git (about 97 MB), download it from the Drive folder. |

Official source of the raw trips: https://s3.amazonaws.com/tripdata/202501-citibike-tripdata.zip (Citi Bike system data page: https://citibikenyc.com/system-data).

---

## 3. What you need

- **Python 3.10 or newer**, then from the project root: `python -m pip install -r requirements.txt`
- **PostgreSQL** (we used version 18) with the `psql` command available
- **MongoDB Community Server** running on `localhost:27017`, plus `mongosh` (MongoDB Compass is optional)
- **Power BI Desktop** (Windows) to open the dashboard
- **Google Colab** only if you want to re-run the cleaning notebooks (optional)

Commands below are written for a terminal opened in the project root. On Windows, use `py` instead of `python` if `python` is not found.

---

## 4. How to reproduce the project, step by step

### Step 1. Get the code

```
git clone https://github.com/leaouslati/datascience-SustainableTransport.git
cd datascience-SustainableTransport
python -m pip install -r requirements.txt
```

### Step 2. Download the data

Fastest route: from the Google Drive folder in section 2, download `trips_clean.csv` into `data/clean/trips/` and `station_status_clean.json` into `data/clean/snapshots/`, then **go straight to Step 4**.

Full route: download the official zip (link in section 2), unzip it, and put the three `202501-citibike-tripdata_*.csv` files in `data/raw/citibike_january_2025/` (the folder already exists in the repository).

### Step 3. Clean the trips (full route only)

The cleaning is done by three scripts in `cleaning/scripts/`. Each has one function, `clean(df)`, and they must be run **in this order**, because each step depends on the one before it: `step1_time` then `step2_ids` then `step3_stations`.

Create a file or notebook next to the `cleaning/scripts/` folder (or run this in Python from the project root):

```python
import os
import sys
import pandas as pd
sys.path.insert(0, "cleaning/scripts")
import step1_time, step2_ids, step3_stations

files = [f"data/raw/citibike_january_2025/202501-citibike-tripdata_{i}.csv" for i in (1, 2, 3)]

# Read the station ids as text, otherwise ids such as 6140.10 lose their trailing zero
df = pd.concat(
    [pd.read_csv(f, dtype={"start_station_id": "string", "end_station_id": "string"}) for f in files],
    ignore_index=True,
)
print(len(df))                      # 2,124,475

df = step1_time.clean(df);     print(len(df))   # 2,124,000
df = step2_ids.clean(df);      print(len(df))   # 2,124,000
df = step3_stations.clean(df); print(len(df))   # 2,123,673

os.makedirs("data/clean/trips", exist_ok=True)
df.to_csv("data/clean/trips/trips_clean.csv", index=False)
```

The same steps are in the Colab notebooks `01a`, `01b` and `01c` (instructions for each are in `cleaning/notebooks/notebooks_README.md`). `01c` runs steps 1 and 2 first, so it needs `step1_time.py` and `step2_ids.py` next to it.

| Step | Script | What it does |
|---|---|---|
| 1 | `step1_time.py` | Removes 207 trips from Dec 2024 and 268 trips longer than 24 h. Sets 7 invalid coordinate pairs to missing. Adds `duration_sec`, `start_hour`, `start_weekday`, `start_date`. Flags 4,631 short round trips (under 2 min, same station). |
| 2 | `step2_ids.py` | Standardizes station ids (pads one-decimal ids with a zero, strips spaces and trailing underscores). Distinct ids go from 2,277 to 2,183. Collapses double spaces in station names and fixes 4 inconsistent names. |
| 3 | `step3_stations.py` | Removes 327 system and test trips. Recovers 347 missing end ids from a unique station name. Flags missing ids and 159 New Jersey trips (83 Jersey City, 76 Hoboken). |
| 4 | `step4_json.py` | Cleans the station information and the 44 status snapshots (see Step 3b). Nothing is removed. |

Each step has a log in `cleaning/logs/` and before/after tables in `cleaning/before_after/`. Decisions are explained in `cleaning/profiles/`.

### Step 3b. Rebuild the station and snapshot files (optional)

The cleaned station file is already in the repository (`data/clean/stations/`). The cleaned snapshot file is on Google Drive. To regenerate them, open `cleaning/notebooks/02_station_information.ipynb` and then `03_station_snapshots.ipynb` in Google Colab and run each from top to bottom. Details for every notebook are in `cleaning/notebooks/notebooks_README.md`.

### Step 4. Create the PostgreSQL database (pgAdmin 4)

1. Open pgAdmin 4 and connect to your server.
2. Right-click **Databases** → **Create** → **Database…**, name it `citibike`, and click **Save**.
3. Right-click the new `citibike` database → **Query Tool**.
4. In the Query Tool, click the **Open File** icon, open `sql/schema.sql`, and run it with **F5**. It creates the tables `calendar_day`, `station` and `trip`.
5. Open `sql/calendar.sql` the same way and run it. It fills `calendar_day` with the 31 days of January 2025 (weekends and two holidays).

The ER diagram is `sql/er_schema_diagram.png`.

### Step 5. Load the data and run the queries (pgAdmin 4)

`sql/load.sql` uses the `\copy` command to read the CSV files, and that command only works in pgAdmin's **PSQL Tool**, not in the normal Query Tool.

1. Right-click the `citibike` database → **PSQL Tool**.
2. Move to the project folder, so the relative file paths in the script work. Use your own path and forward slashes:

   ```
   \cd 'C:/Users/yourname/datascience-SustainableTransport'
   ```

3. Run the load script:

   ```
   \i sql/load.sql
   ```

   It checks the data before inserting (no duplicate ids, valid timestamps, every station reference exists) and stops with a clear message if something is wrong. At the end it prints the loaded counts.
4. Back in the **Query Tool**, open and run `sql/views.sql`. It creates `v_station_demand`, which query 2 in `queries.sql` and the integration step use, so run it before the queries.
5. Open `sql/queries.sql`. It holds 9 documented queries: select one query at a time and press **F5** to run only the selected text.

### Step 6. Load MongoDB and run the queries

Make sure `station_status_clean.json` is in `data/clean/snapshots/` (download it from the Drive folder). Make sure MongoDB is running, then:

```
python mongodb/import/import_mongo.py --info data/clean/stations/station_information_clean.csv --status data/clean/snapshots/station_status_clean.json
```

The script rebuilds the `citibike` database (it can be re-run safely), creates the collections `station_information` and `station_status`, and prints its own checks. The document design is explained in `mongodb/schema.md`.

Then open `mongosh citibike` (or Compass) and run the queries in `mongodb/queries.js` one at a time. The index experiments (`explain()` before and after) are in `mongodb/index_analysis.md`.

### Step 7. Integrate the two databases

PostgreSQL and MongoDB must both be loaded. Run:

```
python integration/integration.py
```

It asks for your PostgreSQL password, then joins demand per station (PostgreSQL view `v_station_demand`) with how often each station was empty or full (MongoDB), using `station.station_id` = `station_information.short_name` as the shared key. It writes:

- `integration/station_integrated.csv`: all matched stations
- `integration/top10_candidates.csv`: the ten busiest stations that are most often empty or full

### Step 8. Open the dashboard

Open `powerbi/citibike_dashboard.pbix` in Power BI Desktop. The data is saved inside the file, so it opens and displays without any database. The report has three pages:

1. **Demand**: where trips start and end, busiest stations, rider mix, trips by hour
2. **Availability**: how often stations were empty or full, by hour and by station
3. **Recommendation**: the shortlist of candidate stations for expansion

The trip and station data come from our PostgreSQL database (`citibike` on `localhost`, loaded in Steps 4 and 5). The availability data comes from a CSV exported from the MongoDB `station_status` collection. The data model is a star schema: `fact_trip` and `fact_availability` linked to `dim_station`, `dim_date` and `dim_hour`. The DAX measures are listed in `powerbi/dax_measures.md`.

---

## 5. Check your results

| Check | Expected |
|---|---|
| Raw trips (3 files) | 2,124,475 rows |
| After cleaning steps 1, 2, 3 | 2,124,000 → 2,124,000 → **2,123,673** rows, 24 columns |
| `calendar_day` (PostgreSQL) | 31 rows |
| `station` (PostgreSQL) | 2,176 rows |
| `trip` (PostgreSQL) | 2,123,673 rows |
| MongoDB `station_information` | 2,519 documents |
| MongoDB `station_status` | 110,836 documents (44 snapshots) |
| Station ids matched between trips and the station table | 2,117 of 2,183 (96.98%) |
| `integration/station_integrated.csv` | 2,014 stations |
| `integration/top10_candidates.csv` | 10 stations, led by `Metropolitan Ave & Bedford Ave` |

---

## 6. Known limits

- 3,688 trips still have no end station id and 564 have no start id. They are flagged, not removed.
- 66 trip station ids have no match in the station table (96.98% matched). 7 of them are system or test stations and the rest are historical stations.
- 28 New Jersey stations are included in the station table. Trips involving them are flagged with `new_jersey_trip`.
- The trips are from January 2025 but the availability snapshots are from one Saturday in November 2026 (daytime only), so the two datasets are not from the same period.
- The method can only rank stations that already exist. It cannot measure demand in areas with no station, and a full station suggests unmet demand for docks but does not prove it.
- Scooter fields are empty in the status feed and are out of project scope.


## 7. References

- Citi Bike System Data: https://citibikenyc.com/system-data
- GBFS specification: https://github.com/MobilityData/gbfs