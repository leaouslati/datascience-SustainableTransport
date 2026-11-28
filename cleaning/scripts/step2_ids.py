
import pandas as pd

def clean(df):
    df = df.copy()

    id_cols = [
        'start_station_id',
        'end_station_id'
    ]

    name_cols = [
        'start_station_name',
        'end_station_name'
    ]

    # 1. Fix IDs with one decimal digit
    for col in id_cols:
        df[col] = df[col].astype('string')

        df[col] = df[col].str.replace(
            r'^(\d+\.\d)$',
            r'\g<1>0',
            regex=True
        )

    # 2. Remove spaces and trailing underscores
    for col in id_cols:
        df[col] = (
            df[col]
            .str.strip()
            .str.rstrip('_')
            .str.strip()
            .str.replace(
                r'^(\d+\.\d)$',
                r'\g<1>0',
                regex=True
            )
        )

    # 3. Fix double spaces in station names
    for col in name_cols:
        df[col] = df[col].str.replace(
            r' {2,}', ' ', regex=True
        )

    # 4. Fix the four inconsistent station names
    name_mapping = {
        '6873.01': '34 Ave & Vernon Blvd',
        '7851.04': '5 Ave & W 139 St',
        '8226.07': 'W 168 St & Ft Washington Ave',
        '8358.03': 'W 180 St & Ft Washington Ave'
    }

    for prefix in ['start', 'end']:
        id_col = prefix + '_station_id'
        name_col = prefix + '_station_name'

        corrected = df[id_col].map(name_mapping)

        df[name_col] = corrected.fillna(
            df[name_col]
        )

    return df
