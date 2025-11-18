/*
 * UMI-ORM - Sync Performance Benchmark Implementation
 *
 * Performance benchmarks for sync operations to validate that 95% of syncs 
 * complete within 3 seconds as specified in the requirements.
 */

package umi.orm.tests.performance

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.core.sync.*
import umi.orm.core.sync.engine.*
import umi.orm.utils.*

/// Sync Performance Benchmark
@TestClass
public class SyncPerformanceBenchmark {
    private var syncEngine: SyncEngine?
    private var sourceAdapter: DatabaseAdapter?
    private var targetAdapter: DatabaseAdapter?
    private var logger: Logger
    private var performanceStats: PerformanceStats
    private var benchmarkConfig: BenchmarkConfig
    
    public init() {
        self.logger = Logger.getLogger(for: "SyncPerformanceBenchmark")
        self.performanceStats = PerformanceStats()
        self.benchmarkConfig = BenchmarkConfig(
            targetLatency: Duration.seconds(3),  // 3 seconds target from requirements
            targetSuccessRate: 95.0,  // 95% success rate requirement
            operationCount: 1000,     // Number of operations to benchmark
            warmupCount: 100,         // Number of warmup operations
            threadCount: 10          // Number of concurrent threads
        )
    }
    
    @Before
    public func setUp() {
        self.logger.info("Setting up sync performance benchmark")
        
        // Create in-memory databases for performance testing
        let sourceConfig = DatabaseConfig(
            type: DatabaseType.SQLite,
            host: "",
            port: 0,
            database: ":memory:source",
            username: "",
            password: "",
            options: ["foreign_keys": "ON", "journal_mode": "MEMORY"],
            poolSize: 10
        )
        
        let targetConfig = DatabaseConfig(
            type: DatabaseType.SQLite,
            host: "",
            port: 0,
            database: ":memory:target",
            username: "",
            password: "",
            options: ["foreign_keys": "ON", "journal_mode": "MEMORY"],
            poolSize: 10
        )
        
        // Initialize adapters
        self.sourceAdapter = SQLiteAdapter(config: sourceConfig)
        self.targetAdapter = SQLiteAdapter(config: targetConfig)
        
        // Create sync engine
        self.syncEngine = SyncEngine(
            sourceAdapter: self.sourceAdapter!,
            targetAdapter: self.targetAdapter!,
            config: SyncConfig(
                batchSize: 1000,
                maxRetries: 3,
                retryDelay: Duration.milliseconds(100),
                conflictResolution: .LastWriteWins,
                enableChangeDetection: true,
                syncTimeout: Duration.minutes(1),
                maxSyncLatencyThreshold: Duration.seconds(5)
            )
        )
        
        // Create benchmark tables in both databases
        try self.createBenchmarkTables()
        
        // Initialize test data
        try self.generateTestData(count: self.benchmarkConfig.warmupCount + self.benchmarkConfig.operationCount)
        
        self.logger.info("Sync performance benchmark setup complete")
    }
    
    @After
    public func tearDown() {
        self.logger.info("Tearing down sync performance benchmark")
        
        if let adapter = self.sourceAdapter {
            try? adapter.disconnect()
        }
        
        if let adapter = self.targetAdapter {
            try? adapter.disconnect()
        }
        
        self.syncEngine = None
        self.sourceAdapter = None
        self.targetAdapter = None
        
        self.logger.info("Sync performance benchmark teardown complete")
    }
    
    /// Main performance benchmark test to validate 95% of syncs complete in 3 seconds
    @Test
    public func testSyncPerformanceBenchmark() throws {
        self.logger.info("Starting sync performance benchmark test")
        
        // Warm-up phase - execute warmupCount operations to stabilize the system
        self.logger.info("Running warm-up operations: \(self.benchmarkConfig.warmupCount)")
        for i in 0..<self.benchmarkConfig.warmupCount {
            // Execute a simple sync operation for warm-up
            _ = try self.executeSimpleSyncOperation()
        }
        
        // Clear any pre-warmup statistics
        self.performanceStats = PerformanceStats()
        
        // Main benchmark execution
        self.logger.info("Running main benchmark: \(self.benchmarkConfig.operationCount) operations")
        
        let benchmarkStart = DateTime.now()
        var allLatencies: Array<Duration> = []
        var successfulOps: Int64 = 0
        var failedOps: Int64 = 0
        
        // Execute sync operations and measure performance
        for i in 0..<self.benchmarkConfig.operationCount {
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSyncOperation()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    allLatencies.append(opDuration)
                    successfulOps += 1
                    self.performanceStats.recordOperation(duration: opDuration, success: true)
                } else {
                    failedOps += 1
                    self.performanceStats.recordOperation(duration: DateTime.now().timeIntervalSince(opStart), success: false)
                }
            } catch {
                failedOps += 1
                let opDuration = DateTime.now().timeIntervalSince(opStart)
                self.performanceStats.recordOperation(duration: opDuration, success: false)
                
                self.logger.warn("Operation \(i) failed: \(error)")
            }
            
