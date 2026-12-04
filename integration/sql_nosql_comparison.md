## MongoDB

MongoDB was easier to use for storing and analyzing the GBFS station information and status snapshots because of their semi-structured nature. It allowed us to keep nested data without creating additional tables.

For example, we stored `rental_uris` as an embedded sub-document and `vehicle_types_available` as an array. Using `$unwind` made it easier to analyze the availability of different bike types. MongoDB was also flexible when handling missing values and optional fields.

The aggregation pipeline helped us calculate the average number of disabled bikes and identify stations with stale reports. We also tested a capacity index using `explain()`. The number of documents examined decreased from 2,519 to 10 (99.60%), although execution time did not decrease in this test.

One difficulty was combining data from different collections using `$lookup`. Unlike PostgreSQL, MongoDB does not enforce foreign key relationships, so we had to verify that station identifiers matched correctly.

We chose MongoDB because station information contains nested fields and station status snapshots represent repeated observations over time. Its flexible document structure made storing and analyzing this data more convenient.

Related files: `schema.md`, `import_mongo.py`, `queries.js`, and `index_analysis.md`.
