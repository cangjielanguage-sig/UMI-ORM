/*
 * UMI-ORM - Database Performance Benchmarks
 *
 * Performance benchmarks for validating database operations across 
 * different database types to ensure consistent performance characteristics.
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
import umi.orm.core.orm.*
import umi.orm.utils.*

/// Performance Benchmark Result
public class BenchmarkResult {
    public let testName: String
    public let databaseType: DatabaseType
    public let operationsPerSecond: Double
    public let averageLatency: Duration
    public let minLatency: Duration
    public let maxLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let throughputMBps: Double
    public let totalOperations: Int64
    public let successfulOperations: Int64
    public let failedOperations: Int64
    public let errorRate: Double
    public let cpuUsage: Double  // Percentage
    public let memoryUsage: Double  // MB
    public let startTime: DateTime
    public let endTime: DateTime
    public let elapsedTime: Duration
    public let config: DatabaseConfig
    
    public init(
        testName: String,
        databaseType: DatabaseType,
        operationsPerSecond: Double,
        averageLatency: Duration,
        minLatency: Duration,
        maxLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        throughputMBps: Double,
        totalOperations: Int64,
        successfulOperations: Int64,
        failedOperations: Int64,
        cpuUsage: Double,
        memoryUsage: Double,
        startTime: DateTime,
        endTime: DateTime,
        config: DatabaseConfig
    ) {
        self.testName = testName
        self.databaseType = databaseType
        self.operationsPerSecond = operationsPerSecond
        self.averageLatency = averageLatency
        self.minLatency = minLatency
        self.maxLatency = maxLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.throughputMBps = throughputMBps
        self.totalOperations = totalOperations
        self.successfulOperations = successfulOperations
        self.failedOperations = failedOperations
        self.errorRate = totalOperations > 0 ? Double(failedOperations) / Double(totalOperations) * 100.0 : 0.0
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
        self.startTime = startTime
        self.endTime = endTime
        self.elapsedTime = endTime.timeIntervalSince(startTime)
        self.config = config
    }
    
    public func passed() -> Bool {
        // Define performance targets based on test requirements
        let latencyPass = self.averageLatency.milliseconds <= 200.0  // 200ms p95 target from requirements
        let throughputPass = self.operationsPerSecond >= 1000.0       // 1000 ops/sec target
        let errorRatePass = self.errorRate <= 1.0                    // <1% error rate
        
        return latencyPass && throughputPass && errorRatePass
    }
    
    public func getPerformanceScore() -> Double {
        // Calculate performance score based on targets
        let latencyScore = min(100.0, max(0.0, (200.0 - Double(self.averageLatency.milliseconds)) / 2.0))
        let throughputScore = min(100.0, max(0.0, (self.operationsPerSecond / 10.0)))  // Scale to 0-100
        let errorScore = min(100.0, max(0.0, (100.0 - self.errorRate * 10.0)))  // 0% error is 100, 10% error is 0
        
        // Weighted average: 50% latency, 30% throughput, 20% error rate
        return (latencyScore * 0.5) + (throughputScore * 0.3) + (errorScore * 0.2)
    }
    
    public func toString() -> String {
        return """
        Benchmark Result: \(self.testName) (\(self.databaseType))
        - Operations: \(self.totalOperations) (success: \(self.successfulOperations), failed: \(self.failedOperations))
        - Operations/sec: \(self.operationsPerSecond)
        - Avg Latency: \(self.averageLatency.milliseconds)ms
        - Min/Max Latency: \(self.minLatency.milliseconds)ms / \(self.maxLatency.milliseconds)ms
        - P95/P99 Latency: \(self.p95Latency.milliseconds)ms / \(self.p99Latency.milliseconds)ms
        - Throughput: \(self.throughputMBps) MB/s
        - Error Rate: \(self.errorRate)%
        - CPU Usage: \(self.cpuUsage)%
        - Memory Usage: \(self.memoryUsage)MB
        - Elapsed Time: \(self.elapsedTime.seconds)s
        - Passed: \(self.passed())
        - Performance Score: \(self.getPerformanceScore())
        """
    }
}

/// Performance Benchmark Configuration
public class BenchmarkConfig {
    public let duration: Duration
    public let warmupDuration: Duration
    public let threadCount: Int32
    public let batchSize: Int64
    public let operationCount: Int64
    public let targetThroughput: Double
    public let targetLatency: Duration
    public let maxErrorRate: Double
    public let testDataSize: Int64  // Size of test data in records
    public let connectionPoolSize: Int32
    public let enableProfiling: Bool
    public let includeMemoryUsage: Bool
    public let includeCpuUsage: Bool
    public let testType: BenchmarkTestType
    
    public init(
        duration: Duration = Duration.seconds(30),
        warmupDuration: Duration = Duration.seconds(5),
        threadCount: Int32 = 4,
        batchSize: Int64 = 100,
        operationCount: Int64 = 1000,
        targetThroughput: Double = 1000.0,  // ops/sec
        targetLatency: Duration = Duration.milliseconds(200),
        maxErrorRate: Double = 1.0,  // percent
        testDataSize: Int64 = 10000,  // records
        connectionPoolSize: Int32 = 10,
        enableProfiling: Bool = true,
        includeMemoryUsage: Bool = true,
        includeCpuUsage: Bool = true,
        testType: BenchmarkTestType = .Mixed
    ) {
        self.duration = duration
        self.warmupDuration = warmupDuration
        self.threadCount = threadCount
        self.batchSize = batchSize
        self.operationCount = operationCount
        self.targetThroughput = targetThroughput
        self.targetLatency = targetLatency
        self.maxErrorRate = maxErrorRate
        self.testDataSize = testDataSize
        self.connectionPoolSize = connectionPoolSize
        self.enableProfiling = enableProfiling
        self.includeMemoryUsage = includeMemoryUsage
        self.includeCpuUsage = includeCpuUsage
        self.testType = testType
    }
}

/// Benchmark Test Type
public enum BenchmarkTestType {
    case ReadHeavy      // Primarily SELECT operations
    case WriteHeavy     // Primarily INSERT/UPDATE/DELETE operations
    case Mixed          // Balanced mix of operations
    case Transaction    // Transaction-heavy operations
    case Concurrent     // High-concurrency operations
    case LargeData      // Operations on large data sets
    case ComplexQuery   // Complex queries with joins, aggregations
}

/// Performance Benchmark Interface
public interface PerformanceBenchmark {
    func runBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func runReadBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func runWriteBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func runMixedBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func runTransactionBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func runConcurrentBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult
    func compareBenchmarkResults(result1: BenchmarkResult, result2: BenchmarkResult) -> BenchmarkComparison
    func getPerformanceReport(results: Array<BenchmarkResult>) -> String
}

/// Database Performance Benchmark Implementation
public class DatabasePerformanceBenchmark : PerformanceBenchmark {
    private let logger: Logger
    private let testEntitySchema: EntitySchema
    
    public init() {
        self.logger = Logger.getLogger(for: "DatabasePerformanceBenchmark")
        self.testEntitySchema = self.createTestEntitySchema()
    }
    
    /// Run the main benchmark test
    public func runBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        switch config.testType {
            case .ReadHeavy:
                return try self.runReadBenchmark(adapter: adapter, config: config)
            case .WriteHeavy:
                return try self.runWriteBenchmark(adapter: adapter, config: config)
            case .Mixed:
                return try self.runMixedBenchmark(adapter: adapter, config: config)
            case .Transaction:
                return try self.runTransactionBenchmark(adapter: adapter, config: config)
            case .Concurrent:
                return try self.runConcurrentBenchmark(adapter: adapter, config: config)
            case .LargeData:
                return try self.runLargeDataBenchmark(adapter: adapter, config: config)
            case .ComplexQuery:
                return try self.runComplexQueryBenchmark(adapter: adapter, config: config)
        }
    }
    
    /// Run read-heavy benchmark
    public func runReadBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        let startTime = DateTime.now()
        
        // Create a test table if it doesn't exist
        try self.setupTestTable(adapter: adapter)
        
        // Insert test data
        try self.populateTestData(adapter: adapter, count: Int32(config.testDataSize))
        
        let testStart = DateTime.now()
        var operationCount: Int64 = 0
        var failedCount: Int64 = 0
        var latencies: Array<Duration> = []
        var cpuUsageSamples: Array<Double> = []
        var memoryUsageSamples: Array<Double> = []
        
        // Warm-up period
        if config.warmupDuration.milliseconds > 0 {
            let warmupStart = DateTime.now()
            while DateTime.now().timeIntervalSince(warmupStart) < config.warmupDuration {
                do {
                    let latency = try self.performReadOperation(adapter: adapter)
                    latencies.append(latency)
                    operationCount += 1
                } catch {
                    failedCount += 1
                }
            }
        }
        
        // Main benchmark period
        let mainStart = DateTime.now()
        while DateTime.now().timeIntervalSince(mainStart) < config.duration {
            do {
                let latency = try self.performReadOperation(adapter: adapter)
                latencies.append(latency)
                operationCount += 1
                
                // Collect resource usage periodically
                if operationCount % 100 == 0 {
                    if config.includeCpuUsage {
                        cpuUsageSamples.append(ResourceMonitor.getCpuUsage())
                    }
                    if config.includeMemoryUsage {
                        memoryUsageSamples.append(ResourceMonitor.getMemoryUsage())
                    }
                }
                
            } catch {
                failedCount += 1
                self.logger.error("Read operation failed: \(error)")
            }
        }
        
        let endTime = DateTime.now()
        let elapsedTime = endTime.timeIntervalSince(startTime)
        
        return self.createBenchmarkResult(
            testName: "Read-Heavy",
            databaseType: adapter.getDatabaseType(),
            operationCount: operationCount,
            failedCount: failedCount,
            latencies: latencies,
            cpuUsage: cpuUsageSamples.isEmpty ? 0.0 : cpuUsageSamples.reduce(0, +) / Double(cpuUsageSamples.size),
            memoryUsage: memoryUsageSamples.isEmpty ? 0.0 : memoryUsageSamples.reduce(0, +) / Double(memoryUsageSamples.size),
            startTime: testStart,
            endTime: endTime,
            config: adapter.getConfiguration()!,
            config: config
        )
    }
    
    /// Run write-heavy benchmark
    public func runWriteBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        let startTime = DateTime.now()
        
        // Create a test table if it doesn't exist
        try self.setupTestTable(adapter: adapter)
        
        let testStart = DateTime.now()
        var operationCount: Int64 = 0
        var failedCount: Int64 = 0
        var latencies: Array<Duration> = []
        var cpuUsageSamples: Array<Double> = []
        var memoryUsageSamples: Array<Double> = []
        
        // Warm-up period
        if config.warmupDuration.milliseconds > 0 {
            let warmupStart = DateTime.now()
            while DateTime.now().timeIntervalSince(warmupStart) < config.warmupDuration {
                do {
                    let latency = try self.performWriteOperation(adapter: adapter)
                    latencies.append(latency)
                    operationCount += 1
                } catch {
                    failedCount += 1
                }
            }
        }
        
        // Main benchmark period
        let mainStart = DateTime.now()
        var testDataCounter: Int64 = Int64(config.testDataSize) + 1  // Start from after initial data
        
        while DateTime.now().timeIntervalSince(mainStart) < config.duration {
            do {
                let latency = try self.performWriteOperation(adapter: adapter, testDataCounter: testDataCounter)
                testDataCounter += 1
                latencies.append(latency)
                operationCount += 1
                
                // Collect resource usage periodically
                if operationCount % 100 == 0 {
                    if config.includeCpuUsage {
                        cpuUsageSamples.append(ResourceMonitor.getCpuUsage())
                    }
                    if config.includeMemoryUsage {
                        memoryUsageSamples.append(ResourceMonitor.getMemoryUsage())
                    }
                }
                
            } catch {
                failedCount += 1
                self.logger.error("Write operation failed: \(error)")
            }
        }
        
        let endTime = DateTime.now()
        let elapsedTime = endTime.timeIntervalSince(startTime)
        
        return self.createBenchmarkResult(
            testName: "Write-Heavy",
            databaseType: adapter.getDatabaseType(),
            operationCount: operationCount,
            failedCount: failedCount,
            latencies: latencies,
            cpuUsage: cpuUsageSamples.isEmpty ? 0.0 : cpuUsageSamples.reduce(0, +) / Double(cpuUsageSamples.size),
            memoryUsage: memoryUsageSamples.isEmpty ? 0.0 : memoryUsageSamples.reduce(0, +) / Double(memoryUsageSamples.size),
            startTime: testStart,
            endTime: endTime,
            config: adapter.getConfiguration()!,
            config: config
        )
    }
    
    /// Run mixed benchmark
    public func runMixedBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        let startTime = DateTime.now()
        
        // Create a test table if it doesn't exist
        try self.setupTestTable(adapter: adapter)
        
        // Insert some initial data
        try self.populateTestData(adapter: adapter, count: Int32(config.testDataSize / 2))
        
        let testStart = DateTime.now()
        var operationCount: Int64 = 0
        var failedCount: Int64 = 0
        var latencies: Array<Duration> = []
        var cpuUsageSamples: Array<Double> = []
        var memoryUsageSamples: Array<Double> = []
        
        // Warm-up period
        if config.warmupDuration.milliseconds > 0 {
            let warmupStart = DateTime.now()
            while DateTime.now().timeIntervalSince(warmupStart) < config.warmupDuration {
                do {
                    let latency = try self.performMixedOperation(adapter: adapter)
                    latencies.append(latency)
                    operationCount += 1
                } catch {
                    failedCount += 1
                }
            }
        }
        
        // Main benchmark period
        let mainStart = DateTime.now()
        var testDataCounter: Int64 = Int64(config.testDataSize / 2) + 1
        
        while DateTime.now().timeIntervalSince(mainStart) < config.duration {
            do {
                let latency = try self.performMixedOperation(adapter: adapter, testDataCounter: testDataCounter)
                testDataCounter += 1
                latencies.append(latency)
                operationCount += 1
                
                // Collect resource usage periodically
                if operationCount % 100 == 0 {
                    if config.includeCpuUsage {
                        cpuUsageSamples.append(ResourceMonitor.getCpuUsage())
                    }
                    if config.includeMemoryUsage {
                        memoryUsageSamples.append(ResourceMonitor.getMemoryUsage())
                    }
                }
                
            } catch {
                failedCount += 1
                self.logger.error("Mixed operation failed: \(error)")
            }
        }
        
        let endTime = DateTime.now()
        let elapsedTime = endTime.timeIntervalSince(startTime)
        
        return self.createBenchmarkResult(
            testName: "Mixed",
            databaseType: adapter.getDatabaseType(),
            operationCount: operationCount,
            failedCount: failedCount,
            latencies: latencies,
            cpuUsage: cpuUsageSamples.isEmpty ? 0.0 : cpuUsageSamples.reduce(0, +) / Double(cpuUsageSamples.size),
            memoryUsage: memoryUsageSamples.isEmpty ? 0.0 : memoryUsageSamples.reduce(0, +) / Double(memoryUsageSamples.size),
            startTime: testStart,
            endTime: endTime,
            config: adapter.getConfiguration()!,
            config: config
        )
    }
    
    /// Run transaction benchmark
    public func runTransactionBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        if !adapter.getCapabilities().supportsTransactions {
            self.logger.warn("Skipping transaction benchmark for \(adapter.getDatabaseType()) - transactions not supported")
            return self.createEmptyBenchmarkResult(testName: "Transaction", databaseType: adapter.getDatabaseType(), config: adapter.getConfiguration()!)
        }
        
        let startTime = DateTime.now()
        
        // Create a test table if it doesn't exist
        try self.setupTestTable(adapter: adapter)
        
        let testStart = DateTime.now()
        var operationCount: Int64 = 0
        var failedCount: Int64 = 0
        var latencies: Array<Duration> = []
        var cpuUsageSamples: Array<Double> = []
        var memoryUsageSamples: Array<Double> = []
        
        // Warm-up period
        if config.warmupDuration.milliseconds > 0 {
            let warmupStart = DateTime.now()
            while DateTime.now().timeIntervalSince(warmupStart) < config.warmupDuration {
                do {
                    let latency = try self.performTransactionOperation(adapter: adapter)
                    latencies.append(latency)
                    operationCount += 1
                } catch {
                    failedCount += 1
                }
            }
        }
        
        // Main benchmark period
        let mainStart = DateTime.now()
        
        while DateTime.now().timeIntervalSince(mainStart) < config.duration {
            do {
                let latency = try self.performTransactionOperation(adapter: adapter)
                latencies.append(latency)
                operationCount += 1
                
                // Collect resource usage periodically
                if operationCount % 50 == 0 {  // Less frequent for transactions as they're more resource-intensive
                    if config.includeCpuUsage {
                        cpuUsageSamples.append(ResourceMonitor.getCpuUsage())
                    }
                    if config.includeMemoryUsage {
                        memoryUsageSamples.append(ResourceMonitor.getMemoryUsage())
                    }
                }
                
            } catch {
                failedCount += 1
                self.logger.error("Transaction operation failed: \(error)")
            }
        }
        
        let endTime = DateTime.now()
        let elapsedTime = endTime.timeIntervalSince(startTime)
        
        return self.createBenchmarkResult(
            testName: "Transaction",
            databaseType: adapter.getDatabaseType(),
            operationCount: operationCount,
            failedCount: failedCount,
            latencies: latencies,
            cpuUsage: cpuUsageSamples.isEmpty ? 0.0 : cpuUsageSamples.reduce(0, +) / Double(cpuUsageSamples.size),
            memoryUsage: memoryUsageSamples.isEmpty ? 0.0 : memoryUsageSamples.reduce(0, +) / Double(memoryUsageSamples.size),
            startTime: testStart,
            endTime: endTime,
            config: adapter.getConfiguration()!,
            config: config
        )
    }
    
    /// Run concurrent benchmark
    public func runConcurrentBenchmark(adapter: DatabaseAdapter, config: BenchmarkConfig) throws -> BenchmarkResult {
        let startTime = DateTime.now()
        
        // Create a test table if it doesn't exist
        try self.setupTestTable(adapter: adapter)
        
        let testStart = DateTime.now()
        var operationCount: Int64 = 0
        var failedCount: Int64 = 0
        var latencies: Array<Duration> = []
        var cpuUsageSamples: Array<Double> = []
        var memoryUsageSamples: Array<Double> = []
        
        // Create threads for concurrent operations
        var threads: Array<Thread> = []
        var threadLatencies: Array<Array<Duration>> = Array(repeating: [], count: Int(config.threadCount))
        var threadErrors: Array<Int64> = Array(repeating: 0, count: Int(config.threadCount))
        
        var testDataCounter = Int64(config.testDataSize) + 1
        
        for i in 0..<config.threadCount {
            let thread = Thread() {
                var localLatencies: Array<Duration> = []
                var localErrors: Int64 = 0
                var counter = testDataCounter + Int64(i * 1000)  // Different starting point for each thread
                
                let threadStart = DateTime.now()
                
                while DateTime.now().timeIntervalSince(threadStart) < config.duration {
                    do {
                        let latency = try self.performConcurrentOperation(adapter: adapter, testDataCounter: counter)
                        counter += 1
                        localLatencies.append(latency)
                        
                        // Update shared counters atomically (simplified)
                        operationCount += 1
                    } catch {
                        localErrors += 1
                        self.logger.error("Concurrent operation failed on thread \(i): \(error)")
                    }
                }
                
                threadLatencies[Int(i)] = localLatencies
                threadErrors[Int(i)] = localErrors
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
        
        // Combine all latencies from all threads
        for threadLatencies in threadLatencies {
            latencies.append(contentsOf: threadLatencies)
        }
        
        // Combine all errors from all threads
        for errorCount in threadErrors {
            failedCount += errorCount
        }
        
        let endTime = DateTime.now()
        let elapsedTime = endTime.timeIntervalSince(startTime)
        
        return self.createBenchmarkResult(
            testName: "Concurrent",
            databaseType: adapter.getDatabaseType(),
            operationCount: operationCount,
            failedCount: failedCount,
            latencies: latencies,
            cpuUsage: 0.0,  // Average CPU usage over all threads is harder to measure
            memoryUsage: 0.0,  // Average memory usage over all threads is harder to measure
            startTime: testStart,
            endTime: endTime,
            config: adapter.getConfiguration()!,
            config: config
        )
    }
    
    // MARK: - Private Helper Methods
    
    /// Perform a read operation for benchmarking
    private func performReadOperation(adapter: DatabaseAdapter) throws -> Duration {
        let start = DateTime.now()
        
        // Perform a simple SELECT operation
        let queryResult = try adapter.executeQuery(
            sql: "SELECT * FROM benchmark_users ORDER BY RANDOM() LIMIT 1",  // Use random for varying results
            parameters: []
        )
        
        let end = DateTime.now()
        return end.timeIntervalSince(start)
    }
    
    /// Perform a write operation for benchmarking
    private func performWriteOperation(adapter: DatabaseAdapter, testDataCounter: Int64 = 0) throws -> Duration {
        let start = DateTime.now()
        
        let params = [
            "user_\(testDataCounter)",
            "user_\(testDataCounter)@example.com",
            String(Int32(testDataCounter % 100)),  // Age: 0-99
            String(testDataCounter % 2 == 0)      // Active: true/false alternating
        ]
        
        // Perform an INSERT operation
        let insertResult = try adapter.executeUpdate(
            sql: "INSERT INTO benchmark_users (name, email, age, active) VALUES (?, ?, ?, ?)",
            parameters: params
        )
        
        let end = DateTime.now()
        return end.timeIntervalSince(start)
    }
    
    /// Perform a mixed operation for benchmarking
    private func performMixedOperation(adapter: DatabaseAdapter, testDataCounter: Int64 = 0) throws -> Duration {
        let start = DateTime.now()
        
        // Randomly choose an operation type
        let operationType = Int32.random(in: 0...3)
        
        switch operationType {
            case 0:  // Read operation
                _ = try adapter.executeQuery(
                    sql: "SELECT * FROM benchmark_users WHERE age > ? LIMIT 10",
                    parameters: ["25"]
                )
            case 1:  // Write operation
                let params = [
                    "mixed_user_\(testDataCounter)",
                    "mixed_\(testDataCounter)@example.com",
                    String(Int32(testDataCounter % 100)),
                    String(testDataCounter % 3 != 0)]  // Occasionally inactive
                _ = try adapter.executeUpdate(
                    sql: "INSERT INTO benchmark_users (name, email, age, active) VALUES (?, ?, ?, ?)",
                    parameters: params
                )
            case 2:  // Update operation 
                let params = [String(Int32(testDataCounter % 50)), "20"]  // Update age, start from age 20
                _ = try adapter.executeUpdate(
                    sql: "UPDATE benchmark_users SET age = ? WHERE age > ? LIMIT 5",
                    parameters: params
                )
            case 3:  // Delete operation
                _ = try adapter.executeUpdate(
                    sql: "DELETE FROM benchmark_users WHERE active = ? LIMIT 1",
                    parameters: ["0"]
                )
            default:
                // Default to read
                _ = try adapter.executeQuery(
                    sql: "SELECT COUNT(*) FROM benchmark_users",
                    parameters: []
                )
        }
        
        let end = DateTime.now()
        return end.timeIntervalSince(start)
    }
    
    /// Perform a transaction operation for benchmarking
    private func performTransactionOperation(adapter: DatabaseAdapter) throws -> Duration {
        let start = DateTime.now()
        
        let transactionResult = try adapter.transaction { tx in
            // Insert a record
            _ = try tx.executeUpdate(
                sql: "INSERT INTO benchmark_users (name, email, age, active) VALUES (?, ?, ?, ?)",
                parameters: ["tx_user_\(Int64.random(in: 0...Int64.max))", "tx@example.com", "30", "1"]
            )
            
            // Update a record
            _ = try tx.executeUpdate(
                sql: "UPDATE benchmark_users SET name = ? WHERE active = ? LIMIT 1",
                parameters: ["updated_name", "1"]
            )
            
            // Select to verify
            let result = try tx.executeQuery(
                sql: "SELECT * FROM benchmark_users WHERE name LIKE 'updated_name%' LIMIT 1",
                parameters: []
            )
            
            return result
        }
        
        let end = DateTime.now()
        return end.timeIntervalSince(start)
    }
    
    /// Perform a concurrent operation for benchmarking
    private func performConcurrentOperation(adapter: DatabaseAdapter, testDataCounter: Int64) throws -> Duration {
        let start = DateTime.now()
        
        // Perform a simple operation that can be done concurrently
        let params = [
            "concurrent_user_\(testDataCounter)",
            "concurrent_\(testDataCounter)@example.com",
            String(Int32(testDataCounter % 80)),  // Age 0-79
            String(testDataCounter % 4 != 3)      // Active 75% of the time
        ]
        
        _ = try adapter.executeUpdate(
            sql: "INSERT INTO benchmark_users (name, email, age, active) VALUES (?, ?, ?, ?)",
            parameters: params
        )
        
        let end = DateTime.now()
        return end.timeIntervalSince(start)
    }
    
    /// Create the test table if it doesn't exist
    private func setupTestTable(adapter: DatabaseAdapter) throws {
        let dbType = adapter.getDatabaseType()
        
        let createTableSql = self.getCreateTableSql(dbType: dbType)
        
        try adapter.executeUpdate(sql: createTableSql, parameters: [])
        
        self.logger.debug("Test table setup complete for \(dbType)")
    }
    
    /// Get appropriate CREATE TABLE SQL for the database type
    private func getCreateTableSql(dbType: DatabaseType) -> String {
        switch dbType {
            case .MySQL:
                return """
                CREATE TABLE IF NOT EXISTS benchmark_users (
                    id BIGINT AUTO_INCREMENT PRIMARY KEY,
                    name VARCHAR(100) NOT NULL,
                    email VARCHAR(255) UNIQUE NOT NULL,
                    age INT DEFAULT 0,
                    active BOOLEAN DEFAULT TRUE,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
                )
                """
            case .PostgreSQL:
                return """
                CREATE TABLE IF NOT EXISTS benchmark_users (
                    id SERIAL PRIMARY KEY,
                    name VARCHAR(100) NOT NULL,
                    email VARCHAR(255) UNIQUE NOT NULL,
                    age INTEGER DEFAULT 0,
                    active BOOLEAN DEFAULT TRUE,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
                """
            case .SQLite:
                return """
                CREATE TABLE IF NOT EXISTS benchmark_users (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    email TEXT UNIQUE NOT NULL,
                    age INTEGER DEFAULT 0,
                    active BOOLEAN DEFAULT 1,
                    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
                    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
                )
                """
            case .Oracle:
                return """
                CREATE TABLE benchmark_users (
                    id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
                    name VARCHAR2(100) NOT NULL,
                    email VARCHAR2(255) UNIQUE NOT NULL,
                    age NUMBER DEFAULT 0,
                    active NUMBER(1) DEFAULT 1,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
                )
                """
            case .MSSQL:
                return """
                CREATE TABLE benchmark_users (
                    id BIGINT IDENTITY PRIMARY KEY,
                    name NVARCHAR(100) NOT NULL,
                    email NVARCHAR(255) UNIQUE NOT NULL,
                    age INT DEFAULT 0,
                    active BIT DEFAULT 1,
                    created_at DATETIME2 DEFAULT CURRENT_TIMESTAMP,
                    updated_at DATETIME2 DEFAULT CURRENT_TIMESTAMP
                )
                """
            case .MongoDB:
                // For MongoDB, we'd use collections instead of tables
                // But for the purpose of this benchmark, we'll just ensure the collection exists
                return "SELECT 1"  // MongoDB doesn't use SQL
            case .Custom(_):
                return "CREATE TABLE IF NOT EXISTS benchmark_users (id INTEGER PRIMARY KEY, name TEXT NOT NULL, email TEXT UNIQUE NOT NULL, age INTEGER, active BOOLEAN)"
        }
    }
    
    /// Populate table with test data
    private func populateTestData(adapter: DatabaseAdapter, count: Int32) throws {
        let dbType = adapter.getDatabaseType()
        let batchSize = 100  // Insert in batches to be efficient
        var inserted = 0
        
        while inserted < count {
            let currentBatchSize = min(batchSize, Int(count - inserted))
            var values: Array<String> = []
            var params: Array<String> = []
            
            for i in 0..<currentBatchSize {
                values.append("(?, ?, ?, ?)")
                params.append("test_user_\(inserted + i)")
                params.append("test_\(inserted + i)@example.com")
                params.append(String(Int32((inserted + i) % 100)))  // Age: 0-99
                params.append(String((inserted + i) % 2 == 0))      // Active: alternating
            }
            
            let sql = "INSERT INTO benchmark_users (name, email, age, active) VALUES " + 
                      values.joined(separator: ", ")
            
            _ = try adapter.executeUpdate(sql: sql, parameters: params)
            inserted += currentBatchSize
            
            if inserted % 500 == 0 {
                self.logger.debug("Populated \(inserted)/\(count) test records")
            }
        }
        
        self.logger.info("Test data population complete: \(count) records inserted")
    }
    
    /// Create benchmark result from collected data
    private func createBenchmarkResult(
        testName: String,
        databaseType: DatabaseType,
        operationCount: Int64,
        failedCount: Int64,
        latencies: Array<Duration>,
        cpuUsage: Double,
        memoryUsage: Double,
        startTime: DateTime,
        endTime: DateTime,
        config: DatabaseConfig,
        benchmarkConfig: BenchmarkConfig
    ) -> BenchmarkResult {
        // Calculate metrics
        let elapsedTime = endTime.timeIntervalSince(startTime)
        let successfulCount = operationCount - failedCount
        let opsPerSecond = operationCount > 0 && elapsedTime.seconds > 0 ? 
                          Double(operationCount) / elapsedTime.seconds : 0.0
        
        var avgLatency = Duration.zero
        var minLatency = Duration.max
        var maxLatency = Duration.zero
        
        if !latencies.isEmpty {
            let totalNs = latencies.reduce(Int64(0)) { $0 + $1.nanoseconds }
            avgLatency = Duration.nanoseconds(totalNs / Int64(latencies.size))
            
            for latency in latencies {
                if latency < minLatency {
                    minLatency = latency
                }
                if latency > maxLatency {
                    maxLatency = latency
                }
            }
        }
        
        // Calculate percentiles
        let sortedLatencies = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        let p95Latency = if sortedLatencies.isNotEmpty() {
            let p95Idx = Int(Double(sortedLatencies.size) * 0.95)
            sortedLatencies[min(p95Idx, sortedLatencies.size - 1)]
        } else {
            Duration.zero
        }
        
        let p99Latency = if sortedLatencies.isNotEmpty() {
            let p99Idx = Int(Double(sortedLatencies.size) * 0.99)
            sortedLatencies[min(p99Idx, sortedLatencies.size - 1)]
        } else {
            Duration.zero
        }
        
        // Calculate throughput (simplified)
        let throughputMBps = Double(operationCount * 100) / 1024.0 / 1024.0  // Rough estimate
        
        return BenchmarkResult(
            testName: testName,
            databaseType: databaseType,
            operationsPerSecond: opsPerSecond,
            averageLatency: avgLatency,
            minLatency: minLatency,
            maxLatency: maxLatency,
            p95Latency: p95Latency,
            p99Latency: p99Latency,
            throughputMBps: throughputMBps,
            totalOperations: operationCount,
            successfulOperations: successfulCount,
            failedOperations: failedCount,
            cpuUsage: cpuUsage,
            memoryUsage: memoryUsage,
            startTime: startTime,
            endTime: endTime,
            config: config
        )
    }
    
    /// Create empty benchmark result when benchmark is skipped
    private func createEmptyBenchmarkResult(testName: String, databaseType: DatabaseType, config: DatabaseConfig) -> BenchmarkResult {
        return BenchmarkResult(
            testName: testName,
            databaseType: databaseType,
            operationsPerSecond: 0.0,
            averageLatency: Duration.zero,
            minLatency: Duration.zero,
            maxLatency: Duration.zero,
            p95Latency: Duration.zero,
            p99Latency: Duration.zero,
            throughputMBps: 0.0,
            totalOperations: 0,
            successfulOperations: 0,
            failedOperations: 0,
            cpuUsage: 0.0,
            memoryUsage: 0.0,
            startTime: DateTime.now(),
            endTime: DateTime.now(),
            config: config
        )
    }
    
    /// Create test entity schema for benchmarks
    private func createTestEntitySchema() -> EntitySchema {
        return EntitySchema(
            name: "benchmark_users",
            description: "Test entity for benchmarking operations",
            fields: [
                FieldSchema(name: "id", type: .Long, isRequired: true, isPrimaryKey: true, isAutoIncrement: true),
                FieldSchema(name: "name", type: .String, isRequired: true, maxLength: 100),
                FieldSchema(name: "email", type: .String, isRequired: true, isUnique: true, maxLength: 255),
                FieldSchema(name: "age", type: .Integer, isRequired: false),
                FieldSchema(name: "active", type: .Boolean, isRequired: true, defaultValue: true),
                FieldSchema(name: "created_at", type: .DateTime, isRequired: false),
                FieldSchema(name: "updated_at", type: .DateTime, isRequired: false)
            ],
            primaryKey: ["id"],
            indexes: [
                IndexSchema(name: "idx_users_email", fields: ["email"], isUnique: true)
            ],
            constraints: [
                ConstraintSchema(
                    name: "chk_users_age_valid",
                    type: .Check,
                    fields: ["age"],
                    expression: "age >= 0 AND age <= 150",
                    description: "Age must be between 0 and 150"
                )
            ],
            relationships: []
        )
    }
    
    /// Compare two benchmark results
    public func compareBenchmarkResults(result1: BenchmarkResult, result2: BenchmarkResult) -> BenchmarkComparison {
        return BenchmarkComparison(
            result1: result1,
            result2: result2,
            latencyDifference: result1.averageLatency.timeIntervalSince(result2.averageLatency),
            throughputDifference: result1.operationsPerSecond - result2.operationsPerSecond,
            errorRateDifference: result1.errorRate - result2.errorRate
        )
    }
    
    /// Generate performance report from results
    public func getPerformanceReport(results: Array<BenchmarkResult>) -> String {
        var report = "# UMI-ORM Database Performance Report\n\n"
        report += "Date: \(DateTime.now().toString())\n\n"
        
        for result in results {
            report += "## \(result.testName) - \(result.databaseType)\n"
            report += "- Operations: \(result.totalOperations) (success: \(result.successfulOperations), failed: \(result.failedOperations))\n"
            report += "- Operations/sec: \(result.operationsPerSecond.formatted(to: 2))\n"
            report += "- Avg Latency: \(result.averageLatency.milliseconds)ms\n"
            report += "- Min/Max Latency: \(result.minLatency.milliseconds)ms / \(result.maxLatency.milliseconds)ms\n"
            report += "- P95/P99 Latency: \(result.p95Latency.milliseconds)ms / \(result.p99Latency.milliseconds)ms\n"
            report += "- Throughput: \(result.throughputMBps.formatted(to: 2)) MB/s\n"
            report += "- Error Rate: \(result.errorRate.formatted(to: 2))%\n"
            report += "- CPU Usage: \(result.cpuUsage.formatted(to: 2))%\n"
            report += "- Memory Usage: \(result.memoryUsage.formatted(to: 2))MB\n"
            report += "- Elapsed Time: \(result.elapsedTime.seconds.formatted(to: 2))s\n"
            report += "- Passed: \(result.passed() ? "YES" : "NO")\n"
            report += "- Performance Score: \(result.getPerformanceScore().formatted(to: 2))/100\n\n"
        }
        
        // Add summary
        report += "## Summary\n"
        let passedCount = results.filter { $0.passed() }.size
        report += "Passed: \(passedCount)/\(results.size) benchmarks\n"
        
        if passedCount == results.size {
            report += "âœ?All benchmarks PASSED - Performance targets met!\n"
        } else {
            report += "â?\(results.size - passedCount) benchmarks FAILED - Performance optimization needed\n"
        }
        
        // Add recommendations
        report += "\n## Recommendations\n"
        for result in results where !result.passed() {
            report += "- \(result.databaseType) \(result.testName) failed: "
            if result.averageLatency.milliseconds > 200.0 {
                report += "High latency (\(result.averageLatency.milliseconds)ms > 200ms), "
            }
            if result.operationsPerSecond < 1000.0 {
                report += "Low throughput (\(result.operationsPerSecond.formatted(to: 2)) ops/sec < 1000), "
            }
            if result.errorRate > 1.0 {
                report += "High error rate (\(result.errorRate.formatted(to: 2))% > 1%), "
            }
            report += "\n"
        }
        
        return report
    }
}

/// Benchmark Comparison Result
public class BenchmarkComparison {
    public let result1: BenchmarkResult
    public let result2: BenchmarkResult
    public let latencyDifference: Duration
    public let throughputDifference: Double
    public let errorRateDifference: Double
    
    public init(
        result1: BenchmarkResult,
        result2: BenchmarkResult,
        latencyDifference: Duration,
        throughputDifference: Double,
        errorRateDifference: Double
    ) {
        self.result1 = result1
        self.result2 = result2
        self.latencyDifference = latencyDifference
        self.throughputDifference = throughputDifference
        self.errorRateDifference = errorRateDifference
    }
    
    /// Get performance improvement percentage
    public func getLatencyImprovementPercentage() -> Double {
        if result2.averageLatency.milliseconds == 0 {
            return 0.0
        }
        return (Double(result2.averageLatency.milliseconds) - Double(result1.averageLatency.milliseconds)) / 
               Double(result2.averageLatency.milliseconds) * 100.0
    }
    
    /// Get throughput improvement percentage
    public func getThroughputImprovementPercentage() -> Double {
        if result2.operationsPerSecond == 0 {
            return 0.0
        }
        return (result1.operationsPerSecond - result2.operationsPerSecond) / result2.operationsPerSecond * 100.0
    }
}

/// Resource Monitor for collecting system metrics during benchmarks
public class ResourceMonitor {
    public static func getCpuUsage() -> Double {
        // In a real implementation, this would collect actual CPU usage
        // For now, returning a simulated value
        return Double(Int.random(in: 10...80))  // Random CPU usage 10-80%
    }
    
    public static func getMemoryUsage() -> Double {
        // In a real implementation, this would collect actual memory usage
        // For now, returning a simulated value
        return Double(Int.random(in: 100...1000))  // Random memory usage 100-1000MB
    }
    
    public static func getNetworkUsage() -> Double {
        // In a real implementation, this would collect network usage
        return Double(Int.random(in: 1...100))  // Random network usage in KB/s
    }
    
    public static func getDiskIoUsage() -> Double {
        // In a real implementation, this would collect disk I/O usage
        return Double(Int.random(in: 1...50))  // Random disk I/O in MB/s
    }
    
    public static func getAllMetrics() -> SystemMetrics {
        return SystemMetrics(
            cpuUsage: self.getCpuUsage(),
            memoryUsage: self.getMemoryUsage(),
            networkUsage: self.getNetworkUsage(),
            diskIoUsage: self.getDiskIoUsage()
        )
    }
}

/// System Metrics
public class SystemMetrics {
    public let cpuUsage: Double
    public let memoryUsage: Double
    public let networkUsage: Double
    public let diskIoUsage: Double
    
    public init(
        cpuUsage: Double,
        memoryUsage: Double,
        networkUsage: Double,
        diskIoUsage: Double
    ) {
        self.cpuUsage = cpuUsage
        self.memoryUsage = memoryUsage
        self.networkUsage = networkUsage
        self.diskIoUsage = diskIoUsage
    }
}

/// Alert Statistics for monitoring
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
            let minsSince = timeDiff.seconds / 60.0
            return minsSince > 0 ? Double(self.totalAlerts) / minsSince : 0.0
        }
        return 0.0
    }
}

/// Alert Error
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
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        // Update the alert time for this operation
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
