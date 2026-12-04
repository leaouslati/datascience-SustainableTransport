## Integration Results

The integration of PostgreSQL and MongoDB aimed to identify where new bike-share stations would be used most. Historical trip data from PostgreSQL was combined with station availability data from MongoDB by matching PostgreSQL’s `station_id` with MongoDB’s `short_name`.

The analysis focused on the 100 busiest stations, which were ranked according to the percentage of usable reports in which they were either empty or full. Of these stations, 88 were successfully analyzed, seven had no matching station code, and five had no usable reports.

The results identified Williamsburg and the SoHo, Nolita, and Grand Street areas as promising locations for bike-share expansion. Stations in these areas were full in approximately 36% to 57% of their reports. None of the ten highest-ranked stations was observed to be empty, indicating that the main issue was limited docking availability rather than bicycle shortages. Therefore, introducing additional nearby stations or increasing existing docking capacity could potentially reduce this pressure.

However, the analysis has several limitations. The trip data covers January 2025, while the availability snapshots were collected during a single holiday-weekend Saturday in November 2026. This temporal difference limits the comparability of the datasets. Additionally, the methodology cannot identify demand in areas without existing stations. Full stations may suggest unmet demand for docking spaces but do not directly prove it.

Overall, the integration provides a preliminary, data-driven approach to identifying potential expansion locations. The methodology and results are documented in `integration.py` and `top10_candidates.csv`.