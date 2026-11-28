import pandas as pd

def clean(df):
    df = df.copy()

    # Convert timestamps
    df['started_at'] = pd.to_datetime(df['started_at'])
    df['ended_at'] = pd.to_datetime(df['ended_at'])

    # Remove trips starting before January 2025
    df = df[df['started_at'] >= '2025-01-01'].copy()

    # Calculate duration
    df['duration_sec'] = (
        df['ended_at'] - df['started_at']
    ).dt.total_seconds()

    # Remove trips longer than 24 hours
    df = df[df['duration_sec'] <= 86400].copy()

    # Fix invalid start coordinates
    bad_start = (
        df['start_lat'].notna() &
        df['start_lng'].notna() &
        ~(
            df['start_lat'].between(40.45, 40.95) &
            df['start_lng'].between(-74.30, -73.65)
        )
    )

    # Fix invalid end coordinates
    bad_end = (
        df['end_lat'].notna() &
        df['end_lng'].notna() &
        ~(
            df['end_lat'].between(40.45, 40.95) &
            df['end_lng'].between(-74.30, -73.65)
        )
    )

    df.loc[bad_start, ['start_lat', 'start_lng']] = float('nan')
    df.loc[bad_end, ['end_lat', 'end_lng']] = float('nan')

    # Add time columns
    df['start_hour'] = df['started_at'].dt.hour
    df['start_weekday'] = df['started_at'].dt.day_name()
    df['start_date'] = df['started_at'].dt.date

    # Flag short round trips
    df['short_round_trip'] = (
    df['start_station_id'].notna() &
    df['end_station_id'].notna() &
    (df['start_station_id'] == df['end_station_id']) &
    (df['duration_sec'] < 120)
)

    return df
