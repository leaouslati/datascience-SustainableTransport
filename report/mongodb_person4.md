# MongoDB — Station Operations and Capacity Analysis

**Project:** Citi Bike NYC — Sustainable Transport  
**Course:** CSC463  
**Contributor:** Mayar Kassar  
**Assigned tasks:** Q6, Q7, Q8 and Index 2

## 1. Introduction

MongoDB was used to analyze Citi Bike station information and operational status snapshots.

The objective was to identify station maintenance issues, evaluate existing docking capacity, assess the reliability of station status reports and optimize query performance using indexing.

## 2. Database Overview

The MongoDB database, named `citibike`, contains two collections.

| Collection | Documents |
| station_information | 2,519 |
| station_status | 110,836 |

The collections are connected using the `station_id` field through MongoDB's `$lookup` aggregation operator.

The station status dataset consists of 44 collected snapshots.

## 3. Q6 — Average Disabled Bikes by Station

### Objective

Identify stations with the highest average number of disabled bikes across valid status reports.

### Methodology

The `$match` stage was used to exclude invalid reports and retain numeric disabled-bike counts.

The `$group` stage calculated the average number of disabled bikes and counted valid reports for each station.

The `$lookup` and `$unwind` stages retrieved the corresponding station information.

The results were rounded to two decimal places and sorted in descending order.

### Results

| Station | Average disabled bikes | Valid reports |
| 8 Ave & W 33 St | 88.11 | 44 |
| Broadway & W 25 St | 19.73 | 44 |
| W 211 St & 10 Ave | 19.00 | 44 |
| 48 St & Barnett Ave | 17.73 | 44 |
| Ave C & E 16 St | 17.00 | 44 |

### Analysis

8 Ave & W 33 St recorded the highest average number of disabled bikes, with 88.11 across 44 valid reports.

This unusually high value suggests a potential operational or data-quality issue and should be investigated alongside station capacity before drawing conclusions.

Stations with high disabled-bike counts may benefit from maintenance and operational improvements.

### Query Result

## 4. Q7 — Top 10 Stations by Docking Capacity

### Objective

Identify the ten stations with the largest recorded docking capacities.

### Methodology

Stations with zero capacity were excluded using `$match`.

The `$sort` stage ordered stations by descending capacity, with station ID used to break ties.

The `$limit` stage selected the ten highest-capacity stations, and `$project` returned the relevant station fields.

### Selected Results

| Station | Docking capacity |
| Broadway & E 14 St | 114 |
| Vesey St & Greenwich St | 111 |
| Park Ave & E 41 St | 109 |
| Broadway & W 25 St | 109 |

### Analysis

The results identify locations with substantial existing bike-sharing infrastructure.

Broadway & W 25 St appeared in both the disabled-bike and docking-capacity analyses. It has a recorded capacity of 109 and an average disabled-bike count of 19.73.

The average disabled-bike count is equivalent to approximately 18.10% of its recorded docking capacity.

This indicates that high docking capacity alone does not guarantee strong operational availability.

### Query Result

## 5. Q8 — Stations with Stale Status Reports

### Objective

Identify stations with outdated status reports and calculate the percentage of reports classified as stale.

### Methodology

Status reports were grouped by station using `$group`.

Conditional aggregation using `$cond` counted reports whose `stale_report_flag` was true.

The `$match` stage retained stations with at least one stale report.

The stale-report percentage was calculated as stale reports divided by total collected reports, multiplied by 100.

### Results

| Station | Total reports | Stale reports | Stale percentage |
| E 8 St & Beverley Rd | 44 | 44 | 100% |
| Valentine Ave & E 198 St | 44 | 44 | 100% |
| W 218 St & Indian Rd | 44 | 44 | 100% |

Across the complete dataset:

- Total status reports: 110,836
- Stale reports: 2,162
- Reports not flagged as stale: 108,674
- Overall stale-report percentage: 1.95%

### Analysis

Several stations recorded stale-report percentages of 100%, suggesting persistent reporting issues throughout the observation period.

Although stale reports represent only 1.95% of the complete dataset, individual stations may have substantial reliability problems.

Data quality must therefore be considered when evaluating station availability and infrastructure requirements.

### Query Result


## 6. Index 2 — Capacity Index and Performance Analysis

### Objective

Optimize the aggregation that retrieves the ten stations with the highest docking capacities.

### Index Design

A compound index named `idx_station_capacity` was created using:

```javascript
db.station_information.createIndex(
    { capacity: -1, station_id: 1 },
    { name: "idx_station_capacity" }
);
```

The index follows the sorting order of Q7 by arranging capacity in descending order and station ID in ascending order.

### Before Indexing

MongoDB used a collection scan and a sorting operation to identify the highest-capacity stations.

### After Indexing

The indexed execution examined only ten documents and ten index keys.

### Repeated Performance Benchmark

The initial execution time increased from 9 ms to 23 ms after indexing.

To reduce reliance on a single measurement, twenty repeated tests were performed for each execution strategy using forced collection scans and forced index scans.

### Performance Comparison

| Metric | Without index | With index |
| Initial execution time | 9 ms | 23 ms |
| Average execution time (20 tests) | 2.95 ms | 0.25 ms |
| Documents examined | 2,519 | 10 |
| Index keys examined | 0 | 10 |

### Performance Improvements

**Reduction in documents examined:**

(2519 − 10) / 2519 × 100 = 99.60%

**Reduction in average execution time:**

(2.95 − 0.25) / 2.95 × 100 = 91.53%

**Average speedup:**

2.95 / 0.25 = 11.8 times

### Analysis

The compound index significantly reduced the number of examined documents, from 2,519 to only 10.

Although the initial indexed execution was slower, the repeated benchmark demonstrated a reduction in average execution time from 2.95 ms to 0.25 ms.

Under the tested conditions, the index achieved a 99.60% reduction in examined documents, a 91.53% reduction in measured average execution time and an approximately 11.8-fold speedup.

The results demonstrate the effectiveness of indexing for retrieving high-capacity stations. Measurements of 0 ms reflect the limited millisecond resolution of MongoDB's execution statistics rather than instantaneous execution.

## 7. MongoDB Techniques Used

- Aggregation pipelines
- $match
- $group
- $avg
- $sum
- $lookup
- $unwind
- $project
- $sort
- $limit
- $cond
- $round
- Compound indexing
- Execution statistics
- Repeated performance benchmarking

## 8. Conclusion

The MongoDB analysis provides insight into operational issues, existing docking capacity and the reliability of station status information.

High disabled-bike counts highlight potential maintenance priorities, docking capacity identifies existing infrastructure concentration, and stale-report analysis reveals limitations in data reliability.

Combined with the PostgreSQL historical demand analysis, these results can contribute to more informed bike-sharing infrastructure decisions.

## 9. Source Code

- [MongoDB aggregation queries](../mongodb/queries_person4.js)
- [Capacity index and performance analysis](../mongodb/index_capacity.js)