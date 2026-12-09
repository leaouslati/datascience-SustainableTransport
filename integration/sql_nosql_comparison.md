## MongoDB & PostgreSQL

MongoDB was easier to use for storing and analyzing the GBFS station information and status snapshots because of their semi-structured nature. It allowed us to keep nested data without creating additional tables.

For example, we stored `rental_uris` as an embedded sub-document and `vehicle_types_available` as an array. Using `$unwind` made it easier to analyze the availability of different bike types. MongoDB was also flexible when handling missing values and optional fields.

The aggregation pipeline helped us calculate the average number of disabled bikes and identify stations with stale reports. We also tested a capacity index using `explain()`. The number of documents examined decreased from 2,519 to 10 (99.60%), although execution time did not decrease in this test.

One difficulty was combining data from different collections using `$lookup`. Unlike PostgreSQL, MongoDB does not enforce foreign key relationships, so we had to verify that station identifiers matched correctly.

We chose MongoDB because station information contains nested fields and station status snapshots represent repeated observations over time. Its flexible document structure made storing and analyzing this data more convenient.

Related files: `schema.md`, `import_mongo.py`, `queries.js`, and `index_analysis.md`.

## PostgreSQL
## PostgreSQL — Relational Database Approach

PostgreSQL was particularly effective for analyzing structured Citi Bike trip data because trips, stations, and calendar days have fixed columns and clearly defined relationships.

One of the main advantages of SQL was the simplicity of joining multiple tables. Using JOIN operations, we connected trip records with departure and arrival stations and calendar information, allowing us to analyze station demand and travel patterns. The GROUP BY and HAVING clauses made it easy to aggregate data and filter stations based on specific conditions, such as a minimum number of departures.

Window functions such as RANK() and DENSE_RANK() provided an efficient way to rank stations according to different performance indicators without losing individual aggregated results. Additionally, the `v_station_demand` view allowed us to reuse calculated station-level metrics and simplify their integration with Power BI.

PostgreSQL also helped maintain data quality through primary keys, foreign keys, and CHECK constraints. These constraints ensured unique records, valid relationships between tables, and consistent data values.

We selected PostgreSQL because the historical trip dataset follows a structured relational model with a predefined schema. Its strong data integrity mechanisms, aggregation capabilities, and support for complex joins made it a suitable choice for analyzing historical transportation demand and supporting future station expansion decisions.

**Related files:** `schema.sql`, `queries.sql`, and `views.sql`.


## Integration Results

The integration of PostgreSQL and MongoDB aimed to identify where new bike-share stations would be used most. Historical trip data from PostgreSQL was combined with station availability data from MongoDB by matching PostgreSQL’s `station_id` with MongoDB’s `short_name`.

The analysis focused on the 100 busiest stations, which were ranked according to the percentage of usable reports in which they were either empty or full. Of these stations, 88 were successfully analyzed, seven had no matching station code, and five had no usable reports.

The results identified Williamsburg and the SoHo, Nolita, and Grand Street areas as promising locations for bike-share expansion. Stations in these areas were full in approximately 36% to 57% of their reports. None of the ten highest-ranked stations was observed to be empty, indicating that the main issue was limited docking availability rather than bicycle shortages. Therefore, introducing additional nearby stations or increasing existing docking capacity could potentially reduce this pressure.

However, the analysis has several limitations. The trip data covers January 2025, while the availability snapshots were collected during a single holiday-weekend Saturday in November 2026. This temporal difference limits the comparability of the datasets. Additionally, the methodology cannot identify demand in areas without existing stations. Full stations may suggest unmet demand for docking spaces but do not directly prove it.

Overall, the integration provides a preliminary, data-driven approach to identifying potential expansion locations. The methodology and results are documented in `integration.py` and `top10_candidates.csv`.