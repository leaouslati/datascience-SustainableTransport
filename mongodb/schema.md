# MongoDB Document Schema

## 1. Overview

MongoDB is used to store and analyze Citi Bike station information and historical station availability snapshots.

The proposed database design consists of two collections:

| Collection | Source File | Expected Documents |
|---|---|---:|
| station_information | station_information_clean.csv | 2,519 |
| station_status | station_status_clean.json | 110,836 |

The collections are connected through the GBFS `station_id` field, forming a one-to-many relationship.

## 2. Station Information Collection

Collection name: `station_information`

Each document represents one bike-sharing station and contains its geographical information, capacity, identifiers and rental links.

### Field Schema

| Field | BSON Type | Description |
|---|---|---|
| _id | ObjectId | Unique MongoDB document identifier |
| station_id | String | Unique GBFS station identifier |
| name | String | Station name |
| short_name | String | Station code used for trip integration |
| lon | Double | Longitude |
| lat | Double | Latitude |
| region_id | String | Region identifier |
| capacity | Int | Total station capacity |
| is_charging | Boolean | Indicates charging availability |
| rental_uris | Object | Embedded rental links |
| rental_uris.android | String | Android rental URL |
| rental_uris.ios | String | iOS rental URL |
| zero_capacity_flag | Boolean | Indicates zero-capacity stations |

### Example Document

```json
{
    "station_id": "66dc292c-0aca-11e7-82f6-3863bb44ef7c",
    "name": "Broadway & W 41 St",
    "short_name": "6560.01",
    "lon": -73.98658032,
    "lat": 40.75513557,
    "region_id": "71",
    "capacity": 55,
    "is_charging": false,
    "rental_uris": {
        "android": "https://bkn.lft.to/lastmile_qr_scan",
        "ios": "https://bkn.lft.to/lastmile_qr_scan"
    },
    "zero_capacity_flag": false
}
```

## 3. Station Status Collection

Collection name: `station_status`

Each document represents the operational status of one station at a specific snapshot time.

The cleaned dataset contains 44 snapshots covering 2,519 stations, resulting in 110,836 station status records.

### Field Schema

| Field | BSON Type | Description |
|---|---|---|
| _id | ObjectId | Unique MongoDB document identifier |
| station_id | String | Reference to station information |
| num_bikes_available | Int | Available bikes |
| num_bikes_disabled | Int | Disabled bikes |
| num_docks_available | Int | Available docks |
| num_docks_disabled | Int | Disabled docks |
| is_installed | Int | Installation status (0 or 1) |
| is_renting | Int | Rental status (0 or 1) |
| is_returning | Int | Return status (0 or 1) |
| last_reported | Long | Original reporting Unix timestamp |
| vehicle_types_available | Array of Objects | Availability by vehicle type |
| num_ebikes_available | Int | Available electric bikes |
| snapshot_file | String | Source snapshot filename |
| snapshot_time | String | Original snapshot timestamp |
| feed_last_updated | Long | Original feed update Unix timestamp |
| num_scooters_available | Number or Null | Available scooters |
| num_scooters_unavailable | Number or Null | Unavailable scooters |
| feed_updated_utc | Date | Feed update time in UTC |
| feed_updated_ny | String | Feed update time in New York |
| invalid_report_flag | Boolean | Indicates an invalid reporting timestamp |
| last_reported_utc | Date or Null | Reporting time in UTC |
| last_reported_ny | String or Null | Reporting time in New York |
| report_age_minutes | Double or Null | Reporting delay in minutes |
| stale_report_flag | Boolean | Indicates reports older than 30 minutes |
| valid_report_flag | Boolean | Indicates a valid, non-stale report |
| snapshot_time_utc | Date | Snapshot collection time in UTC |
| snapshot_time_ny | String | Snapshot collection time in New York |

### Example Document

The following example uses values from the cleaned station status dataset. UTC timestamps are represented using MongoDB Extended JSON.

