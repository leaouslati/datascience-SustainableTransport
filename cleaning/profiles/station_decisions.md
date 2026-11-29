# Station Cleaning Decisions

## Non-public stations
- Removed: 327 trips.
- Justification: System, maintenance and test stations
  are excluded from public bike-sharing demand analysis.

## New Jersey stations
- Retained and flagged: 159 trips.
- Jersey City: 83 trips.
- Hoboken: 76 trips.
- Justification: Preserve valid trips while allowing
  geographical filtering.

## Missing start station IDs
- Retained and flagged: 564 trips.
- Justification: Preserve useful trip information
  without assigning unsupported station IDs.

## Missing end station IDs
- Before recovery: 4,035.
- Successfully recovered: 347.
- Remaining missing and flagged: 3,688.
- Justification: Recovery uses exact station names
  associated with one unique standardized ID.

## Overlapping issues
- 92 trips initially had both station IDs missing.
- No other overlaps were detected among the
  investigated groups before station cleaning.

## Station reference table
- Unique stations: 2,176.
- Duplicate IDs: 0.
- Missing values: 0.
- Coordinates standardized to six decimal places.
- Most frequent valid coordinate pairs selected.

## Count discrepancies
The initial project assessment reported 326 non-public
trips. The standardized station ID classification
identified 327. The one-trip difference remains
unconfirmed.

Missing end IDs decreased from 4,322 to 4,035 during
upstream time and duration cleaning.

## Limitations
Recovered station IDs do not imply recovered trip
coordinates. Records with unresolved station IDs
should be excluded from analyses requiring those IDs.

## Final results
- Trips before station cleaning: 2,124,000.
- Trips removed: 327.
- Final trips: 2,123,673.
- Station IDs recovered: 347.
- Reusable cleaning function validated successfully.
