// ============================================================
// Citi Bike NYC - Sustainable Transport Project
// MongoDB Analysis - Person 3
//
// Assigned tasks:
// Q4: Stations with the Highest Percentage of Full Reports
// Q5: Average Bike and Dock Availability by Hour
// Index 1: Disabled Bikes Index and Performance Analysis
// ============================================================


// Select the Citi Bike database.
db = db.getSiblingDB("citibike");


// ============================================================
// DATABASE VERIFICATION
// ============================================================

// Verify the number of station information documents.
print("Station information documents:");
print(db.station_information.countDocuments());

// Verify the number of station status documents.
print("Station status documents:");
print(db.station_status.countDocuments());


// ============================================================
// Q4: Stations with the Highest Percentage of Full Reports
//
// Purpose:
// Identify stations that frequently have no available docking
// spaces, highlighting potential capacity and redistribution
// problems.
// ============================================================

print("\nQ4: Stations with the Highest Percentage of Full Reports");

db.station_status.aggregate([

    // Stage 1: Keep valid reports from installed stations
    // that are accepting bike returns.
    {
        $match: {
            valid_report_flag: true,
            is_installed: 1,
            is_returning: 1,
            num_docks_available: { $gte: 0 }
        }
    },

    // Stage 2: Group status reports by station ID.
    {
        $group: {
            _id: "$station_id",

            // Count all qualifying reports.
            total_reports: {
                $sum: 1
            },

            // Count reports where no docks are available.
            // Add 1 when the station is full, otherwise add 0.
            full_reports: {
                $sum: {
                    $cond: [
                        {
                            $eq: [
                                "$num_docks_available",
                                0
                            ]
                        },
                        1,
                        0
                    ]
                }
            }
        }
    },

    // Stage 3: Keep stations with at least one full report.
    {
        $match: {
            full_reports: { $gt: 0 }
        }
    },

    // Stage 4: Join with station_information
    // using the common station_id field.
    {
        $lookup: {
            from: "station_information",
            localField: "_id",
            foreignField: "station_id",
            as: "station"
        }
    },

    // Stage 5: Extract the matched station document.
    {
        $unwind: "$station"
    },

    // Stage 6: Select relevant fields and calculate
    // the percentage of full status reports.
    {
        $project: {
            _id: 0,
            station_id: "$_id",
            station_name: "$station.name",
            capacity: "$station.capacity",
            total_reports: 1,
            full_reports: 1,

            // Full percentage =
            // full reports / total reports * 100.
            full_percentage: {
                $round: [
                    {
                        $multiply: [
                            {
                                $divide: [
                                    "$full_reports",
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

    // Stage 7: Sort by the highest full percentage.
    // Use total reports and station ID to break ties.
    {
        $sort: {
            full_percentage: -1,
            total_reports: -1,
            station_id: 1
        }
    }

]).forEach(doc => printjson(doc));


// ============================================================
// Q5: Average Bike and Dock Availability by Hour
//
// Purpose:
// Analyze how average bike and dock availability changes
// throughout the day using New York local time.
// ============================================================

print("\nQ5: Average Bike and Dock Availability by Hour");

db.station_status.aggregate([

    // Stage 1: Keep valid reports from installed stations.
    // Exclude negative or missing availability values.
    {
        $match: {
            valid_report_flag: true,
            is_installed: 1,
            num_bikes_available: { $gte: 0 },
            num_docks_available: { $gte: 0 },
            feed_updated_ny: { $type: "string" }
        }
    },

    // Stage 2: Extract the hour from the New York timestamp.
    // Positions 11 and 12 contain the hour.
    {
        $addFields: {
            hour: {
                $toInt: {
                    $substrBytes: [
                        "$feed_updated_ny",
                        11,
                        2
                    ]
                }
            }
        }
    },

    // Stage 3: Group all qualifying reports by hour.
    {
        $group: {
            _id: "$hour",

            // Calculate the average available bikes.
            avg_bikes_available: {
                $avg: "$num_bikes_available"
            },

            // Calculate the average available docks.
            avg_docks_available: {
                $avg: "$num_docks_available"
            },

            // Count observations used for each hour.
            total_reports: {
                $sum: 1
            }
        }
    },

    // Stage 4: Format the output and round averages
    // to two decimal places.
    {
        $project: {
            _id: 0,
            hour: "$_id",

            avg_bikes_available: {
                $round: [
                    "$avg_bikes_available",
                    2
                ]
            },

            avg_docks_available: {
                $round: [
                    "$avg_docks_available",
                    2
                ]
            },

            total_reports: 1
        }
    },

    // Stage 5: Sort hours chronologically.
    {
        $sort: {
            hour: 1
        }
    }

]).forEach(doc => printjson(doc));


// ============================================================
// INDEX 1: Disabled Bikes Index and Performance Analysis
//
// Purpose:
// Optimize the retrieval of status reports containing
// the highest numbers of disabled bikes.
// ============================================================

print("\nIndex 1: Disabled Bikes Index and Performance Analysis");


// ============================================================
// PART 1: Define the aggregation pipeline
// ============================================================

// The same pipeline is used for all performance tests
// to ensure a consistent comparison.

var disabledPipeline = [

    // Keep valid reports with at least one disabled bike.
    {
        $match: {
            valid_report_flag: true,
            num_bikes_disabled: { $gt: 0 }
        }
    },

    // Sort reports by disabled-bike count.
    {
        $sort: {
            num_bikes_disabled: -1
        }
    },

    // Return the ten reports with the highest counts.
    {
        $limit: 10
    },

    // Display only relevant information.
    {
        $project: {
            _id: 0,
            station_id: 1,
            num_bikes_disabled: 1,
            feed_updated_ny: 1
        }
    }
];


// Helper function to extract execution statistics.
// Supports different MongoDB explain output structures.

function getExecutionStats(result) {
    return result.executionStats
        || result.stages[0].$cursor.executionStats;
}


// Helper function to extract the winning execution plan.

function getWinningPlan(result) {
    return result.queryPlanner?.winningPlan
        || result.stages[0].$cursor.queryPlanner.winningPlan;
}


// ============================================================
// PART 2: Measure performance without the index
// ============================================================

// Display existing indexes.
print("\nExisting indexes:");
printjson(db.station_status.getIndexes());

// Force a collection scan using the natural document order.
// This allows the baseline to be reproduced even when
// the disabled bikes index already exists.

var beforeDisabled = db.station_status
    .explain("executionStats")
    .aggregate(disabledPipeline, {
        hint: { $natural: 1 }
    });

// Extract the baseline statistics.
var beforeDisabledStats =
    getExecutionStats(beforeDisabled);

// Display the baseline performance metrics.
print("\nPerformance without index:");

printjson({
    executionTimeMillis:
        beforeDisabledStats.executionTimeMillis,

    totalDocsExamined:
        beforeDisabledStats.totalDocsExamined,

    totalKeysExamined:
        beforeDisabledStats.totalKeysExamined,

    nReturned:
        beforeDisabledStats.nReturned
});

// Display the baseline execution plan.
// Expected stages include COLLSCAN and SORT.
print("\nExecution plan without index:");

printjson(getWinningPlan(beforeDisabled));


// ============================================================
// PART 3: Create the disabled bikes index
// ============================================================

// Create a descending index on num_bikes_disabled.
// The index supports retrieval of the highest disabled
// bike counts without sorting the entire collection.

print("\nCreating disabled bikes index:");

print(
    db.station_status.createIndex(
        {
            num_bikes_disabled: -1
        },
        {
            name: "idx_disabled_bikes"
        }
    )
);

// Verify successful index creation.
print("\nIndexes after creation:");

printjson(db.station_status.getIndexes());


// ============================================================
// PART 4: Measure performance with the index
// ============================================================

// Execute the same pipeline using the newly created index.

var afterDisabled = db.station_status
    .explain("executionStats")
    .aggregate(disabledPipeline, {
        hint: "idx_disabled_bikes"
    });

// Extract the indexed execution statistics.
var afterDisabledStats =
    getExecutionStats(afterDisabled);

// Display indexed performance metrics.
print("\nPerformance with index:");

printjson({
    executionTimeMillis:
        afterDisabledStats.executionTimeMillis,

    totalDocsExamined:
        afterDisabledStats.totalDocsExamined,

    totalKeysExamined:
        afterDisabledStats.totalKeysExamined,

    nReturned:
        afterDisabledStats.nReturned
});

// Display the indexed execution plan.
print("\nExecution plan with index:");

printjson(getWinningPlan(afterDisabled));


// ============================================================
// PART 5: Compare before and after indexing
// ============================================================

// Calculate the percentage reduction in documents examined.

var documentsReduction =
    beforeDisabledStats.totalDocsExamined > 0
    ? (
        (
            beforeDisabledStats.totalDocsExamined -
            afterDisabledStats.totalDocsExamined
        ) /
        beforeDisabledStats.totalDocsExamined
    ) * 100
    : null;


// Calculate the percentage reduction in execution time.

var timeReduction =
    beforeDisabledStats.executionTimeMillis > 0
    ? (
        (
            beforeDisabledStats.executionTimeMillis -
            afterDisabledStats.executionTimeMillis
        ) /
        beforeDisabledStats.executionTimeMillis
    ) * 100
    : null;


// Calculate the execution speedup.

var initialSpeedup =
    afterDisabledStats.executionTimeMillis > 0
    ? beforeDisabledStats.executionTimeMillis /
      afterDisabledStats.executionTimeMillis
    : null;


// Display the complete performance comparison.

print("\nBefore and After Index Comparison:");

printjson({

    before_index: {
        execution_time_ms:
            beforeDisabledStats.executionTimeMillis,

        documents_examined:
            beforeDisabledStats.totalDocsExamined,

        keys_examined:
            beforeDisabledStats.totalKeysExamined
    },

    after_index: {
        execution_time_ms:
            afterDisabledStats.executionTimeMillis,

        documents_examined:
            afterDisabledStats.totalDocsExamined,

        keys_examined:
            afterDisabledStats.totalKeysExamined
    },

    documents_reduction_percent:
        documentsReduction !== null
        ? Number(documentsReduction.toFixed(2))
        : null,

    time_reduction_percent:
        timeReduction !== null
        ? Number(timeReduction.toFixed(2))
        : null,

    speedup:
        initialSpeedup !== null
        ? Number(initialSpeedup.toFixed(2))
        : null
});


// ============================================================
// PART 6: Repeated Performance Benchmark
//
// Compare 20 executions with and without the index to
// reduce reliance on a single execution-time measurement.
// ============================================================

// Arrays to store measured execution times.
var withoutDisabledIndexTimes = [];
var withDisabledIndexTimes = [];


// Repeat both execution strategies 20 times.

for (var i = 0; i < 20; i++) {

    // Force a collection scan.
    var noIndex = db.station_status
        .explain("executionStats")
        .aggregate(disabledPipeline, {
            hint: { $natural: 1 }
        });

    // Force the use of the disabled bikes index.
    var indexed = db.station_status
        .explain("executionStats")
        .aggregate(disabledPipeline, {
            hint: "idx_disabled_bikes"
        });

    // Extract the execution statistics.
    var noStats = getExecutionStats(noIndex);
    var yesStats = getExecutionStats(indexed);

    // Store the execution times.
    withoutDisabledIndexTimes.push(
        noStats.executionTimeMillis
    );

    withDisabledIndexTimes.push(
        yesStats.executionTimeMillis
    );
}


// Calculate the arithmetic mean of execution times.

function average(values) {
    return values.reduce(
        (sum, value) => sum + value,
        0
    ) / values.length;
}


// Calculate the average times.

var avgWithoutDisabledIndex =
    average(withoutDisabledIndexTimes);

var avgWithDisabledIndex =
    average(withDisabledIndexTimes);


// Display repeated benchmark results.

print("\nRepeated Performance Benchmark:");

printjson({

    number_of_tests: 20,

    without_index_times:
        withoutDisabledIndexTimes,

    with_index_times:
        withDisabledIndexTimes,

    average_without_index_ms:
        avgWithoutDisabledIndex,

    average_with_index_ms:
        avgWithDisabledIndex,

    // Calculate the reduction in average execution time.
    time_reduction_percent:
        avgWithoutDisabledIndex > 0
        ? Number(
            (
                (
                    avgWithoutDisabledIndex -
                    avgWithDisabledIndex
                ) /
                avgWithoutDisabledIndex * 100
            ).toFixed(2)
        )
        : null,

    // Calculate the average execution speedup.
    speedup:
        avgWithDisabledIndex > 0
        ? Number(
            (
                avgWithoutDisabledIndex /
                avgWithDisabledIndex
            ).toFixed(2)
        )
        : null
});


// ============================================================
// ORIGINAL EXPERIMENTAL RESULTS
// ============================================================
//
// Collection: station_status
// Number of documents: 110836
//
// Without index:
// Execution time: 531 ms
// Documents examined: 110836
// Index keys examined: 0
// Results returned: 10
//
// With index:
// Execution time: 18 ms
// Documents examined: 10
// Index keys examined: 10
// Results returned: 10
//
// Performance improvement:
// Documents examined reduction: 99.99%
// Execution time reduction: 96.61%
// Initial speedup: 29.5x
//
// Note:
// Execution times can vary between systems and executions.
// The repeated benchmark provides additional measurements.
// ============================================================

print("\nMongoDB Person 3 analysis completed.");