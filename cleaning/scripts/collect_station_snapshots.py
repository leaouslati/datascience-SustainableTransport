
import json
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parents[2]

INFO_URL = (
    "https://gbfs.lyft.com/gbfs/2.3/bkn/en/"
    "station_information.json"
)

STATUS_URL = (
    "https://gbfs.lyft.com/gbfs/2.3/bkn/en/"
    "station_status.json"
)

INFO_DIR = BASE_DIR / "data/raw/station_information"
STATUS_DIR = BASE_DIR / "data/raw/station_status_snapshots"


def collect_json(url, output_dir, prefix):
    output_dir.mkdir(parents=True, exist_ok=True)

    # Record when we collected the feed (UTC)
    collected_at = datetime.now(timezone.utc)
    timestamp = collected_at.strftime("%Y%m%d_%H%M%S")

    request = urllib.request.Request(
        url,
        headers={"User-Agent": "SustainableTransportStudentProject/1.0"}
    )

    with urllib.request.urlopen(request, timeout=15) as response:
        raw_data = response.read()

    # Validate JSON without modifying the original response
    data = json.loads(raw_data)

    filename = f"{prefix}_{timestamp}.json"
    output_path = output_dir / filename

    # Save the original JSON response
    output_path.write_bytes(raw_data)

    print(f"Saved: {output_path}")
    print(f"Collected at (UTC): {collected_at.isoformat()}")
    print(f"Feed last_updated: {data.get('last_updated')}")


if __name__ == "__main__":

    # Collect station information only once
    existing_info = list(INFO_DIR.glob("*.json"))

    if not existing_info:
        print("Collecting station information...")
        collect_json(INFO_URL, INFO_DIR, "station_information")
    else:
        print("Station information already exists. Skipping.")

    # Collect a new station status snapshot
    print("\nCollecting station status snapshot...")
    collect_json(STATUS_URL, STATUS_DIR, "station_status")