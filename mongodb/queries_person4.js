// Q6: Average Disabled Bikes by Station
// Identify stations with the highest average number
// of disabled bikes across valid status reports.

db.station_status.aggregate([

    // Keep only valid reports with numeric disabled-bike counts.
    {
        $match: {
            valid_report_flag: true,
            num_bikes_disabled: { $type: "number" }
        }
    },

    // Group reports by station and calculate the average.
    {
        $group: {
            _id: "$station_id",
            avg_disabled_bikes: {
                $avg: "$num_bikes_disabled"
            },
            total_reports: { $sum: 1 }
        }
    },

    // Join with station_information to retrieve station names.
    {
        $lookup: {
            from: "station_information",
            localField: "_id",
            foreignField: "station_id",
            as: "station"
        }
    },

    // Extract the matched station document from the array.
    {
        $unwind: "$station"
    },

    // Select the output fields and round the average.
    {
        $project: {
            _id: 0,
            station_id: "$_id",
            station_name: "$station.name",
            avg_disabled_bikes: {
                $round: ["$avg_disabled_bikes", 2]
            },
            total_reports: 1
        }
    },

    // Sort from the highest average to the lowest.
    {
        $sort: {
            avg_disabled_bikes: -1,
            station_id: 1
        }
    }

]);

// This aggregation calculates the average number of disabled bikes per station across valid status reports, identifying potential maintenance issues and reduced bike availability.

// =====================================================
// Q7: Top 10 Stations by Docking Capacity
// Purpose: Identify stations with the largest existing
// docking capacities in the Citi Bike network.
// =====================================================

db.station_information.aggregate([

    // Stage 1: Exclude stations with zero docking capacity.
    {
        $match: {
            capacity: { $gt: 0 }
        }
    },

    // Stage 2: Sort stations by capacity in descending order.
    // Use station_id to break ties.
    {
        $sort: {
            capacity: -1,
            station_id: 1
        }
    },

    // Stage 3: Keep only the 10 highest-capacity stations.
    {
        $limit: 10
    },

    // Stage 4: Display only the relevant station information.
    // Hide MongoDB's automatically generated _id field.
    {
        $project: {
            _id: 0,
            station_id: 1,
            station_name: "$name",
            capacity: 1,
            lat: 1,
            lon: 1
        }
    }

]);
//This aggregation identifies the ten stations with the highest docking capacities, highlighting areas with the greatest existing bike-sharing infrastructure and providing a basis for evaluating future station expansion.

// =====================================================
// Q8: Stations with Stale Status Reports
// Purpose: Identify stations with outdated status
// reports and calculate their stale-report percentages.
// =====================================================

db.station_status.aggregate([

    // Stage 1: Group all status reports by station.
    {
        $group: {
            _id: "$station_id",

            // Count all collected reports for each station.
            total_reports: {
                $sum: 1
            },

            // Count only reports marked as stale.
            // If stale_report_flag is true, add 1.
            // Otherwise, add 0.
            stale_reports: {
                $sum: {
                    $cond: [
                        {
                            $eq: [
                                "$stale_report_flag",
                                true
                            ]
                        },
                        1,
                        0
                    ]
                }
            }
        }
    },

    // Stage 2: Keep only stations with at least
    // one stale status report.
    {
        $match: {
            stale_reports: { $gt: 0 }
        }
    },

    // Stage 3: Join with station_information
    // to retrieve the station name.
    {
        $lookup: {
            from: "station_information",
            localField: "_id",
            foreignField: "station_id",
            as: "station"
        }
    },

    // Stage 4: Extract the matched station document.
    {
        $unwind: "$station"
    },

    // Stage 5: Select the relevant output fields
    // and calculate the stale-report percentage.
    {
        $project: {
            _id: 0,
            station_id: "$_id",
            station_name: "$station.name",
            total_reports: 1,
            stale_reports: 1,

            // Divide stale reports by total reports,
            // multiply by 100 and round to 2 decimals.
            stale_percentage: {
                $round: [
                    {
                        $multiply: [
                            {
                                $divide: [
                                    "$stale_reports",
                                    "$total_reports"
                                ]
                            },
                            100
                        ]
                    },
                    2
                ]
            }
        }
    },

    // Stage 6: Sort stations from the highest
    // stale-report percentage to the lowest.
    {
        $sort: {
            stale_percentage: -1,
            station_id: 1
        }
    }

]);
// Count all status reports marked as stale.
db.station_status.countDocuments({
    stale_report_flag: true
});

// The results reveal that several stations have a stale-report percentage of 100%, indicating persistent data-reporting issues throughout the observation period. Overall, 1.95% of all collected status reports were classified as stale.

//for index 
// =====================================================
// Index 2: Capacity Index and Performance Analysis
// PART 1: Performance BEFORE creating the index.
// =====================================================

