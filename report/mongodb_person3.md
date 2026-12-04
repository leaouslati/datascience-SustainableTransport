# MongoDB — Station Availability and Performance Analysis
 
**Contributor:** Mayar Kassar  
**Assigned role:** Person 3  
**Assigned tasks:** Q4, Q5 and Index 1  
**Database:** MongoDB  
**Tools:** MongoDB Compass and MongoDB Shell

---

## 1. Introduction

The objective of this analysis is to investigate Citi Bike station availability and operational conditions to support sustainable urban transportation planning.

MongoDB was used to analyze station information and status snapshots, focusing on stations that frequently experience full docking conditions, hourly variations in bike and dock availability, and the optimization of disabled-bike queries through indexing.

These analyses contribute to identifying locations and periods where additional infrastructure, improved bike redistribution or operational improvements may be beneficial.

## 2. Database Overview

The MongoDB database, named `citibike`, contains two collections imported from the cleaned datasets.

| Collection | Source file | Number of documents |
| station_information | station_information_clean.csv | 2,519 |
| station_status | station_status_clean.json | 110,836 |

The station information collection contains station identifiers, names, geographic coordinates and docking capacities.

The station status collection contains operational observations, including available bikes, disabled bikes, available docks, disabled docks, timestamps and report validity flags.

The two collections are connected through the `station_id` field using MongoDB's `$lookup` aggregation operator.

The status dataset consists of 44 collected snapshots.

## 3. Q4 — Stations with the Highest Percentage of Full Reports

### 3.1 Objective

Identify stations that frequently have no available docking spaces, highlighting potential difficulties for riders attempting to return bicycles.

### 3.2 Methodology

An aggregation pipeline was implemented using the `station_status` collection.

The `$match` stage retained valid reports from installed stations accepting bicycle returns, with nonnegative available-dock counts.

A station report was classified as full when `num_docks_available` was equal to zero.

The `$group` stage grouped observations by station identifier and calculated the total number of qualifying reports and full reports.

Conditional aggregation using `$cond` and `$sum` was used to count full observations.

Stations without full reports were excluded.

The `$lookup` and `$unwind` stages connected the results with the `station_information` collection to retrieve station names and docking capacities.

The full-report percentage was calculated using:

**Full percentage = (Full reports / Total qualifying reports) × 100**

The results were rounded to two decimal places and sorted in descending order.

### 3.3 Selected Results

| Station | Docking capacity | Total reports | Full reports | Full percentage |
| 3 Ave & 17 St | 21 | 13 | 13 | 100% |
| 48 St & Barnett Ave | 18 | 12 | 12 | 100% |
| Ocean Ave & New St | 14 | 44 | 43 | 97.73% |

### 3.4 Results and Analysis

The results demonstrate that several stations frequently have no available docking spaces.

3 Ave & 17 St and 48 St & Barnett Ave recorded full-report percentages of 100% across their qualifying observations.

However, these stations had fewer qualifying reports than Ocean Ave & New St, which should be considered when comparing the strength of the findings.

Ocean Ave & New St recorded 43 full reports out of 44 observations, corresponding to a full-report percentage of 97.73%.

With a recorded docking capacity of 14, this station represents a potential candidate for additional capacity assessment or improved bike redistribution.

A high full-report percentage may reflect insufficient docking capacity, disabled docks or an imbalance between bike departures and arrivals. Further investigation is necessary before recommending physical expansion.

### 3.5 MongoDB Operators Used

- `$match`: Filters valid and operational reports.
- `$group`: Groups observations by station.
- `$sum`: Counts observations.
- `$cond`: Performs conditional aggregation.
- `$eq`: Determines whether available docks equal zero.
- `$lookup`: Connects station status with station information.
- `$unwind`: Extracts matched station documents.
- `$project`: Selects and calculates output fields.
- `$divide`: Calculates the proportion of full reports.
- `$multiply`: Converts proportions into percentages.
- `$round`: Rounds percentages.
- `$sort`: Orders stations by full-report percentage.

### 3.6 Query Explanation

This aggregation identifies stations with the highest percentages of full status reports, highlighting locations where insufficient available docking spaces may create difficulties for riders returning bicycles.

