# PostgreSQL — Station Demand Analysis

**Project:** Citi Bike NYC — Sustainable Transport  
**Course:** CSC463  
**Contributor:** Mayar Kassar  
**Assigned tasks:** Q3, Q4 and Q7

## 1. Introduction

The objective of this analysis is to identify patterns in Citi Bike usage that can support decisions regarding future bike-sharing station locations and infrastructure expansion.

PostgreSQL was used to analyze historical trip records from January 2025, focusing on station imbalances, popular travel connections and casual rider demand.

## 2. Database Overview

The PostgreSQL database contains three relational tables:

| Table | Number of records |
| calendar_day | 31 |
| station | 2,176 |
| trip | 2,123,673 |

The tables are connected using primary and foreign keys, ensuring data integrity and enabling station-level trip analysis.

## 3. Q3 — Stations with the Largest Departure-Arrival Imbalance

### Objective

Identify the ten stations with the largest absolute difference between bike departures and arrivals.

### Methodology

Common Table Expressions (CTEs) were used to calculate departure and arrival counts separately. LEFT JOIN operations combined these counts with station information.

The net imbalance was calculated as departures minus arrivals. The ABS() function was used to measure the magnitude of the imbalance, regardless of whether it was positive or negative.

The RANK() window function ranked stations according to their absolute imbalance.

### Results and Analysis

The query successfully returned ten stations in 1.734 seconds.

Stations with large positive imbalances may experience bike shortages, whereas stations with large negative imbalances may experience bike accumulation.

These findings can support bike redistribution decisions and help identify locations requiring further infrastructure assessment.

### SQL Techniques

- Common Table Expressions (CTEs)
- Multiple JOIN operations
- GROUP BY
- COUNT()
- COALESCE()
- ABS()
- RANK() window function

## 4. Q4 — Most Popular Routes Between Stations

### Objective

Identify the ten most frequently used routes between distinct Citi Bike stations.

### Methodology

The trip table was joined twice with the station table to retrieve both departure and destination station names.

Trips were grouped according to their departure and destination stations, and the total number of trips was calculated for each route.

Trips starting and ending at the same station were excluded. Routes were treated as directional connections.

### Results and Analysis

The query identifies frequently used travel connections within the Citi Bike network.

High-demand routes may indicate areas where additional docking infrastructure or improved station coverage could support existing travel patterns.

### SQL Techniques

- Multiple JOIN operations
- Table aliases
- WHERE
- GROUP BY
- COUNT()
- ORDER BY
- LIMIT

## 5. Q7 — Casual Rider Percentage by Station

### Objective

Identify stations with the highest percentages of casual riders, considering only stations with at least 100 departures.

### Methodology

The trip and station tables were joined to retrieve departure station information.

Conditional aggregation was used to calculate the number of casual and member departures at each station.

The casual rider percentage was calculated by dividing casual departures by total departures and multiplying by 100.

The HAVING clause excluded stations with fewer than 100 departures to ensure more meaningful comparisons.

### Results and Analysis

The query returned 1,865 qualifying stations in 0.536 seconds.

Out of 2,176 stations, 311 did not meet the minimum departure requirement.

Southpoint Park appeared at the top of the casual rider percentage ranking, followed by 100 St & 37 Ave and Central Park S & 6 Ave.

These results help identify locations with relatively high non-member usage, which could be relevant when evaluating bike-sharing services for occasional users.

### SQL Techniques

- JOIN
- GROUP BY
- HAVING
- Conditional aggregation using FILTER
- COUNT()
- ROUND()
- ORDER BY

## 6. SQL Requirements Covered

| Requirement | Implementation |
| Multiple JOIN operations | Q3 and Q4 |
| GROUP BY | Q3, Q4 and Q7 |
| HAVING | Q7 |
| Common Table Expression | Q3 |
| Window function | Q3 — RANK() |
| Aggregate functions | All three queries |

## 7. Conclusion

The PostgreSQL analysis identifies important patterns in historical Citi Bike usage.

Departure-arrival imbalances highlight potential redistribution needs, popular routes reveal frequently used travel connections, and casual rider percentages provide insight into non-member demand.

These findings can contribute to future station expansion recommendations when combined with operational availability, existing capacity and geographic information.

## 8. Source Code

The complete commented SQL queries are available in [queries_person4.sql](../sql/queries_person4.sql).