"""
Phase 4 - Integration: Where would new bike-share stations be used most?

PostgreSQL : demand per station (January 2025 trips, view v_station_demand)
MongoDB    : how often each station was empty or full (GBFS snapshots)
Shared key : PostgreSQL station.station_id = MongoDB station_information.short_name

Before running (once):  py -m pip install pandas psycopg2-binary pymongo
Run from the project root:  py integration\\integration.py
"""
from getpass import getpass

import pandas as pd
import psycopg2
from pymongo import MongoClient

TOP_DEMAND = 100    # "busy station" = among the 100 highest total activity
MIN_REPORTS = 30    # same minimum as MongoDB query Q2


# 1. Result from PostgreSQL: demand per station
def get_demand():
    conn = psycopg2.connect(host="localhost", dbname="citibike", user="postgres",
                            password=getpass("PostgreSQL password: "))
    with conn, conn.cursor() as cur:
        cur.execute("""
            SELECT station_id, station_name, lat, lng,
                   departures, arrivals, total_activity, net_imbalance, demand_rank
            FROM v_station_demand
        """)
        columns = [c[0] for c in cur.description]
        df = pd.DataFrame(cur.fetchall(), columns=columns)
    conn.close()
    df[["lat", "lng"]] = df[["lat", "lng"]].astype(float)
    return df


# 2. Result from MongoDB: empty / full reports per station
def get_availability(db):
    pipeline = [
        {"$match": {"valid_report_flag": True, "is_installed": 1,
                    "is_renting": 1, "is_returning": 1}},
        {"$group": {
            "_id": "$station_id",
            "reports": {"$sum": 1},
            "empty": {"$sum": {"$cond": [{"$eq": ["$num_bikes_available", 0]}, 1, 0]}},
            "full": {"$sum": {"$cond": [{"$eq": ["$num_docks_available", 0]}, 1, 0]}},
            # $or counts a report once, even if it has no bikes AND no docks
            "empty_or_full": {"$sum": {"$cond": [{"$or": [
                {"$eq": ["$num_bikes_available", 0]},
                {"$eq": ["$num_docks_available", 0]}]}, 1, 0]}},
        }},
        {"$match": {"reports": {"$gte": MIN_REPORTS}}},
        # $lookup brings short_name, which is the key PostgreSQL uses
        {"$lookup": {"from": "station_information", "localField": "_id",
                     "foreignField": "station_id", "as": "info"}},
        {"$unwind": "$info"},
        {"$project": {"_id": 0, "short_name": "$info.short_name",
                      "capacity": "$info.capacity",
                      "reports": 1, "empty": 1, "full": 1, "empty_or_full": 1}},
    ]
    df = pd.DataFrame(list(db.station_status.aggregate(pipeline)))
    return df.dropna(subset=["short_name"])


# 3. Combine the two results on the shared key
def combine(demand, availability):
    df = demand.merge(availability, left_on="station_id", right_on="short_name",
                      how="inner", validate="one_to_one")
    df["pct_empty"] = (100 * df["empty"] / df["reports"]).round(1)
    df["pct_full"] = (100 * df["full"] / df["reports"]).round(1)
    df["pct_empty_or_full"] = (100 * df["empty_or_full"] / df["reports"]).round(1)
    return df.drop(columns=["short_name", "empty", "full", "empty_or_full"])


# 4. Answer: busy stations that are most often empty or full
def top_candidates(combined):
    busy = combined[combined["demand_rank"] <= TOP_DEMAND]
    return busy.sort_values(["pct_empty_or_full", "total_activity"],
                            ascending=False).head(10)


def main():
    demand = get_demand()
    client = MongoClient("mongodb://localhost:27017")
    availability = get_availability(client["citibike"])

    combined = combine(demand, availability)
    top10 = top_candidates(combined)

    print(f"\nPostgreSQL stations:           {len(demand):,}")
    print(f"MongoDB stations (30+ reports): {len(availability):,}")
    print(f"Matched on the shared key:      {len(combined):,}")

    print("\nTop 10 areas for a new station:\n")
    print(top10[["station_id", "station_name", "total_activity", "demand_rank",
                 "pct_empty", "pct_full", "pct_empty_or_full"]].to_string(index=False))

    combined.to_csv("integration/station_integrated.csv", index=False)
    top10.to_csv("integration/top10_candidates.csv", index=False)
    print("\nSaved: integration/station_integrated.csv and integration/top10_candidates.csv")


if __name__ == "__main__":
    main()
