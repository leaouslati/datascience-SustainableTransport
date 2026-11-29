# Cleaning Notebooks: How to Run

All notebooks are written for **Google Colab**. Run each notebook from top to bottom (Runtime → Run all) unless a step below says otherwise.

## Order

| Order | Notebook | Needs output from |
|---|---|---|
| 1 | `01a_trips_time_coordinates.ipynb` | nothing |
| 2 | `01b_trips_station_ids.ipynb` | nothing (can run in parallel with 1) |
| 3 | `01c_trips_stations.ipynb` | `step1_time.py` (from 01a) and `step2_ids.py` (from 01b) |
| 4 | `02_station_information.ipynb` | nothing |
| 5 | `03_station_snapshots.ipynb` | log from 02, `station_id_mapping.csv` (from 01b) |

Trip notebooks (01a, 01b, 01c) work on the trips. Notebooks 02 and 03 work on the JSON files.

## What to download first

**Raw trip CSVs (for 01a, 01b, 01c).** They are too large for Git. Download the three January 2025 files from the Citi Bike system data page (https://citibikenyc.com/system-data) or from the team link:
- `202501-citibike-tripdata_1.csv`
- `202501-citibike-tripdata_2.csv`
- `202501-citibike-tripdata_3.csv`

**JSON files (for 02 and 03).** Nothing to download. The notebooks clone the GitHub repository and read the station information and the 44 snapshots from `data/raw/`.

---

## 01a_trips_time_coordinates.ipynb (Person 1)

**What it does:** removes trips from Dec 2024 and trips over 24 hours, sets invalid coordinates to missing, adds `start_hour`, `start_weekday`, `start_date`, and flags short round trips.

**How to run:**
1. Open a new Colab session and upload the 3 raw trip CSVs (Files panel on the left → Upload).
2. Run all cells.

**Produces (in the Colab files panel, download them):**
- `trips_profile_before.csv`
- `duration_before_after.csv` and `duration_before_after.png`
- `log_person1.csv` (rename to `log_1_time_coordinates.csv`)
- `step1_time.py`

**Check:** 2,124,475 rows at the start, 2,124,000 left.

---

## 01b_trips_station_ids.ipynb (Person 2)

**What it does:** pads one-decimal station ids with a zero, strips spaces and trailing underscores, collapses double spaces in station names, fixes 4 inconsistent names, and verifies the 94 id collisions.

**How to run:**
1. Open a new Colab session and upload the 3 raw trip CSVs.
2. Run all cells. The last cell tests the script against the notebook result.

**Produces:**
- `station_id_mapping.csv`
- `distinct_ids_before_after.csv`
- `log_person2.csv` (rename to `log_2_station_ids.csv`)
- `step2_ids.py`

**Check:** distinct station ids 2,277 → 2,183. No rows are removed (2,124,475 before and after).

---

## 01c_trips_stations.ipynb (Person 3)

**What it does:** runs steps 1 and 2 first, then removes 327 system/test trips, recovers 347 missing end ids from unique station names, and flags missing ids and New Jersey trips.

**How to run:**
1. Open a new Colab session.
2. Upload the 3 raw trip CSVs **and** `step1_time.py` and `step2_ids.py` (from Person 1 and Person 2 or from the repo under `cleaning/scripts/`). Files must be in `/content/`.
3. Run all cells. The last cells write `step3_stations.py` and test it.

**Produces:**
- `log_person3.csv` (rename to `log_3_stations.csv`)
- `before_after_stations.csv`
- `stations_from_trips.csv`
- `station_decisions.md`
- `step3_stations.py`

**Check:** 2,124,000 rows after steps 1 and 2, then **2,123,673** after step 3.

---

## 02_station_information.ipynb (Person 4)

**What it does:** profiles and cleans `station_information` (2,519 stations). Missing region ids become `Unknown`, and the 25 zero-capacity stations are flagged, not removed.

**How to run:**
1. Open a new Colab session. Nothing to upload.
2. Run all cells. The first cells clone the repository and read the station information from `data/raw/station_information/`.
3. The last cell downloads `log_person4_station_information.csv`. Keep it for notebook 03.

**Produces:**
- `data/clean/stations/station_information_clean.csv`
- `log_person4_station_information.csv`

**Check:** 2,519 stations before and after, 12 missing regions fixed.

---

## 03_station_snapshots.ipynb (Person 4)

**What it does:** combines the 44 status snapshots (110,836 records), adds UTC and New York timestamps, flags 1,760 invalid and 2,162 stale reports, matches trip station ids to the station table on `short_name`, and writes `step4_json.py`.

**How to run:**
1. Open a new Colab session. The first cells clone the repository (snapshots, station information and `station_id_mapping.csv` come from there).
2. `station_id_mapping.csv` must already be on main in `data/clean/stations/`.
3. Run cells in order. When the cell with the upload button appears, upload `log_person4_station_information.csv` from notebook 02.
4. The last cell zips and downloads the outputs.

**Produces:**
- `data/clean/snapshots/station_status_clean.json` (about 97 MB, do not commit, share by link)
- `cleaning/logs/log_person4.csv` (rename to `log_4_json.csv`)
- `cleaning/profiles/json_structure.md`
- `cleaning/profiles/station_id_match.csv`
- `cleaning/profiles/unmatched_station_ids.csv`
- `cleaning/before_after/snapshot_records_before_after.csv`
- `cleaning/scripts/step4_json.py`

**Check:** 110,836 records, 44 snapshots, 2,117 of 2,183 trip station ids matched (96.98%). In the saved JSON, `feed_updated_ny` ends in `-0500`.

---

## Running all trip steps at once (final trips table)

After the three trip notebooks are done, `trips_clean.csv` is produced by running the scripts in order on all 3 raw files: `step1_time.clean` → `step2_ids.clean` → `step3_stations.clean`. Expected rows: 2,124,475 → 2,124,000 → 2,124,000 → **2,123,673**.
