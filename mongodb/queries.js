
// Run in mongosh:  use citibike
//
// Data notes:
//  - The 44 snapshots were taken on Saturday, November 28, 2026, between
//    08:49 and 17:16 New York time. They represent weekend availability,
//    not typical weekday availability.
//  - station_information contains station details, while station_status
//    contains availability snapshots. Both collections are connected
//    through station_id.
// ============================================================


// ------------------------------------------------------------
// Q1 -- Find empty or full stations
// Identifies stations that had no available bikes or no available docks during the final
// snapshot period, starting at 16:00 New York time. This helps identify locations where
// bikes or return spaces were unavailable.
// ------------------------------------------------------------
db.station_status.find(
  {
    snapshot_time_utc: { $gte: ISODate("2026-11-28T21:00:00Z") },
    valid_report_flag: true,
    is_installed: 1,
    is_renting: 1,
    $or: [
      { num_bikes_available: 0 },
      { num_docks_available: 0 }
    ]
  },
  {
    _id: 0,
    station_id: 1,
    snapshot_time_utc: 1,
    num_bikes_available: 1,
    num_docks_available: 1
  }
)
.sort({ snapshot_time_utc: -1 })
.limit(20)
.forEach(printjson);


// ------------------------------------------------------------
// Q2 -- Rank stations by empty reports
// Ranks stations according to how frequently they had zero available bikes. It also
// retrieves the station name and short name from station_information, so the results can be
// identified and connected to PostgreSQL station IDs. A high percentage of empty reports may
// indicate a possible supply-demand imbalance.
// ------------------------------------------------------------
db.station_status.aggregate([
  {
    $match: {
      valid_report_flag: true,
      is_installed: 1,
      is_renting: 1
    }
  },
  {
    $group: {
      _id: "$station_id",
      reports: { $sum: 1 },
      empty: {
        $sum: {
          $cond: [{ $eq: ["$num_bikes_available", 0] }, 1, 0]
        }
      }
    }
  },
  { $match: { reports: { $gte: 30 } } },
  {
    $lookup: {
      from: "station_information",
      localField: "_id",
      foreignField: "station_id",
      as: "station"
    }
  },
  { $unwind: "$station" },
  {
    $project: {
      _id: 0,
      station_id: "$_id",
      short_name: "$station.short_name",
      name: "$station.name",
      reports: 1,
      pct_empty: {
        $round: [
          { $multiply: [{ $divide: ["$empty", "$reports"] }, 100] },
          1
        ]
      }
    }
  },
  { $sort: { pct_empty: -1 } },
  { $limit: 15 }
]).forEach(printjson);


// ------------------------------------------------------------
// Q3 -- Compare vehicle availability by hour
// Compares classic bikes and e-bikes throughout the day by calculating the percentage of
// station reports where each vehicle type had zero available vehicles. This helps identify
// whether one vehicle type experienced availability shortages more frequently.
// ------------------------------------------------------------
db.station_status.aggregate([
  {
    $match: {
      valid_report_flag: true,
      is_installed: 1,
      is_renting: 1
    }
  },
  { $unwind: "$vehicle_types_available" },
  {
    $group: {
      _id: {
        type: "$vehicle_types_available.vehicle_type_id",
        hour: {
          $hour: {
            date: "$snapshot_time_utc",
            timezone: "America/New_York"
          }
        }
      },
      reports: { $sum: 1 },
      zero_reports: {
        $sum: {
          $cond: [
            { $eq: ["$vehicle_types_available.count", 0] },
            1,
            0
          ]
        }
      }
    }
  },
  {
    $project: {
      _id: 0,
      vehicle_type: "$_id.type",
      hour: "$_id.hour",
      reports: 1,
      pct_zero: {
        $round: [
          { $multiply: [{ $divide: ["$zero_reports", "$reports"] }, 100] },
          1
        ]
      }
    }
  },
  { $sort: { vehicle_type: 1, hour: 1 } }
]).forEach(printjson);




// Q6 - Shows the top 10 stations with the highest average number of disabled bikes.

db.station_status.aggregate([
  {
    $match: {
      valid_report_flag: true,
      is_installed: 1
    }
  },
  {
    $group: {
      _id: "$station_id",
      reports: { $sum: 1 },
      avg_disabled_bikes: { $avg: "$num_bikes_disabled" }
    }
  },
  {
    $lookup: {
      from: "station_information",
      localField: "_id",
      foreignField: "station_id",
      as: "station"
    }
  },
  { $unwind: "$station" },
  {
    $project: {
      _id: 0,
      station_id: "$_id",
      short_name: "$station.short_name",
      name: "$station.name",
      reports: 1,
      avg_disabled_bikes: {
        $round: ["$avg_disabled_bikes", 2]
      }
    }
  },
  { $sort: { avg_disabled_bikes: -1, station_id: 1 } },
  { $limit: 10 }
]).forEach(printjson);


// Q7 - Shows the 10 stations with the highest docking capacity.

db.station_information.find(
  { capacity: { $gt: 0 } },
  {
    _id: 0,
    station_id: 1,
    short_name: 1,
    name: 1,
    capacity: 1
  }
)
.sort({ capacity: -1 })
.limit(10)
.forEach(printjson);


// Q8 - Shows the 10 stations with the longest reporting delays.

db.station_status.aggregate([
  { $match: { stale_report_flag: true } },
  {
    $group: {
      _id: "$station_id",
      stale_reports: { $sum: 1 },
      max_delay_minutes: { $max: "$report_age_minutes" }
    }
  },
  {
    $lookup: {
      from: "station_information",
      localField: "_id",
      foreignField: "station_id",
      as: "station"
    }
  },
  { $unwind: "$station" },
  {
    $project: {
      _id: 0,
      station_id: "$_id",
      name: "$station.name",
      stale_reports: 1,
      max_delay_minutes: {
        $round: ["$max_delay_minutes", 2]
      }
    }
  },
  { $sort: { max_delay_minutes: -1, station_id: 1 } },
  { $limit: 10 }
]).forEach(printjson);



