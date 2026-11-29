import pandas as pd


def clean(df):

    non_public_ids = [
        'SYS016',
        'SYS018',
        'SYS033',
        'SYS038',
        'LA Metro Demo 1',
        'Lab - NYC - Monolith',
        'Shop Morgan'
    ]

    # Identify non-public trips
    system_test = (
        df['start_station_id'].isin(non_public_ids) |
        df['end_station_id'].isin(non_public_ids)
    )

    # Construct station reference
    reference = pd.concat([
        df[['start_station_name', 'start_station_id']]
        .rename(columns={
            'start_station_name': 'station_name',
            'start_station_id': 'station_id'
        }).drop_duplicates(),

        df[['end_station_name', 'end_station_id']]
        .rename(columns={
            'end_station_name': 'station_name',
            'end_station_id': 'station_id'
        }).drop_duplicates()

    ], ignore_index=True).dropna().drop_duplicates()

    reference = reference[
        reference['station_id'].str.strip().ne('') &
        reference['station_name'].str.strip().ne('')
    ]

    # Identify unique station name matches
    id_counts = reference.groupby(
        'station_name'
    )['station_id'].nunique()

    unique_names = id_counts[id_counts == 1].index

    mapping = (
        reference[
            reference['station_name'].isin(unique_names) &
            ~reference['station_id'].isin(non_public_ids)
        ]
        .drop_duplicates('station_name')
        .set_index('station_name')['station_id']
    )

    # Remove non-public trips
    df = df.loc[~system_test].copy()

    # Recover missing end station IDs
    missing_end = (
        df['end_station_id'].isna() |
        df['end_station_id'].str.strip().eq('')
    ).fillna(False)

    recoverable = (
        missing_end &
        df['end_station_name'].isin(mapping.index)
    )

    df['end_station_id_recovered'] = recoverable

    df.loc[recoverable, 'end_station_id'] = (
        df.loc[recoverable, 'end_station_name'].map(mapping)
    )

    # Flag unresolved missing station IDs
    df['missing_start_station'] = (
        df['start_station_id'].isna() |
        df['start_station_id'].str.strip().eq('')
    ).fillna(False)

    df['missing_end_station'] = (
        df['end_station_id'].isna() |
        df['end_station_id'].str.strip().eq('')
    ).fillna(False)

    # Geographical flags
    df['jersey_city_trip'] = (
        df['start_station_id'].str.startswith('JC', na=False) |
        df['end_station_id'].str.startswith('JC', na=False)
    )

    df['hoboken_trip'] = (
        df['start_station_id'].str.startswith('HB', na=False) |
        df['end_station_id'].str.startswith('HB', na=False)
    )

    df['new_jersey_trip'] = (
        df['jersey_city_trip'] |
        df['hoboken_trip']
    )

    return df