## 4. Q5 — Average Bike and Dock Availability by Hour

### 4.1 Objective

Analyze how bicycle and docking availability changes throughout the observed hours of the day.

### 4.2 Methodology

The aggregation was performed using the `station_status` collection.

Valid reports from installed stations were selected using the `$match` operator.

The New York local timestamp, stored in `feed_updated_ny`, was used to ensure that the hourly analysis reflected the local time of the bike-sharing network.

The `$addFields` operator created an hour field by extracting the hour component of the timestamp using `$substrBytes`.

The extracted hour was converted to an integer using `$toInt`.

The `$group` operator grouped reports according to their corresponding hour and calculated the average number of available bikes, average number of available docks and total number of qualifying observations.

The averages were rounded to two decimal places, and the results were sorted chronologically.

### 4.3 Selected Results

| Hour (New York time) | Average available bikes | Average available docks | Total reports |
| 14:00 | 14.40 | 12.89 | 12,148 |
| 15:00 | 14.27 | 12.96 | 12,159 |
| 16:00 | 14.24 | 12.97 | 12,155 |
| 17:00 | 14.34 | 12.87 | 4,862 |

### 4.4 Results and Analysis

The observed afternoon results indicate relatively stable average bicycle and docking availability across the network.

Average available bikes decreased from 14.40 at 14:00 to 14.24 at 16:00, before increasing slightly to 14.34 at 17:00.

Average available docks increased from 12.89 at 14:00 to 12.97 at 16:00, followed by a decrease to 12.87 at 17:00.

These results illustrate a small inverse movement between bicycle availability and docking availability during the displayed hours.

The number of observations at 17:00 was considerably lower than during the preceding hours. Therefore, differences in observation counts must be considered when comparing hourly averages.

The results represent observation-weighted network averages rather than individual station conditions. Localized shortages or full docking conditions may still occur even when overall averages remain stable.

The analysis is limited to the hours represented in the collected snapshots and does not establish availability patterns for an entire day or across different seasons.

### 4.5 MongoDB Operators Used

- `$match`: Filters qualifying reports.
- `$addFields`: Creates a calculated hour field.
- `$substrBytes`: Extracts the hour from the timestamp.
- `$toInt`: Converts the hour into an integer.
- `$group`: Groups observations by hour.
- `$avg`: Calculates average availability.
- `$sum`: Counts observations.
- `$project`: Selects the required output fields.
- `$round`: Formats averages to two decimal places.
- `$sort`: Orders hours chronologically.

### 4.6 Query Explanation

This aggregation calculates the average number of available bikes and docking spaces by hour, identifying temporal availability patterns that can support bike redistribution and station capacity planning.

## 5. Index 1 — Disabled Bikes Index and Performance Analysis

### 5.1 Objective

Optimize the retrieval of station status reports containing the highest numbers of disabled bicycles.

Disabled bicycles reduce effective bike availability and can indicate maintenance or operational problems.

Efficient retrieval of these records can support station monitoring and maintenance prioritization.

### 5.2 Benchmark Query

An aggregation pipeline was created to:

1. Select valid status reports containing at least one disabled bicycle.
2. Sort observations by disabled-bike count in descending order.
3. Retrieve the ten reports with the highest disabled-bike counts.
4. Display station identifiers, disabled-bike counts and local timestamps.

The same aggregation pipeline was used for both execution strategies to ensure a consistent comparison.

### 5.3 Performance Before Indexing

The initial benchmark was executed using a forced collection scan.

MongoDB examined all 110,836 documents in the station status collection before returning ten qualifying results.

The execution plan contained the following stages:

- `COLLSCAN`: Scans the collection.
- `SORT`: Sorts reports according to disabled-bike count.
- `PROJECTION_SIMPLE`: Selects the required output fields.

The measured execution time was 531 milliseconds.

### 5.4 Index Creation

A descending index was created on the `num_bikes_disabled` field.

```javascript
db.station_status.createIndex(
    { num_bikes_disabled: -1 },
    { name: "idx_disabled_bikes" }
);
```

The descending index supports retrieval of high disabled-bike counts without requiring MongoDB to scan and sort the entire collection.

### 5.5 Performance After Indexing