// Define the same aggregation pipeline used in Q7.
var capacityPipeline = [

    // Keep stations with positive docking capacity.
    {
        $match: {
            capacity: { $gt: 0 }
        }
    },

    // Sort by capacity in descending order.
    {
        $sort: {
            capacity: -1,
            station_id: 1
        }
    },

    // Return the top 10 stations.
    {
        $limit: 10
    },

    // Display relevant station information.
    {
        $project: {
            _id: 0,
            station_id: 1,
            station_name: "$name",
            capacity: 1,
            lat: 1,
            lon: 1
        }
    }
];

// Collect execution statistics before indexing.
var beforeIndex = db.station_information
    .explain("executionStats")
    .aggregate(capacityPipeline);

// Extract the execution statistics.
var beforeStats = beforeIndex.executionStats
    || beforeIndex.stages[0].$cursor.executionStats;

// Display only the important performance metrics.
printjson({
    executionTimeMillis: beforeStats.executionTimeMillis,
    totalDocsExamined: beforeStats.totalDocsExamined,
    totalKeysExamined: beforeStats.totalKeysExamined,
    nReturned: beforeStats.nReturned
});

// Display the execution strategy.
printjson(
    beforeIndex.queryPlanner?.winningPlan
    || beforeIndex.stages[0].$cursor.queryPlanner.winningPlan
);

// =====================================================
// Index 2: Capacity Index and Performance Analysis
// PART 2: Create the compound capacity index.
// =====================================================

// Create an index that matches the sorting order of Q7.
// -1: Sort capacity from highest to lowest.
//  1: Sort station IDs in ascending order to break ties.

db.station_information.createIndex(
    {
        capacity: -1,
        station_id: 1
    },
    {
        name: "idx_station_capacity"
    }
);

// =====================================================
// PART 3: Performance AFTER creating the index.
// =====================================================

// Execute exactly the same Q7 aggregation pipeline
// to ensure a fair before-and-after comparison.

var afterIndex = db.station_information
    .explain("executionStats")
    .aggregate(capacityPipeline);

// Extract the execution statistics.
var afterStats = afterIndex.executionStats
    || afterIndex.stages[0].$cursor.executionStats;

// Display the important performance metrics.
printjson({
    executionTimeMillis: afterStats.executionTimeMillis,
    totalDocsExamined: afterStats.totalDocsExamined,
    totalKeysExamined: afterStats.totalKeysExamined,
    nReturned: afterStats.nReturned
});

// Display the execution plan to check whether
// MongoDB is using the newly created capacity index.

printjson(
    afterIndex.queryPlanner?.winningPlan
    || afterIndex.stages[0].$cursor.queryPlanner.winningPlan
);

// =====================================================
// PART 4: Compare performance before and after indexing.
// =====================================================

// Display the original and optimized execution statistics.
printjson({
    before_index: {
        execution_time_ms: beforeStats.executionTimeMillis,
        documents_examined: beforeStats.totalDocsExamined,
        keys_examined: beforeStats.totalKeysExamined
    },

    after_index: {
        execution_time_ms: afterStats.executionTimeMillis,
        documents_examined: afterStats.totalDocsExamined,
        keys_examined: afterStats.totalKeysExamined
    },

    // Calculate the percentage reduction in documents examined.
    documents_reduction_percent: Number(
        (
            (beforeStats.totalDocsExamined -
             afterStats.totalDocsExamined)
            / beforeStats.totalDocsExamined * 100
        ).toFixed(2)
    ),

    // Calculate the percentage reduction in execution time.
    time_reduction_percent: beforeStats.executionTimeMillis > 0
        ? Number(
            (
                (beforeStats.executionTimeMillis -
                 afterStats.executionTimeMillis)
                / beforeStats.executionTimeMillis * 100
            ).toFixed(2)
        )
        : null
});

// =====================================================
// Additional test: Compare average execution times
// across 20 runs with and without the capacity index.
// =====================================================

// Store the execution times for both strategies.
var withoutIndexTimes = [];
var withIndexTimes = [];

// Repeat the same query 20 times.
for (var i = 0; i < 20; i++) {

    // Force a collection scan without using the index.
    var noIndex = db.station_information
        .explain("executionStats")
        .aggregate(capacityPipeline, {
            hint: { $natural: 1 }
        });

    // Force the use of our capacity index.
    var indexed = db.station_information
        .explain("executionStats")
        .aggregate(capacityPipeline, {
            hint: "idx_station_capacity"
        });

    // Extract execution statistics.
    var noStats = noIndex.executionStats
        || noIndex.stages[0].$cursor.executionStats;

    var yesStats = indexed.executionStats
        || indexed.stages[0].$cursor.executionStats;

    // Store the measured execution times.
    withoutIndexTimes.push(noStats.executionTimeMillis);
    withIndexTimes.push(yesStats.executionTimeMillis);
}

// Function to calculate the average execution time.
function average(values) {
    return values.reduce((sum, value) => sum + value, 0)
        / values.length;
}

// Display the average execution times.
printjson({
    number_of_tests: 20,

    without_index_times: withoutIndexTimes,
    with_index_times: withIndexTimes,

    average_without_index_ms: average(withoutIndexTimes),
    average_with_index_ms: average(withIndexTimes)
});