```json
{
    "station_id": "66dc4334-0aca-11e7-82f6-3863bb44ef7c",
    "num_bikes_available": 8,
    "num_bikes_disabled": 4,
    "num_docks_available": 16,
    "num_docks_disabled": 0,
    "is_installed": 1,
    "is_renting": 1,
    "is_returning": 1,
    "last_reported": 1795904088,
    "vehicle_types_available": [
        {
            "vehicle_type_id": "1",
            "count": 6
        },
        {
            "vehicle_type_id": "2",
            "count": 2
        }
    ],
    "num_ebikes_available": 2,
    "snapshot_file": "station_status_20261128_221630.json",
    "snapshot_time": "2026-11-28T22:16:30.000",
    "feed_last_updated": 1795904109,
    "num_scooters_available": 0.0,
    "num_scooters_unavailable": 0.0,
    "feed_updated_utc": {
        "$date": "2026-11-28T22:15:09.000Z"
    },
    "feed_updated_ny": "2026-11-28T17:15:09-0500",
    "invalid_report_flag": false,
    "last_reported_utc": {
        "$date": "2026-11-28T22:14:48.000Z"
    },
    "last_reported_ny": "2026-11-28T17:14:48-0500",
    "report_age_minutes": 0.35,
    "stale_report_flag": false,
    "valid_report_flag": true,
    "snapshot_time_utc": {
        "$date": "2026-11-28T22:16:30.000Z"
    },
    "snapshot_time_ny": "2026-11-28T17:16:30-0500"
}
```

### Important Note About Vehicle Availability

The `num_bikes_available`, `num_ebikes_available` and `vehicle_types_available` fields are retained as separate source measurements.

Their values may differ slightly in some records. Therefore, they should not be assumed to reconcile exactly. Queries should use `num_ebikes_available` for electric-bike availability and `vehicle_types_available` when analyzing availability by vehicle type.

## 4. Embedding vs. Referencing

The database uses a hybrid document model that combines embedding and referencing.

### 4.1 Embedding

The following structures are embedded within their parent documents:

- `rental_uris` in station_information.
- `vehicle_types_available` in station_status.

Rental URLs are embedded because they belong to a specific station and are typically accessed together with its information.

Vehicle availability is stored as an embedded array because the vehicle types and their counts belong to a specific station status observation.

Embedding these structures provides the following advantages:

- Reduces the need for additional collection lookups.
- Keeps related information within the same document.
- Simplifies queries involving rental links and vehicle availability.
- Supports flexible document structures.

### 4.2 Referencing

The station_information and station_status collections are linked using the common `station_id` field.

One station can have multiple status documents corresponding to different snapshot times.

Station information is stored separately because it changes less frequently than station availability. Embedding station metadata inside every status document would create unnecessary duplication.

Referencing provides the following advantages:

- Reduces data redundancy.
- Allows station metadata to be maintained independently.
- Supports the continuous insertion of new status records.
- Prevents individual station documents from growing indefinitely.
- Allows related information to be retrieved using MongoDB's `$lookup` operator.

The combination of embedding and referencing supports efficient storage, historical analysis and flexible querying.

## 5. Collection Relationship

```mermaid
erDiagram
    STATION_INFORMATION ||--o{ STATION_STATUS : "station_id"
    
    STATION_INFORMATION {
        string station_id
        string name
        string short_name
        double lat
        double lon
        int capacity
        object rental_uris
        boolean zero_capacity_flag
    }

    STATION_STATUS {
        string station_id
        date snapshot_time_utc
        int num_bikes_available
        int num_docks_available
        int num_ebikes_available
        array vehicle_types_available
        boolean stale_report_flag
        boolean valid_report_flag
    }
```

The relationship is logical and is not automatically enforced as a foreign key by MongoDB.

## 6. Data Types and Data Quality

The following rules are applied during the import implementation:

- Station IDs and short names are stored as strings to preserve their original identifiers.
- Latitude and longitude are stored as numeric values.
- UTC timestamps (`feed_updated_utc`, `last_reported_utc` and `snapshot_time_utc`) are converted to BSON Date values to support time-based queries.
- Original Unix timestamps are preserved.
- New York timestamp fields are retained as strings.
- Missing scooter counts and invalid reporting timestamps remain null rather than being replaced with zero.
- Scooter counts are stored as numeric values because the cleaned data contains decimal values as well as nulls.
- Data quality flags are preserved to support filtering and reliability analysis.
- Each station status document represents one station at one snapshot time.
- MongoDB generates an ObjectId for each document unless explicitly supplied.

The expected logical identifier for station information is `station_id`, while the combination of `station_id` and `snapshot_time_utc` identifies a station status observation.

Unique indexes will be created on these identifiers to prevent duplicate station records and duplicate station observations.

## 7. Design Justification

The selected document model separates relatively stable station metadata from frequently changing operational data.

This design supports analytical queries involving bicycle availability, docking capacity, electric bike distribution, station activity and reporting reliability.

MongoDB complements PostgreSQL by providing a flexible document-oriented structure for nested and time-dependent GBFS data.

The GBFS `station_id` connects the two MongoDB collections, while `short_name` supports integration with standardized trip station identifiers.

The January 2025 trip data and November 2026 availability snapshots represent different observation periods and should not be treated as simultaneous measurements.