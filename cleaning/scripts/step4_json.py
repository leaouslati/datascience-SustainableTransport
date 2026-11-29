
import pandas as pd
import json
from pathlib import Path

STALE_THRESHOLD_MINUTES = 30


def clean_station_information(file_path):
    with open(file_path, "r", encoding="utf-8") as f:
        data = json.load(f)

    df = pd.json_normalize(data["data"]["stations"])

    df["region_id"] = df["region_id"].fillna("Unknown")
    df["zero_capacity_flag"] = df["capacity"] == 0

    return df


def load_snapshots(snapshot_dir):
    snapshot_files = sorted(
        Path(snapshot_dir).glob("*.json")
    )

    all_records = []

    for file in snapshot_files:
        with open(file, "r", encoding="utf-8") as f:
            data = json.load(f)

        snapshot_time = pd.to_datetime(
            file.stem.replace("station_status_", ""),
            format="%Y%m%d_%H%M%S"
        )

        for station in data["data"]["stations"]:
            record = station.copy()
            record["snapshot_file"] = file.name
            record["snapshot_time"] = snapshot_time
            record["feed_last_updated"] = data["last_updated"]

            all_records.append(record)

    return pd.DataFrame(all_records)


def clean_snapshots(df):
    df = df.copy(deep=True)

    df["feed_updated_utc"] = pd.to_datetime(
        df["feed_last_updated"], unit="s", utc=True
    )

    df["feed_updated_ny"] = (
        df["feed_updated_utc"]
        .dt.tz_convert("America/New_York")
    )

    df["invalid_report_flag"] = (
        df["last_reported"] == 86400
    )

    df["last_reported_utc"] = pd.to_datetime(
        df["last_reported"], unit="s", utc=True
    )

    df.loc[
        df["invalid_report_flag"],
        "last_reported_utc"
    ] = pd.NaT

    df["last_reported_ny"] = (
        df["last_reported_utc"]
        .dt.tz_convert("America/New_York")
    )

    df["report_age_minutes"] = (
        df["feed_updated_utc"] -
        df["last_reported_utc"]
    ).dt.total_seconds() / 60

    df["stale_report_flag"] = (
        df["report_age_minutes"] >
        STALE_THRESHOLD_MINUTES
    )

    df["valid_report_flag"] = (
        ~df["invalid_report_flag"] &
        ~df["stale_report_flag"] &
        df["report_age_minutes"].notna() &
        (df["report_age_minutes"] >= 0)
    )

    df["snapshot_time_utc"] = (
        df["snapshot_time"].dt.tz_localize("UTC")
    )

    df["snapshot_time_ny"] = (
        df["snapshot_time_utc"]
        .dt.tz_convert("America/New_York")
    )

    for c in ['feed_updated_ny', 'snapshot_time_ny', 'last_reported_ny']:
      df[c] = df[c].dt.strftime('%Y-%m-%dT%H:%M:%S%z')

    return df


def match_station_ids(mapping_path, station_info):
    mapping = pd.read_csv(mapping_path, dtype=str)

    trip_ids = set(
        mapping["new_id"].dropna().astype(str)
    )

    short_names = set(
        station_info["short_name"].dropna().astype(str)
    )

    matched = trip_ids & short_names
    unmatched = trip_ids - short_names

    match_summary = pd.DataFrame({
        "metric": [
            "Distinct trip station IDs",
            "Matched IDs",
            "Unmatched IDs",
            "Match percentage"
        ],
        "value": [
            len(trip_ids),
            len(matched),
            len(unmatched),
            round(len(matched) / len(trip_ids) * 100, 2)
        ]
    })

    unmatched_df = pd.DataFrame({
        "station_id": sorted(unmatched)
    })

    return match_summary, unmatched_df
