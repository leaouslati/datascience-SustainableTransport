"""
import_mongo.py 

Loads the two cleaned GBFS files into the `citibike` database:
    station_information   <- station_information_clean.csv   (2,519 documents)
    station_status        <- station_status_clean.json       (110,836 documents)

Before running: install Python, start MongoDB and install pymongo:
    py -m pip install pymongo

Run from the project root, as one line:
    py mongodb\import\import_mongo.py --info data\clean\stations\station_information_clean.csv --status data\clean\snapshots\station_status_clean.json

The script can be re-run: it drops and rebuilds both collections.
Optional: --uri "mongodb://localhost:27017"  --db citibike
"""
import argparse
import csv
import json
from datetime import datetime, timezone

from pymongo import ASCENDING, MongoClient

DATE_FORMAT = "%Y-%m-%dT%H:%M:%S.%fZ"          # e.g. 2026-11-28T22:16:30.000Z
STATUS_DATE_FIELDS = ["feed_updated_utc", "last_reported_utc", "snapshot_time_utc"]
BATCH_SIZE = 10_000


# ------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------
def clean(value):
    """Empty CSV cells become None; everything else is stripped text."""
    if value is None:
        return None
    value = value.strip()
    return value if value != "" else None


def to_bool(value):
    value = clean(value)
    if value is None:
        return None
    if value.lower() in ("true", "1", "yes"):
        return True
    if value.lower() in ("false", "0", "no"):
        return False
    raise ValueError(f"Unexpected Boolean value: {value}")


def to_float(value):
    value = clean(value)
    return float(value) if value is not None else None


def to_int(value):
    value = clean(value)
    return int(float(value)) if value is not None else None


def to_utc_date(value):
    """'2026-11-28T22:16:30.000Z' -> timezone-aware datetime (stored as BSON Date)."""
    if value is None:
        return None
    return datetime.strptime(value, DATE_FORMAT).replace(tzinfo=timezone.utc)


def pick(row, *names):
    """Return the first non-empty column among the possible header names."""
    for name in names:
        if name in row and clean(row[name]) is not None:
            return clean(row[name])
    return None


# ------------------------------------------------------------------
# station_information  (CSV -> documents)
# ------------------------------------------------------------------
def build_station_information(path):
    docs = []
    # Every column is read as text first, so IDs such as "6140.10" keep their zeros.
    with open(path, newline="", encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            docs.append({
                "station_id": clean(row["station_id"]),
                "name": clean(row["name"]),
                "short_name": clean(row["short_name"]),
                "lon": to_float(row["lon"]),
                "lat": to_float(row["lat"]),
                "region_id": clean(row["region_id"]),
                "capacity": to_int(row["capacity"]),
                "is_charging": to_bool(row.get("is_charging")),
                # the two CSV columns become ONE embedded sub-document
                "rental_uris": {
                    "android": pick(row, "rental_uris.android", "rental_uris_android", "android"),
                    "ios": pick(row, "rental_uris.ios", "rental_uris_ios", "ios"),
                },
                "zero_capacity_flag": to_bool(row.get("zero_capacity_flag")),
            })
    return docs


# ------------------------------------------------------------------
# station_status  (JSON array -> documents)
# ------------------------------------------------------------------
def build_station_status(path):
    with open(path, encoding="utf-8") as f:
        docs = json.load(f)
    for doc in docs:
        for field in STATUS_DATE_FIELDS:
            doc[field] = to_utc_date(doc.get(field))     # None stays None
    return docs


def insert_in_batches(collection, docs):
    for i in range(0, len(docs), BATCH_SIZE):
        collection.insert_many(docs[i:i + BATCH_SIZE])


# ------------------------------------------------------------------
# Main
# ------------------------------------------------------------------
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--info", required=True, help="station_information_clean.csv")
    parser.add_argument("--status", required=True, help="station_status_clean.json")
    parser.add_argument("--uri", default="mongodb://localhost:27017")
    parser.add_argument("--db", default="citibike")
    args = parser.parse_args()

    client = MongoClient(args.uri)
    db = client[args.db]

    print("Reading files ...")
    info_docs = build_station_information(args.info)
    status_docs = build_station_status(args.status)
    print(f"  station_information: {len(info_docs):,} documents read")
    print(f"  station_status:      {len(status_docs):,} documents read")

    print("Rebuilding collections ...")
    db.station_information.drop()
    db.station_status.drop()
    insert_in_batches(db.station_information, info_docs)
    insert_in_batches(db.station_status, status_docs)

    print("Creating unique indexes ...")
    db.station_information.create_index([("station_id", ASCENDING)], unique=True,
                                        name="uq_station_id")
    db.station_status.create_index([("station_id", ASCENDING), ("snapshot_time_utc", ASCENDING)],
                                   unique=True, name="uq_station_snapshot")

    # ---------------- verification ----------------
    print("\n=== CHECKS ===")
    n_info = db.station_information.count_documents({})
    n_status = db.station_status.count_documents({})
    print(f"station_information count: {n_info:,}  (expected 2,519)")
    print(f"station_status count:      {n_status:,}  (expected 110,836)")

    n_dates = db.station_status.count_documents({"snapshot_time_utc": {"$type": "date"}})
    print(f"snapshot_time_utc stored as Date: {n_dates:,}  (must equal the status count)")

    n_str_ids = db.station_information.count_documents(
        {"short_name": {"$type": "string"}, "region_id": {"$type": "string"}})
    print(f"short_name + region_id stored as String: {n_str_ids:,}  (must equal the info count)")

    n_nested = db.station_information.count_documents({"rental_uris": {"$type": "object"}})
    print(f"rental_uris stored as sub-document: {n_nested:,}")

    orphans = list(db.station_status.aggregate([
        {"$group": {"_id": "$station_id"}},
        {"$lookup": {"from": "station_information", "localField": "_id",
                     "foreignField": "station_id", "as": "info"}},
        {"$match": {"info": {"$size": 0}}},
        {"$count": "orphans"},
    ]))
    print(f"status stations with no station_information match: "
          f"{orphans[0]['orphans'] if orphans else 0}  (should be 0)")

    print("\nSample station_information document:")
    print(json.dumps(db.station_information.find_one({}, {"_id": 0}), indent=2))
    print("\nDone.")


if __name__ == "__main__":
    main()