The same aggregation pipeline was executed using the newly created index.

MongoDB examined only ten documents and ten index keys before returning ten qualifying results.

The measured execution time decreased to 18 milliseconds.

The indexed execution used a hint to explicitly select the disabled bikes index.

### 5.6 Performance Comparison

| Performance metric | Without index | With index |
| Execution time | 531 ms | 18 ms |
| Documents examined | 110,836 | 10 |
| Index keys examined | 0 | 10 |
| Results returned | 10 | 10 |
| Execution strategy | Collection scan | Index-based retrieval |

### 5.7 Performance Improvement Calculations

**Reduction in documents examined:**

(110,836 − 10) / 110,836 × 100 = 99.99%

**Reduction in execution time:**

(531 − 18) / 531 × 100 = 96.61%

**Execution speedup:**

531 / 18 = 29.5 times

### 5.8 Results and Analysis

The disabled bikes index significantly improved the efficiency of the tested aggregation.

The number of examined documents decreased from 110,836 to only 10, representing a reduction of approximately 99.99%.

The initial execution time decreased from 531 milliseconds to 18 milliseconds, corresponding to a 96.61% reduction and a measured speedup of 29.5 times.

Both execution strategies returned ten qualifying results.

The index reduces unnecessary document scanning and supports efficient retrieval of reports containing high disabled-bike counts.

These findings demonstrate the potential benefits of indexing frequently queried numerical fields, especially in collections containing large numbers of documents.

### 5.9 Repeated Performance Benchmark

The submitted JavaScript script also includes a benchmark that performs twenty executions using a forced collection scan and twenty executions using the disabled bikes index.

The benchmark calculates average execution times, percentage reductions and average speedup.

This additional procedure is provided to support reproducibility and reduce reliance on a single execution-time measurement.

The performance figures reported above are based on the confirmed initial before-and-after measurements. Execution times may vary according to system resources, caching, query planning and other operating conditions.

### 5.10 Index Explanation

A descending index on the disabled-bike count was created to optimize the retrieval of reports with high disabled-bike counts, reducing the number of documents examined and improving execution performance under the tested conditions.

## 6. MongoDB Requirements and Techniques

| Technique | Implementation |
| Aggregation pipelines | Q4, Q5 and index benchmark |
| Filtering with `$match` | Q4, Q5 and index benchmark |
| Grouping with `$group` | Q4 and Q5 |
| Conditional aggregation | Q4 |
| Collection JOIN using `$lookup` | Q4 |
| Average calculations using `$avg` | Q5 |
| Calculated fields | Q4 and Q5 |
| Timestamp processing | Q5 |
| Sorting and limiting | Index benchmark |
| Index creation | Index 1 |
| Execution statistics | Index 1 |
| Performance comparison | Index 1 |
| Repeated benchmark procedure | Index 1 |

## 7. Contribution to the Guiding Question

The guiding question concerns identifying opportunities for improving Citi Bike infrastructure and supporting sustainable transportation.

Q4 identifies stations that frequently experience unavailable docking spaces, helping identify potential locations for additional docking capacity or improved bike redistribution.

Q5 evaluates hourly availability patterns, providing insight into how operational conditions vary during the observation period.

Index 1 improves the efficiency of retrieving disabled-bike reports, supporting faster operational monitoring and maintenance analysis.

Together, these analyses help distinguish between infrastructure limitations, temporal availability patterns and operational maintenance concerns.

These findings should be combined with historical trip demand, geographic information and other station-level analyses before making final infrastructure recommendations.

## 8. Conclusion

MongoDB aggregation pipelines were successfully implemented to evaluate docking availability and hourly bike-sharing conditions.

The full-report analysis identified stations with persistent docking-space limitations, including Ocean Ave & New St, which recorded a full-report percentage of 97.73% across 44 observations.

The hourly analysis demonstrated relatively stable average bicycle and docking availability during the displayed afternoon hours, while also highlighting differences in observation counts.

The disabled bikes index significantly reduced the number of examined documents and improved the measured initial execution time from 531 milliseconds to 18 milliseconds.

These results demonstrate how MongoDB can support operational analysis, infrastructure assessment and efficient retrieval of bike-sharing data.

