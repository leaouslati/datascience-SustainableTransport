## Index 1 - Station capacity
Collection: `station_information`
Field: `capacity`
### Index creation
```javascript
db.station_information.createIndex(
  { capacity: -1 },
  { name: "idx_capacity" }
);
```
### Query tested
Q7 returns the top 10 stations with the highest docking capacity.
```javascript
db.station_information.find(
  { capacity: { $gt: 0 } },
  {
    _id: 0,
    station_id: 1,
    short_name: 1,
    name: 1,
    capacity: 1
  }
)
.sort({ capacity: -1 })
.limit(10)
.explain("executionStats");
```
### Before and after indexing
| Metric | Before | After |
|---|---:|---:|
| Scan type | COLLSCAN | IXSCAN |
| Documents examined | 2519 | 10 |
| Index keys examined | 0 | 10 |
| Documents returned | 10 | 10 |
| Execution time (ms) | 11 | 28 |
| Separate sorting stage | Yes | No |
### Analysis

Before creating the index, MongoDB performed a collection scan (`COLLSCAN`), examining all 2,519 documents and using a separate sorting stage to retrieve the top 10 stations.

After creating the descending index on `capacity`, MongoDB used an index scan (`IXSCAN`). It examined only 10 documents and 10 index keys, and no separate sorting stage was required because the index already supports the requested descending order.

The number of documents examined decreased by approximately **99.60%**, demonstrating a significant improvement in query efficiency.

However, execution time increased from 11 ms to 28 ms in this particular test. Execution time can vary due to caching, query planning, and system activity. Therefore, although the index reduced the amount of data examined and eliminated the separate sorting stage, it did not demonstrate a faster execution time in this test.



## Index 2 -- Disabled Bikes

**Collection:** `station_status`\
**Field:** `num_bikes_disabled`

### Index creation

``` javascript
db.station_status.createIndex(
  { num_bikes_disabled: -1 },
  { name: "idx_disabled_bikes" }
);
```

### Query tested

The aggregation query retrieves the 10 valid reports with the highest
numbers of disabled bikes.

``` javascript
db.station_status.aggregate([
  {
    $match: {
      valid_report_flag: true,
      num_bikes_disabled: { $gt: 0 }
    }
  },
  {
    $sort: {
      num_bikes_disabled: -1
    }
  },
  { $limit: 10 },
  {
    $project: {
      _id: 0,
      station_id: 1,
      num_bikes_disabled: 1,
      feed_updated_ny: 1
    }
  }
]).explain("executionStats");
```

### Before and after indexing

  Metric                    Before    After
  --------------------- ---------- --------
  Scan type               COLLSCAN   IXSCAN
  Documents examined       110,836       10
  Index keys examined            0       10
  Documents returned            10       10
  Execution time (ms)          531       18

### Analysis

Before creating the index, MongoDB performed a collection scan
(`COLLSCAN`), examining all 110,836 documents to identify the reports
with the highest numbers of disabled bikes.

After creating the descending index on `num_bikes_disabled`, MongoDB
used an index scan (`IXSCAN`). It examined only 10 documents and 10
index keys to retrieve the top 10 reports.

The number of documents examined decreased by approximately **99.99%**,
while execution time decreased from 531 ms to 18 ms in this test,
representing an approximately **29.5× speedup**.

This demonstrates that the index significantly reduced the amount of
data examined and improved query performance.