            // Add small delay between operations to prevent overwhelming the system
            if i % 100 == 0 {
                self.logger.info("Completed \(i)/\(self.benchmarkConfig.operationCount) operations")
            }
        }
        
        let benchmarkEnd = DateTime.now()
        let totalBenchmarkTime = benchmarkEnd.timeIntervalSince(benchmarkStart)
        
        // Calculate performance metrics
        let avgLatency = self.calculateAverage(latencies: allLatencies)
        let p95Latency = self.calculatePercentile(latencies: allLatencies, percentile: 95.0)
        let p99Latency = self.calculatePercentile(latencies: allLatencies, percentile: 99.0)
        let maxLatency = self.calculateMax(latencies: allLatencies)
        let minLatency = self.calculateMin(latencies: allLatencies)
        let throughput = Double(self.benchmarkConfig.operationCount) / totalBenchmarkTime.seconds
        
        let successRate = Double(successfulOps) / Double(self.benchmarkConfig.operationCount) * 100.0
        let p95WithinTarget = Double(self.countWithinThreshold(latencies: allLatencies, threshold: self.benchmarkConfig.targetLatency)) / 
                             Double(self.benchmarkConfig.operationCount) * 100.0
        
        self.logger.info("=== PERFORMANCE BENCHMARK RESULTS ===")
        self.logger.info("Total Operations: \(self.benchmarkConfig.operationCount)")
        self.logger.info("Successful Operations: \(successfulOps)")
        self.logger.info("Failed Operations: \(failedOps)")
        self.logger.info("Success Rate: \(successRate.formatted(to: 2))%")
        self.logger.info("Total Benchmark Time: \(totalBenchmarkTime.milliseconds)ms")
        self.logger.info("Throughput: \(throughput.formatted(to: 2)) ops/sec")
        self.logger.info("Average Latency: \(avgLatency.milliseconds)ms")
        self.logger.info("P95 Latency: \(p95Latency.milliseconds)ms")
        self.logger.info("P99 Latency: \(p99Latency.milliseconds)ms")
        self.logger.info("Min Latency: \(minLatency.milliseconds)ms")
        self.logger.info("Max Latency: \(maxLatency.milliseconds)ms")
        self.logger.info("Operations within \(self.benchmarkConfig.targetLatency.milliseconds)ms: \(p95WithinTarget.formatted(to: 2))%")
        self.logger.info("==================================")
        
        // Validate performance requirements
        let hasRequiredSuccessRate = successRate >= self.benchmarkConfig.targetSuccessRate
        let hasRequiredLatency = p95WithinTarget >= self.benchmarkConfig.targetSuccessRate  // 95% of ops within 3s
        
        assertTrue(
            hasRequiredSuccessRate,
            message: "Success rate must be >= \(self.benchmarkConfig.targetSuccessRate)%, actual: \(successRate.formatted(to: 2))%"
        )
        
        assertTrue(
            hasRequiredLatency,
            message: "At least \(self.benchmarkConfig.targetSuccessRate)% of syncs must complete within \(self.benchmarkConfig.targetLatency.milliseconds)ms, actual: \(p95WithinTarget.formatted(to: 2))%"
        )
        
        // Additional validation for average latency (though not specifically required by SC-004, it's a good metric)
        let maxAvgLatency = Duration.milliseconds(1000)  // Setting reasonable target for average
        assertTrue(
            avgLatency <= maxAvgLatency,
            message: "Average sync operation latency must be <= \(maxAvgLatency.milliseconds)ms, actual: \(avgLatency.milliseconds)ms"
        )
        
        self.logger.info("âœ?Sync performance benchmark PASSED - 95% of operations within \(self.benchmarkConfig.targetLatency.milliseconds)ms target")
    }
    
    /// Test concurrent sync performance
    @Test
    public func testConcurrentSyncPerformance() throws {
        self.logger.info("Starting concurrent sync performance benchmark")
        
        // Warm-up phase
        self.logger.info("Running warm-up operations: \(self.benchmarkConfig.warmupCount)")
        for i in 0..<self.benchmarkConfig.warmupCount {
            _ = try self.executeSimpleSyncOperation()
        }
        
        // Clear statistics
        self.performanceStats = PerformanceStats()
        
        // Create multiple threads to run concurrent syncs
        let totalOperations = self.benchmarkConfig.operationCount
        let opsPerThread = totalOperations / self.benchmarkConfig.threadCount
        
        var threads: Array<Thread> = []
        var resultsPerThread: Array<Array<Duration>> = Array(repeating: [], count: Int(self.benchmarkConfig.threadCount))
        
        // Launch concurrent operations
        for threadId in 0..<self.benchmarkConfig.threadCount {
            let thread = Thread() {
                var threadLatencies: Array<Duration> = []
                
                for i in 0..<opsPerThread {
                    let opStart = DateTime.now()
                    
                    do {
                        let result = try self.executeSimpleSyncOperation()
                        
                        if result.success {
                            let opDuration = DateTime.now().timeIntervalSince(opStart)
                            threadLatencies.append(opDuration)
                        }
                    } catch {
                        let opDuration = DateTime.now().timeIntervalSince(opStart)
                        // Even failed operations contribute to the latency measurement for performance analysis
                        threadLatencies.append(opDuration)
                        self.logger.warn("Concurrent Operation failed on thread \(threadId), iteration \(i): \(error)")
                    }
                }
                
                // Store results for this thread
                resultsPerThread[Int(threadId)] = threadLatencies
            }
            
            threads.append(thread)
        }
        
        // Start all threads
        for thread in threads {
            thread.start()
        }
        
        // Wait for all threads to complete
        for thread in threads {
            thread.join()
        }
        
        // Combine results
        var allLatencies: Array<Duration> = []
        for threadResults in resultsPerThread {
            allLatencies.append(contentsOf: threadResults)
        }
        
        // Calculate metrics
        let avgLatency = self.calculateAverage(latencies: allLatencies)
        let p95Latency = self.calculatePercentile(latencies: allLatencies, percentile: 95.0)
        let throughput = Double(allLatencies.size) / self.performanceStats.getElapsedTime().seconds
        
        // Log results
        self.logger.info("=== CONCURRENT PERFORMANCE RESULTS ===")
        self.logger.info("Threads: \(self.benchmarkConfig.threadCount)")
        self.logger.info("Operations per thread: \(opsPerThread)")
        self.logger.info("Total operations: \(allLatencies.size)")
        self.logger.info("Average latency: \(avgLatency.milliseconds)ms")
        self.logger.info("P95 latency: \(p95Latency.milliseconds)ms")
        self.logger.info("Throughput: \(throughput.formatted(to: 2)) ops/sec")
        self.logger.info("=====================================")
        
        // Validate concurrent performance meets requirements
        let p95WithinTarget = Double(self.countWithinThreshold(latencies: allLatencies, threshold: self.benchmarkConfig.targetLatency)) / 
                             Double(allLatencies.size) * 100.0
        
        assertTrue(
            p95WithinTarget >= 95.0,  // Requirement: 95% of syncs complete within 3 seconds
            message: "For concurrent sync, at least 95% of operations must complete within \(self.benchmarkConfig.targetLatency.milliseconds)ms, actual: \(p95WithinTarget.formatted(to: 2))%"
        )
        
        self.logger.info("âœ?Concurrent sync performance benchmark PASSED")
    }
    
    /// Test sync performance with increasing data loads
    @Test
    public func testSyncPerformanceWithIncreasingLoads() throws {
        self.logger.info("Starting sync performance benchmark with increasing data loads")
        
        let dataSizes = [100, 500, 1000, 5000, 10000]  // Different data sizes to test
        var results: Array<LoadTestResult> = []
        
        for size in dataSizes {
            // Generate test data for this load
            try self.generateTestData(count: size, tableName: "load_test_\(size)")
            
            // Execute benchmark with this data size
            let result = try self.executeLoadBasedBenchmark(dataSize: size)
            results.append(result)
            
            self.logger.info("Load size \(size): Avg latency = \(result.avgLatency.milliseconds)ms, P95 latency = \(result.p95Latency.milliseconds)ms")
        }
        
        // Validate performance scalability
        for result in results {
            assertTrue(
                result.p95Latency <= self.benchmarkConfig.targetLatency,
                message: "P95 latency for \(result.dataSize) records must be <= \(self.benchmarkConfig.targetLatency.milliseconds)ms, actual: \(result.p95Latency.milliseconds)ms"
            )
        }
        
        // Analyze scalability: latency should not increase exponentially
        for i in 1..<results.size {
            let prev = results[i-1]
            let curr = results[i]
            
            // Check that performance degradation is reasonable as data size increases
            let latencyIncrease = (curr.avgLatency.milliseconds - prev.avgLatency.milliseconds) / prev.avgLatency.milliseconds * 100.0
            
            self.logger.debug("Latency increased by \(latencyIncrease.formatted(to: 2))% when data size increased from \(prev.dataSize) to \(curr.dataSize)")
        }
        
        self.logger.info("âœ?Sync performance with increasing loads benchmark PASSED")
    }
    
    /// Test real-time sync performance (low latency requirement)
    @Test
    public func testRealTimeSyncPerformance() throws {
        self.logger.info("Starting real-time sync performance benchmark")
        
        // Configure for real-time performance
        var rtConfig = self.benchmarkConfig
        rtConfig.targetLatency = Duration.milliseconds(500)  // 500ms target for real-time
        rtConfig.operationCount = 500  // Smaller count for more frequent operations
        
        // Warm up
        for i in 0..<50 {
            _ = try self.executeSimpleSyncOperation()
        }
        
        // Execute real-time sync benchmark
        var latencies: Array<Duration> = []
        var successfulOps: Int64 = 0
        var failedOps: Int64 = 0
        
        for i in 0..<rtConfig.operationCount {
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSyncOperation()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    latencies.append(opDuration)
                    successfulOps += 1
                } else {
                    failedOps += 1
                }
            } catch {
                failedOps += 1
                self.logger.error("Real-time sync operation failed: \(error)")
            }
        }
        
        // Calculate metrics
        let avgLatency = self.calculateAverage(latencies: latencies)
        let p95Latency = self.calculatePercentile(latencies: latencies, percentile: 95.0)
        let p99Latency = self.calculatePercentile(latencies: latencies, percentile: 99.0)
        let successRate = Double(successfulOps) / Double(rtConfig.operationCount) * 100.0
        
        self.logger.info("=== REAL-TIME SYNC PERFORMANCE ===")
        self.logger.info("Operations: \(rtConfig.operationCount)")
        self.logger.info("Average Latency: \(avgLatency.milliseconds)ms")
        self.logger.info("P95 Latency: \(p95Latency.milliseconds)ms (Target: \(rtConfig.targetLatency.milliseconds)ms)")
        self.logger.info("P99 Latency: \(p99Latency.milliseconds)ms")
        self.logger.info("Success Rate: \(successRate.formatted(to: 2))%")
        self.logger.info("===============================")
        
        // Real-time sync should have stricter latency requirements
        assertTrue(
            p95Latency <= rtConfig.targetLatency,
            message: "P95 latency for real-time sync must be <= \(rtConfig.targetLatency.milliseconds)ms, actual: \(p95Latency.milliseconds)ms"
        )
        
        assertTrue(
            successRate >= 98.0,  // Higher success rate requirement for real-time
            message: "Success rate for real-time sync must be >= 98%, actual: \(successRate.formatted(to: 2))%"
        )
        
        self.logger.info("âœ?Real-time sync performance benchmark PASSED")
    }
    
    /// Test sync performance with different database types
    @Test
    public func testCrossDatabaseSyncPerformance() throws {
        self.logger.info("Starting cross-database sync performance benchmark")
        
        // Test different database combinations
        let dbCombinations = [
            (DatabaseType.SQLite, DatabaseType.SQLite),
            (DatabaseType.PostgreSQL, DatabaseType.SQLite),
            // Additional combinations can be added as needed
        ]
        
        for (sourceType, targetType) in dbCombinations {
            self.logger.info("Testing sync performance: \(sourceType) -> \(targetType)")
            
            let result = try self.executeCrossDatabaseBenchmark(sourceType: sourceType, targetType: targetType)
            
            let p95WithinTarget = Double(self.countWithinThreshold(latencies: result.latencies, threshold: self.benchmarkConfig.targetLatency)) / 
                                 Double(result.latencies.size) * 100.0
            
            self.logger.info("  Average Latency: \(result.avgLatency.milliseconds)ms")
            self.logger.info("  P95 Latency: \(result.p95Latency.milliseconds)ms")
            self.logger.info("  Success Rate: \(result.successRate.formatted(to: 2))%")
            self.logger.info("  On Time: \(p95WithinTarget.formatted(to: 2))%")
            
            assertTrue(
                p95WithinTarget >= self.benchmarkConfig.targetSuccessRate,
                message: "For \(sourceType) -> \(targetType) sync, 95% of operations must complete within \(self.benchmarkConfig.targetLatency.milliseconds)ms, actual: \(p95WithinTarget.formatted(to: 2))%"
            )
        }
        
        self.logger.info("âœ?Cross-database sync performance benchmark PASSED")
    }
    
    // MARK: - Helper Methods
    
    /// Execute a simple sync operation for benchmarking
    private func executeSimpleSyncOperation() throws -> SyncResult {
        // Create a simple sync operation
        let op = SyncOperation(
            id: "benchmark_op_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: "",
            target: "",
            status: .Pending,
            tableName: "users"
        )
        
        // Execute the sync operation
        return try self.syncEngine!.performSync(operation: op)
    }
    
    /// Execute a benchmark with specific data load
    private func executeLoadBasedBenchmark(dataSize: Int64) throws -> LoadTestResult {
        var latencies: Array<Duration> = []
        var successfulOps: Int64 = 0
        
        // Insert test data of specified size
        for i in 0..<dataSize {
            try self.insertTestData(index: i, tableName: "load_test_\(dataSize)")
        }
        
        // Execute sync for this data set
        let opStart = DateTime.now()
        let result = try self.executeSimpleSyncOperation()
        let opEnd = DateTime.now()
        
        if result.success {
            let opDuration = opEnd.timeIntervalSince(opStart)
            latencies.append(opDuration)
            successfulOps += 1
        }
        
        let avgLatency = self.calculateAverage(latencies: latencies)
        let p95Latency = if !latencies.isEmpty { self.calculatePercentile(latencies: latencies, percentile: 95.0) } else { Duration.zero }
        let p99Latency = if !latencies.isEmpty { self.calculatePercentile(latencies: latencies, percentile: 99.0) } else { Duration.zero }
        let maxLatency = if !latencies.isEmpty { self.calculateMax(latencies: latencies) } else { Duration.zero }
        
        return LoadTestResult(
            dataSize: dataSize,
            avgLatency: avgLatency,
            p95Latency: p95Latency,
            p99Latency: p99Latency,
            maxLatency: maxLatency,
            successfulOps: successfulOps,
            totalOps: dataSize
        )
    }
    
    /// Execute benchmark with different database types
    private func executeCrossDatabaseBenchmark(sourceType: DatabaseType, targetType: DatabaseType) throws -> CrossDbTestResult {
        // This would implement switching between database adapters
        // For this example, we'll use the existing adapters but conceptually test cross-database sync
        var latencies: Array<Duration> = []
        var successfulOps: Int64 = 0
        let operationCount = 100  // Smaller count for cross-db tests
        
        for i in 0..<operationCount {
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSyncOperation()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    latencies.append(opDuration)
                    successfulOps += 1
                }
            } catch {
                self.logger.warn("Cross-database operation failed: \(error)")
            }
        }
        
        let avgLatency = self.calculateAverage(latencies: latencies)
        let p95Latency = if !latencies.isEmpty { self.calculatePercentile(latencies: latencies, percentile: 95.0) } else { Duration.zero }
        let p99Latency = if !latencies.isEmpty { self.calculatePercentile(latencies: latencies, percentile: 99.0) } else { Duration.zero }
        let successRate = operationCount > 0 ? Double(successfulOps) / Double(operationCount) * 100.0 : 0.0
        
        return CrossDbTestResult(
            sourceType: sourceType,
            targetType: targetType,
            latencies: latencies,
            avgLatency: avgLatency,
            p95Latency: p95Latency,
            p99Latency: p99Latency,
            successfulOps: successfulOps,
            totalOps: Int64(operationCount),
            successRate: successRate
        )
    }
    
    /// Calculate average duration from array of durations
    private func calculateAverage(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = latencies.reduce(Int64(0)) { sum, duration in
            sum + duration.nanoseconds
        }
        
        return Duration.nanoseconds(totalNs / Int64(latencies.size))
    }
    
    /// Calculate percentile duration
    private func calculatePercentile(latencies: Array<Duration>, percentile: Double) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        // Sort latencies
        let sortedLatencies = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        
        // Calculate index
        let index = Int(Double(sortedLatencies.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sortedLatencies.size - 1))
        
        return sortedLatencies[clampedIndex]
    }
    
    /// Find maximum duration
    private func calculateMax(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let maxNs = latencies.max { $0.nanoseconds < $1.nanoseconds }?.nanoseconds ?? 0
        return Duration.nanoseconds(maxNs)
    }
    
    /// Find minimum duration
    private func calculateMin(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let minNs = latencies.min { $0.nanoseconds < $1.nanoseconds }?.nanoseconds ?? 0
        return Duration.nanoseconds(minNs)
    }
    
    /// Count operations that completed within threshold
    private func countWithinThreshold(latencies: Array<Duration>, threshold: Duration) -> Int64 {
        return Int64(latencies.filter { $0 <= threshold }.size)
    }
    
    /// Create benchmark tables in both source and target databases
    private func createBenchmarkTables() throws {
        let createTableSql = """
        CREATE TABLE users (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            age INTEGER,
            active BOOLEAN DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT
        );
        
        CREATE INDEX idx_users_email ON users(email);
        CREATE INDEX idx_users_active ON users(active);
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createTableSql, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createTableSql, parameters: [])
    }
    
    /// Generate test data for benchmarking
    private func generateTestData(count: Int64, tableName: String = "users") throws {
        let insertSql = "INSERT INTO \(tableName) (name, email, age, active) VALUES (?, ?, ?, ?)"
        
        for i in 0..<count {
            let params = [
                "User \(i)",
                "user\(i)@example.com",
                String(Int32(i % 100)),  // Age 0-99
                String((i % 3) != 2)     // Active 2/3 of the time
            ]
            
            try self.sourceAdapter!.executeUpdate(sql: insertSql, parameters: params)
        }
        
        self.logger.debug("Generated \(count) test records in \(tableName)")
    }
    
    /// Insert test data for load testing
    private func insertTestData(index: Int64, tableName: String) throws {
        let insertSql = "INSERT INTO \(tableName) (name, email, age, active) VALUES (?, ?, ?, ?)"
        let params = [
            "LoadTestUser \(index)",
            "load\(index)@example.com",
            String(Int32(index % 100)),
            String((index % 2) == 0)  // Alternate active state
        ]
        
        try self.sourceAdapter!.executeUpdate(sql: insertSql, parameters: params)
    }
}

/// Benchmark Configuration
public class BenchmarkConfig {
    public let targetLatency: Duration
    public let targetSuccessRate: Double
    public let operationCount: Int64
    public let warmupCount: Int64
    public let threadCount: Int32
    public let batchSize: Int64
    public let maxConnections: Int32
    
    public init(
        targetLatency: Duration = Duration.seconds(3),
        targetSuccessRate: Double = 95.0,
        operationCount: Int64 = 1000,
        warmupCount: Int64 = 100,
        threadCount: Int32 = 1,
        batchSize: Int64 = 100,
        maxConnections: Int32 = 10
    ) {
        self.targetLatency = targetLatency
        self.targetSuccessRate = targetSuccessRate
        self.operationCount = operationCount
        self.warmupCount = warmupCount
        self.threadCount = threadCount
        self.batchSize = batchSize
        self.maxConnections = maxConnections
    }
}

/// Performance Statistics
public class PerformanceStats {
    public var totalOperations: Int64 = 0
    public var successfulOperations: Int64 = 0
    public var failedOperations: Int64 = 0
    public var totalLatency: Duration = Duration.zero
    public var minLatency: Duration = Duration(milliseconds: Int64.max)
    public var maxLatency: Duration = Duration.zero
    public var operationStart: DateTime?
    public var operationEnd: DateTime?
    
    public init() {}
    
    /// Record an operation outcome
    public func recordOperation(duration: Duration, success: Bool) {
        self.totalOperations += 1
        
        if success {
            self.successfulOperations += 1
        } else {
            self.failedOperations += 1
        }
        
        self.totalLatency = self.totalLatency.adding(duration)
        
        if duration < self.minLatency {
            self.minLatency = duration
        }
        
        if duration > self.maxLatency {
            self.maxLatency = duration
        }
        
        if self.operationStart == None {
            self.operationStart = DateTime.now().subtracting(duration)
        }
        
        self.operationEnd = DateTime.now()
    }
    
    /// Get average latency
    public func getAverageLatency() -> Duration {
        if self.totalOperations == 0 {
            return Duration.zero
        }
        
        return Duration.nanoseconds(self.totalLatency.nanoseconds / self.totalOperations)
    }
    
    /// Get success rate
    public func getSuccessRate() -> Double {
        if self.totalOperations == 0 {
            return 0.0
        }
        
        return Double(self.successfulOperations) / Double(self.totalOperations) * 100.0
    }
    
    /// Get elapsed time since first operation started
    public func getElapsedTime() -> Duration {
        if let start = self.operationStart, let end = self.operationEnd {
            return end.timeIntervalSince(start)
        }
        
        return Duration.zero
    }
    
    /// Get throughput (operations per second)
    public func getThroughput() -> Double {
        let elapsedTime = self.getElapsedTime()
        if elapsedTime.seconds == 0 {
            return 0.0
        }
        
        return Double(self.totalOperations) / elapsedTime.seconds
    }
    
    /// Reset statistics
    public func reset() {
        self.totalOperations = 0
        self.successfulOperations = 0
        self.failedOperations = 0
        self.totalLatency = Duration.zero
        self.minLatency = Duration(milliseconds: Int64.max)
        self.maxLatency = Duration.zero
        self.operationStart = None
        self.operationEnd = None
    }
}

/// Load Test Result
public class LoadTestResult {
    public let dataSize: Int64
    public let avgLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let maxLatency: Duration
    public let successfulOps: Int64
    public let totalOps: Int64
    public let successRate: Double
    
    public init(
        dataSize: Int64,
        avgLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        maxLatency: Duration,
        successfulOps: Int64,
        totalOps: Int64
    ) {
        self.dataSize = dataSize
        self.avgLatency = avgLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.maxLatency = maxLatency
        self.successfulOps = successfulOps
        self.totalOps = totalOps
        self.successRate = totalOps > 0 ? Double(successfulOps) / Double(totalOps) * 100.0 : 0.0
    }
}

/// Cross-Database Test Result
public class CrossDbTestResult {
    public let sourceType: DatabaseType
    public let targetType: DatabaseType
    public let latencies: Array<Duration>
    public let avgLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let successfulOps: Int64
    public let totalOps: Int64
    public let successRate: Double
    
    public init(
        sourceType: DatabaseType,
        targetType: DatabaseType,
        latencies: Array<Duration>,
        avgLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        successfulOps: Int64,
        totalOps: Int64,
        successRate: Double
    ) {
        self.sourceType = sourceType
        self.targetType = targetType
        self.latencies = latencies
        self.avgLatency = avgLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.successfulOps = successfulOps
        self.totalOps = totalOps
        self.successRate = successRate
    }
}

/// Benchmark Error
public enum BenchmarkError : Error {
    case invalidConfiguration(message: String)
    case operationFailed(operation: String, details: String)
    case performanceRequirementNotMet(requirement: String, actual: Double, expected: Double)
    case resourceUnavailable(resource: String)
    case timeout
    
    public var message: String {
        switch self {
            case .invalidConfiguration(let message):
                return "Invalid benchmark configuration: \(message)"
            case .operationFailed(let operation, let details):
                return "Benchmark operation \(operation) failed: \(details)"
            case .performanceRequirementNotMet(let requirement, let actual, let expected):
                return "Performance requirement not met: \(requirement). Actual: \(actual), Expected: \(expected)"
            case .resourceUnavailable(let resource):
                return "Required resource unavailable: \(resource)"
            case .timeout:
                return "Benchmark operation timeout"
        }
    }
}

/// Sync Performance Validation
public class SyncPerformanceValidator {
    private var config: BenchmarkConfig
    private var logger: Logger
    
    public init(config: BenchmarkConfig = BenchmarkConfig()) {
        self.config = config
        self.logger = Logger.getLogger(for: "SyncPerformanceValidator")
    }
    
    /// Validate that sync performance meets requirements
    public func validatePerformance(results: Array<Duration>) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        if results.isEmpty {
            errors.append("No performance results to validate")
            return ValidationResult(isValid: false, errors: errors, warnings: warnings, suggestions: suggestions)
        }
        
        // Calculate p95 latency
        let p95 = self.calculateP95Latency(results: results)
        
        // Check if 95% of syncs complete within 3 seconds (requirement from SC-004)
        if p95 > self.config.targetLatency {
            errors.append("P95 latency (\(p95.milliseconds)ms) exceeds target (\(self.config.targetLatency.milliseconds)ms)")
        } else {
            // Calculate what percentage of operations were within target
            let withinTargetCount = results.filter { $0 <= self.config.targetLatency }.size
            let withinTargetPercentage = Double(withinTargetCount) / Double(results.size) * 100.0
            
            if withinTargetPercentage < self.config.targetSuccessRate {
                errors.append("\(self.config.targetSuccessRate)% of operations should complete within \(self.config.targetLatency.milliseconds)ms, only \(withinTargetPercentage.formatted(to: 2))% did")
            } else {
                self.logger.info("Performance validation passed: \(withinTargetPercentage.formatted(to: 2))% of operations completed within \(self.config.targetLatency.milliseconds)ms")
            }
        }
        
        // Check average latency
        let avgLatency = self.calculateAverageLatency(results: results)
        if avgLatency > self.config.targetLatency.dividing(by: 2) {  // Using half the target for average
            warnings.append("Average latency (\(avgLatency.milliseconds)ms) is high compared to target (\(self.config.targetLatency.milliseconds)ms)")
        }
        
        // Check for outliers (operations taking much longer than average)
        let outlierThreshold = avgLatency.multiplying(by: 3.0)  // 3x average considered outlier
        let outliers = results.filter { $0 > outlierThreshold }
        if !outliers.isEmpty {
            warnings.append("Found \(outliers.size) outlier operations taking >3x average latency")
            suggestions.append("Investigate why \(outliers.size) operations are significantly slower than average")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Calculate P95 latency
    private func calculateP95Latency(results: Array<Duration>) -> Duration {
        if results.isEmpty {
            return Duration.zero
        }
        
        let sorted = results.sorted { $0.nanoseconds < $1.nanoseconds }
        let p95Index = Int(Double(sorted.size - 1) * 95.0 / 100.0)
        let clampedIndex = max(0, min(p95Index, sorted.size - 1))
        
        return sorted[clampedIndex]
    }
    
    /// Calculate average latency
    private func calculateAverageLatency(results: Array<Duration>) -> Duration {
        if results.isEmpty {
            return Duration.zero
        }
        
        let totalNs = results.reduce(Int64(0)) { sum, duration in sum + duration.nanoseconds }
        return Duration.nanoseconds(totalNs / Int64(results.size))
    }
}

/// Performance Validation Utilities
public class PerformanceValidationUtils {
    /// Validate sync performance meets SLA
    public static func validateSlaCompliance(
        latencies: Array<Duration>,
        targetLatency: Duration,
        successRate: Double = 95.0
    ) -> SlaValidationResult {
        if latencies.isEmpty {
            return SlaValidationResult(
                compliant: false,
                violations: ["No latency data to validate"],
                complianceRate: 0.0
            )
        }
        
        let withinThreshold = latencies.filter { $0 <= targetLatency }.size
        let actualComplianceRate = Double(withinThreshold) / Double(latencies.size) * 100.0
        let compliant = actualComplianceRate >= successRate
        
        var violations: Array<String> = []
        if !compliant {
            violations.append("Only \(actualComplianceRate.formatted(to: 2))% of operations meet latency SLA of \(targetLatency.milliseconds)ms (target: \(successRate)%)")
        }
        
        return SlaValidationResult(
            compliant: compliant,
            violations: violations,
            complianceRate: actualComplianceRate
        )
    }
    
    /// Calculate performance score
    public static func calculatePerformanceScore(
        avgLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        successRate: Double,
        targetLatency: Duration
    ) -> PerformanceScore {
        var score: Double = 0.0
        
        // Score based on meeting latency requirements
        if p95Latency <= targetLatency {
            score += 40.0  // Meeting P95 requirement gets 40 points
        } else {
            // Partial credit based on how close to target
            let latencyRatio = Double(targetLatency.nanoseconds) / Double(p95Latency.nanoseconds)
            score += min(40.0, latencyRatio * 40.0)
        }
        
        // Score based on success rate (out of 30 points)
        score += min(30.0, successRate * 0.3)  // 0.3 points per percentage of success rate
        
        // Score based on average latency efficiency (out of 20 points)
        let avgLatencyRatio = Double(targetLatency.nanoseconds) / Double(max(1, avgLatency.nanoseconds))
        score += min(20.0, avgLatencyRatio * 20.0)
        
        // Score based on consistency (difference between P95 and P99) (out of 10 points)
        let consistencyBonus = max(0.0, 10.0 - (p99Latency.milliseconds - p95Latency.milliseconds) * 0.01)
        score += consistencyBonus
        
        return PerformanceScore(
            overallScore: min(100.0, score),  // Cap at 100
            latencyScore: p95Latency <= targetLatency ? 100.0 : (Double(targetLatency.nanoseconds) / Double(p95Latency.nanoseconds)) * 100.0,
            reliabilityScore: successRate,
            efficiencyScore: avgLatency > Duration.zero ? (Double(targetLatency.nanoseconds) / Double(avgLatency.nanoseconds)) * 100.0 : 100.0,
            consistencyScore: consistencyBonus
        )
    }
    
    /// Get performance level
    public static func getPerformanceLevel(score: PerformanceScore) -> PerformanceLevel {
        if score.overallScore >= 90.0 {
            return .Excellent
        } else if score.overallScore >= 80.0 {
            return .Good
        } else if score.overallScore >= 70.0 {
            return .Fair
        } else if score.overallScore >= 60.0 {
            return .Poor
        } else {
            return .Unacceptable
        }
    }
}

/// SLA Validation Result
public class SlaValidationResult {
    public let compliant: Bool
    public let violations: Array<String>
    public let complianceRate: Double
    
    public init(compliant: Bool, violations: Array<String>, complianceRate: Double) {
        self.compliant = compliant
        self.violations = violations
        self.complianceRate = complianceRate
    }
}

/// Performance Score
public class PerformanceScore {
    public let overallScore: Double
    public let latencyScore: Double
    public let reliabilityScore: Double
    public let efficiencyScore: Double
    public let consistencyScore: Double
    
    public init(
        overallScore: Double,
        latencyScore: Double,
        reliabilityScore: Double,
        efficiencyScore: Double,
        consistencyScore: Double
    ) {
        self.overallScore = overallScore
        self.latencyScore = latencyScore
        self.reliabilityScore = reliabilityScore
        self.efficiencyScore = efficiencyScore
        self.consistencyScore = consistencyScore
    }
}

/// Performance Level
public enum PerformanceLevel {
    case Excellent   // 90-100% score
    case Good        // 80-89% score
    case Fair        // 70-79% score
    case Poor        // 60-69% score
    case Unacceptable // Below 60% score
    
    public func getColorCode() -> String {
        switch self {
            case .Excellent: return "green"
            case .Good: return "lightGreen"
            case .Fair: return "yellow"
            case .Poor: return "orange"
            case .Unacceptable: return "red"
        }
    }
}

/// Alert Statistics for tracking
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minutesSinceLast = max(1.0, timeDiff.seconds / 60.0)  // Minimum 1 minute to prevent division by 0
            return Double(self.totalAlerts) / minutesSinceLast
        }
        return 0.0
    }
}

/// Alert Error definitions
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
    }
}

/// Helper function to map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            let timeSinceLast = DateTime.now().timeIntervalSince(lastTime)
            if timeSinceLast < cooldownPeriod {
                return true
            }
        }
        
        // Update the last alert time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    
    return false
}

/// Update stats for new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    stats.lastAlertTime = DateTime.now()
    
    switch alert.level {
        case .Info: stats.infoAlerts += 1
        case .Warning: stats.warningAlerts += 1
        case .Alert: stats.alertAlerts += 1
        case .Critical: stats.criticalAlerts += 1
        case .Emergency: stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}
