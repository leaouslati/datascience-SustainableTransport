## Index 2 - Station capacity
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
Before creating the index, MongoDB scanned all 2519 documents and sorted the matching results. After creating the index, MongoDB examined only 10 documents and 10 index keys.
The number of documents examined decreased by 99.60%, and a separate sorting stage was no longer needed.
The execution time increased from 11 ms to 28 ms in this test. Execution time can vary depending on query planning, caching and system activity. Although this test did not show a reduction in execution time, the index reduced the number of documents examined significantly.
