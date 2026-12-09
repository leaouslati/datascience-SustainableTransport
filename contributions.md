# Contributions

**Project:** Sustainability Data Project: Citi Bike NYC (Theme 5, Sustainable Transport)
**Course:** CSC463 Introduction to Data Science
**Guiding question:** Where would new bike-share stations be used most?
**Repository:** https://github.com/leaouslati/datascience-SustainableTransport

The work in every phase was split equally between the four members. This file records who did what in each phase. All members also took part in choosing the theme and the dataset, and in reviewing each other's work through pull requests.

## Team

| Member | GitHub account |
|---|---|
| Lea Ouslati | `leaouslati` |
| Mayar Kassar | `mayar1307` |
| Intissar Soulaiman | `intissarsoulaiman` |
| Reem Nassif | `reemnassif6` |

## Overview

| Phase | Lea | Mayar | Intissar | Reem |
|---|---|---|---|---|
| 1. Data cleaning | Time and coordinates | Station ids | Non-public and missing stations | The two JSON files about stations |
| 2. PostgreSQL | Schema, ER diagrams, 1 query |Helped in ER schema variables, 3 queries | Helped in ER schema variables, 3 queries |2 queries and the view|
| 3. MongoDB | Import, 3 queries | 2 queries, 1 index | 3 queries, 1 index | Document schema, embed vs reference |
| 4. Integration | Integration script and results | PostgreSQL documentation | MongoDB documentation | Integration results documentation |
| 5. Power BI | Maps and cards, connections, data model  |Page 2, DAX measures | Page 3, DAX measures | Page 1, DAX measures |

---

## Phase 1: Data cleaning

| Member | Contribution |
|---|---|
| Lea| Time and coordinates: removed December trips and trips over 24 hours, fixed invalid coordinates, added hour, weekday and date columns, flagged short round trips.|
| Mayar| Station ids: standardized ids and station names, wrote the old-to-new id mapping, checked that no two ids became the same. |
| Intissar| Non-public and missing stations: handled system/test, Jersey City and missing stations, recovered end station ids from exact name matches, built the station table. |
| Reem| The two JSON files: cleaned `station_information` and the status snapshots, converted UTC to New York time, matched trip station ids to the station information. |

All four also wrote their own cleaning log, before/after comparison and notebook section.

---


## Phase 2: PostgreSQL

| Member | Contribution |
|---|---|
| Lea| Schema (`schema.sql`, `calendar.sql`, `load.sql`), ER diagrams, and 1 query (Query 1). Reviewed and merged all queries into `queries.sql`. |
| Mayar| Contributed to the ER schema variables (tables, columns and keys). 3 queries (Queries 3, 4 and 7). |
| Intissar| Contributed to the ER schema variables (tables, columns and keys). 3 queries (Queries 5, 6 and 9). |
| Reem| Contributed to the ER diagram. 3 queries: Queries 2 and 8, and the view `v_station_demand` used by Power BI. |

---

## Phase 3: MongoDB

| Member | Contribution |
|---|---|
| Reem| Document schema and the embed vs reference explanation (`schema.md`). |
| Lea| Import implementation (`import_mongo.py`) and 3 queries (Queries 1, 2 and 3).|
| Intissar| 3 queries (Queries 6, 7 and 8) and 1 index (station capacity). |
| Mayar  | 2 queries (Queries 4 and 5) and 1 index (disabled bikes). |

---

## Phase 4: Integration

| Member | Contribution |
|---|---|
| Lea | The integration of the two databases: `integration.py`, `station_integrated.csv` and `top10_candidates.csv`. |
| Mayar | Documentation: the PostgreSQL part of the SQL vs MongoDB comparison. |
| Intissar | Documentation: the MongoDB part of the SQL vs MongoDB comparison. |
| Reem | Documentation: integration results and limitations.|

---

## Phase 5: Power BI dashboard

| Member | Contribution |
|---|---|
| Lea | Connected the PostgreSQL and MongoDB data to the Power BI file. Built the maps and the KPI cards. Built the data model|
| Reem | Continued and completed Page 1 (Demand). Contributed to the DAX measures. |
| Mayar | Page 2 (Availability). Contributed to the DAX measures. |
| Intissar | Page 3 (Recommendation). Contributed to the DAX measures. |

---