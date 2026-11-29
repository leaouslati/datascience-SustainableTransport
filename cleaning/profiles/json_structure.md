# Citi Bike JSON Structure

- Both raw JSON sources contain data, last_updated, ttl and version fields.
- The data object contains a stations array.
- Station information includes station_id, short_name, name, coordinates and capacity.
- Station status contains bike availability, dock availability and operational status.
- The vehicle_types_available field is an embedded array containing vehicle_type_id and count.
- The station_id field links station information with station status records.
- The short_name field links station information with standardized historical trip station IDs.
- The cleaned snapshots preserve embedded arrays and include timestamps and report quality flags.
- Each vehicle_types_available entry is a small array of {vehicle_type_id, count}, kept as an embedded array in the cleaned JSON.
- Cleaned timestamps come in two forms: _utc fields end in Z, and _ny fields are America/New_York with a -0500 offset.