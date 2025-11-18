/*
 * UMI-ORM - Automated Sync Performance Tests with SLA Validation
 *
 * Acceptance tests for sync performance that validate Service Level Agreements (SLA)
 * ensuring that 95% of sync operations complete within 3 seconds.
 */

package umi.orm.tests.acceptance.us3_sync_performance

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.core.sync.*
import umi.orm.core.orm.*
import umi.orm.utils.*

@TestClass
public class AutomatedSyncPerformanceAcceptanceTest {
    private var syncEngine: SyncEngine?
    private var sourceAdapter: DatabaseAdapter?
    private var targetAdapter: DatabaseAdapter?
    private var logger: Logger
    private var performanceValidator: SyncPerformanceValidator?
    private var latencyMonitor: LatencyMonitor?
    private var testConfig: PerformanceTestConfig
    
    public init() {
        self.logger = Logger.getLogger(for: "AutomatedSyncPerformanceAcceptanceTest")
        self.testConfig = PerformanceTestConfig()
    }
    
    @Before
    public func setUp() throws {
        self.logger.info("Setting up automated sync performance acceptance tests")
        
        // Setup test databases
        let sourceConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:source",
            username: "",
            password: "",
            options: ["foreign_keys": "ON", "journal_mode": "WAL"],
            poolSize: 10
        )
        
        let targetConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:target",
            username: "",
            password: "",
            options: ["foreign_keys": "ON", "journal_mode": "WAL"],
            poolSize: 10
        )
        
        self.sourceAdapter = SQLiteAdapter(config: sourceConfig)
        self.targetAdapter = SQLiteAdapter(config: targetConfig)
        
        try self.sourceAdapter!.connect(config: sourceConfig)
        try self.targetAdapter!.connect(config: targetConfig)
        
        // Initialize sync engine
        let syncConfig = SyncConfig(
            batchSize: self.testConfig.defaultBatchSize,
            maxRetries: 3,
            retryDelay: Duration.milliseconds(100),
            conflictResolution: .LastWriteWins,
            enableChangeDetection: true,
            syncTimeout: Duration.seconds(30),
            maxSyncLatencyThreshold: Duration.milliseconds(500),
            maxErrorRateThreshold: 5.0
        )
        
        self.syncEngine = SyncEngine(
            sourceAdapter: self.sourceAdapter!,
            targetAdapter: self.targetAdapter!,
            config: syncConfig
        )
        
        // Create latency monitor for tracking
        self.latencyMonitor = LatencyMonitor(
            targetLatency: self.testConfig.slaTargetLatency
        )
        
        // Create performance validator
        self.performanceValidator = SyncPerformanceValidator(
            config: PerformanceValidationConfig(
                targetLatency: self.testConfig.slaTargetLatency,
                complianceThreshold: self.testConfig.slaComplianceThreshold,
                measurementWindow: self.testConfig.measurementWindow,
                sampleSize: self.testConfig.defaultSampleSize,
                enableContinuousMonitoring: true
            ),
            latencyMonitor: self.latencyMonitor!
        )
        
        // Create test tables
        try self.createTestTables()
        
        self.logger.info("Automated sync performance acceptance tests setup complete")
    }
    
    @After
    public func tearDown() throws {
        self.logger.info("Tearing down automated sync performance acceptance tests")
        
        if let source = self.sourceAdapter {
            try source.disconnect()
        }
        
        if let target = self.targetAdapter {
            try target.disconnect()
        }
        
        self.syncEngine = None
        self.sourceAdapter = None
        self.targetAdapter = None
        self.performanceValidator = None
        self.latencyMonitor = None
        
        self.logger.info("Automated sync performance acceptance tests teardown complete")
    }
    
    /// Main acceptance test: Validate that 95% of syncs complete within 3 seconds (SC-004 requirement)
    @Test
    public func testSyncPerformanceSLAValidation() throws {
        self.logger.info("Starting main sync performance SLA validation test")
        
        // Requirement from SC-004: 95% of syncs complete within 3 seconds
        let targetLatency = Duration.seconds(3)  // 3 seconds target
        let targetCompliance = 95.0  // 95% compliance
        
        // Generate test data of various sizes
        try self.generateTestDataForPerformanceTest()
        
        var latencies: Array<Duration> = []
        let operationCount = self.testConfig.acceptanceTestOperationCount
        
        self.logger.info("Executing \(operationCount) sync operations for SLA validation")
        
        // Warm-up period
        self.logger.info("Running warm-up operations: \(self.testConfig.warmupCount)")
        for i in 0..<self.testConfig.warmupCount {
            _ = try self.executeSimpleSync()
        }
        
        // Clear latency monitor for actual test
        self.latencyMonitor?.reset()
        
        // Execute performance test operations
        for i in 0..<operationCount {
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSync()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    latencies.append(opDuration)
                    
                    // Log to latency monitor
                    if let operationId = result.operationId {
                        try self.latencyMonitor?.recordLatency(operationId: operationId, latency: opDuration)
                    }
                } else {
                    // Treat failed operations as very long operations for SLA purposes
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    latencies.append(Duration.seconds(30))  // Use 30s as failed operation latency
                    self.logger.warn("Sync operation \(i) failed")
                }
            } catch error {
                // Log errors but continue with test
                let opDuration = DateTime.now().timeIntervalSince(opStart)
                latencies.append(Duration.seconds(30))  // Use 30s as failed operation latency
                self.logger.error("Sync operation \(i) threw error: \(error)")
            }
            
            if (i + 1) % 100 == 0 {
                self.logger.info("Completed \(i + 1)/\(operationCount) operations")
            }
        }
        
        // Validate performance against SLA requirements
        let validator = self.performanceValidator!
        let validationResult = validator.validatePerformance(latencies: latencies)
        
        self.logger.info("=== SYNC PERFORMANCE SLA VALIDATION RESULTS ===")
        self.logger.info("Total Operations: \(validationResult.totalOperations)")
        self.logger.info("Compliant Operations: \(validationResult.compliantOperations)")
        self.logger.info("Non-compliant Operations: \(validationResult.nonCompliantOperations)")
        self.logger.info("Compliance Rate: \(validationResult.complianceRate.formatted(to: 2))%")
        self.logger.info("Target Compliance: \(targetCompliance)%")
        self.logger.info("Target Latency: \(targetLatency.milliseconds)ms")
        self.logger.info("Average Latency: \(validationResult.avgLatency.milliseconds)ms")
        self.logger.info("P95 Latency: \(validationResult.p95Latency.milliseconds)ms")
        self.logger.info("P99 Latency: \(validationResult.p99Latency.milliseconds)ms")
        self.logger.info("Max Latency: \(validationResult.maxLatency.milliseconds)ms")
        self.logger.info("Min Latency: \(validationResult.minLatency.milliseconds)ms")
        self.logger.info("Throughput: \(validationResult.throughput.formatted(to: 2)) ops/sec")
        self.logger.info("===============================================")
        
        // Validate SLA compliance requirements
        assertTrue(
            validationResult.complianceRate >= targetCompliance,
            message: "Sync performance must meet SLA: \(targetCompliance)% of operations under \(targetLatency.milliseconds)ms. Actual: \(validationResult.complianceRate.formatted(to: 2))%"
        )
        
        assertTrue(
            validationResult.p95Latency <= targetLatency,
            message: "P95 latency must be <= \(targetLatency.milliseconds)ms. Actual: \(validationResult.p95Latency.milliseconds)ms"
        )
        
        // Also validate that error rate is acceptable (less than 5%)
        let actualErrorRate = Double(validationResult.nonCompliantOperations) / Double(validationResult.totalOperations) * 100.0
        assertTrue(
            actualErrorRate <= 5.0,
            message: "Error rate must be <= 5%. Actual: \(actualErrorRate.formatted(to: 2))%"
        )
        
        self.logger.info("âœ?Sync performance SLA validation PASSED")
    }
    
    /// Test performance under different data sizes
    @Test
    public func testPerformanceUnderDifferentDataSizes() throws {
        self.logger.info("Testing sync performance under different data sizes")
        
        let dataSizes = [50, 100, 500, 1000, 2000]  // Different data sizes to test
        var results: Array<DataSizeTestResult> = []
        
        for size in dataSizes {
            self.logger.info("Testing with \(size) records")
            
            // Clear previous data
            try self.clearTestData()
            
            // Generate test data for this size
            try self.generateTestData(count: size)
            
            // Execute sync operations and measure performance
            let sizeStart = DateTime.now()
            var sizeLatencies: Array<Duration> = []
            let opsForSize = max(10, Int(self.testConfig.acceptanceTestOperationCount / 10))  // Smaller sample for different sizes
            
            for i in 0..<opsForSize {
                let opStart = DateTime.now()
                
                do {
                    let result = try self.executeSimpleSync()
                    
                    if result.success {
                        let opDuration = DateTime.now().timeIntervalSince(opStart)
                        sizeLatencies.append(opDuration)
                    } else {
                        let opDuration = DateTime.now().timeIntervalSince(opStart)
                        sizeLatencies.append(Duration.seconds(30))  // Failed ops treated as 30s
                    }
                } catch error {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    sizeLatencies.append(Duration.seconds(30))  // Failed ops treated as 30s
                    self.logger.error("Operation with \(size) records failed: \(error)")
                }
            }
            
            let sizeEnd = DateTime.now()
            let sizeDuration = sizeEnd.timeIntervalSince(sizeStart)
            
            let avgLatency = self.calculateAverage(latencies: sizeLatencies)
            let p95Latency = self.calculatePercentile(latencies: sizeLatencies, percentile: 95.0)
            let complianceRate = self.calculateSlaCompliance(latencies: sizeLatencies, target: self.testConfig.slaTargetLatency)
            
            let sizeResult = DataSizeTestResult(
                dataSize: size,
                averageLatency: avgLatency,
                p95Latency: p95Latency,
                complianceRate: complianceRate,
                totalOperations: Int64(sizeLatencies.size),
                totalTime: sizeDuration
            )
            
            results.append(sizeResult)
            
            self.logger.info("Data size \(size): Avg=\(avgLatency.milliseconds)ms, P95=\(p95Latency.milliseconds)ms, Compliance=\(complianceRate.formatted(to: 2))%")
        }
        
        // Validate that performance scales appropriately
        for result in results {
            assertTrue(
                result.p95Latency <= self.testConfig.slaTargetLatency,
                message: "For data size \(result.dataSize), P95 latency \(result.p95Latency.milliseconds)ms should be <= SLA target \(self.testConfig.slaTargetLatency.milliseconds)ms"
            )
            
            assertTrue(
                result.complianceRate >= self.testConfig.slaComplianceThreshold,
                message: "For data size \(result.dataSize), compliance rate \(result.complianceRate.formatted(to: 2))% should be >= SLA threshold \(self.testConfig.slaComplianceThreshold)%"
            )
        }
        
        self.logger.info("âœ?Performance under different data sizes test PASSED")
    }
    
    /// Test concurrent performance
    @Test
    public func testConcurrentSyncPerformance() throws {
        self.logger.info("Testing concurrent sync performance with SLA validation")
        
        let concurrentLevels = [1, 2, 4, 8, 16]  // Different concurrency levels
        var results: Array<ConcurrencyTestResult> = []
        
        for concurrency in concurrentLevels {
            self.logger.info("Testing with \(concurrency) concurrent sync operations")
            
            // Clear previous data and create fresh test data
            try self.clearTestData()
            try self.generateTestData(count: 1000)
            
            var latencies: Array<Duration> = []
            let opsPerThread = max(5, Int(self.testConfig.acceptanceTestOperationCount / (concurrency * 2)))
            var errors: Int64 = 0
            
            let startTime = DateTime.now()
            var threads: Array<Thread> = []
            
            // Create concurrent threads performing sync operations
            for threadId in 0..<concurrency {
                let thread = Thread() {
                    for i in 0..<opsPerThread {
                        let opStart = DateTime.now()
                        
                        do {
                            let result = try self.executeSimpleSync()
                            
                            if result.success {
                                let opDuration = DateTime.now().timeIntervalSince(opStart)
                                latencies.append(opDuration)
                            } else {
                                let opDuration = DateTime.now().timeIntervalSince(opStart)
                                latencies.append(Duration.seconds(30))  // Failed ops treated as 30s
                            }
                        } catch error {
                            let opDuration = DateTime.now().timeIntervalSince(opStart)
                            latencies.append(Duration.seconds(30))  // Failed ops treated as 30s
                            errors += 1
                            self.logger.error("Concurrent operation failed on thread \(threadId): \(error)")
                        }
                    }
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
            
            let endTime = DateTime.now()
            let totalDuration = endTime.timeIntervalSince(startTime)
            
            let avgLatency = self.calculateAverage(latencies: latencies)
            let p95Latency = self.calculatePercentile(latencies: latencies, percentile: 95.0)
            let p99Latency = self.calculatePercentile(latencies: latencies, percentile: 99.0)
            let complianceRate = self.calculateSlaCompliance(latencies: latencies, target: self.testConfig.slaTargetLatency)
            let throughput = Double(latencies.size) / totalDuration.seconds
            
            let concurrencyResult = ConcurrencyTestResult(
                concurrencyLevel: concurrency,
                averageLatency: avgLatency,
                p95Latency: p95Latency,
                p99Latency: p99Latency,
                complianceRate: complianceRate,
                totalOperations: Int64(latencies.size),
                errorCount: errors,
                totalTime: totalDuration,
                throughput: throughput
            )
            
            results.append(concurrencyResult)
            
            self.logger.info(
                "Concurrency \(concurrency): Avg=\(avgLatency.milliseconds)ms, " +
                "P95=\(p95Latency.milliseconds)ms, " +
                "P99=\(p99Latency.milliseconds)ms, " +
                "Compliance=\(complianceRate.formatted(to: 2))%, " +
                "Throughput=\(throughput.formatted(to: 2)) ops/sec"
            )
        }
        
        // Validate performance under concurrency
        for result in results {
            // Performance may degrade under high concurrency, but should stay within SLA
            XCTAssertTrue(
                result.p95Latency <= self.testConfig.slaTargetLatency.multiplying(by: 2.0),  // Allow 2x for high concurrency
                message: "Under concurrency \(result.concurrencyLevel), P95 latency \(result.p95Latency.milliseconds)ms should be <= \(self.testConfig.slaTargetLatency.multiplying(by: 2.0).milliseconds)ms"
            )
            
            // For lower concurrency levels, enforce strict SLA
            if result.concurrencyLevel <= 4 {
                XCTAssertTrue(
                    result.p95Latency <= self.testConfig.slaTargetLatency,
                    message: "Under low concurrency (\(result.concurrencyLevel)), P95 latency should meet strict SLA: \(result.p95Latency.milliseconds)ms <= \(self.testConfig.slaTargetLatency.milliseconds)ms"
                )
                
                XCTAssertTrue(
                    result.complianceRate >= self.testConfig.slaComplianceThreshold,
                    message: "Under low concurrency (\(result.concurrencyLevel)), compliance rate should be >= \(self.testConfig.slaComplianceThreshold)%, actual: \(result.complianceRate.formatted(to: 2))%"
                )
            }
        }
        
        self.logger.info("âœ?Concurrent sync performance test PASSED")
    }
    
    /// Test performance degradation detection
    @Test
    public func testPerformanceDegradationDetection() throws {
        self.logger.info("Testing performance degradation detection")
        
        // Baseline performance test
        let baselineStart = DateTime.now()
        var baselineLatencies: Array<Duration> = []
        let baselineCount = self.testConfig.baselineOperationCount
        
        for i in 0..<baselineCount {
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSync()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    baselineLatencies.append(opDuration)
                } else {
                    baselineLatencies.append(Duration.seconds(30))
                }
            } catch error {
                baselineLatencies.append(Duration.seconds(30))
                self.logger.error("Baseline operation failed: \(error)")
            }
        }
        
        let baselineEnd = DateTime.now()
        let baselineAvgLatency = self.calculateAverage(latencies: baselineLatencies)
        let baselineP95 = self.calculatePercentile(latencies: baselineLatencies, percentile: 95.0)
        
        self.logger.info("Baseline performance - Avg: \(baselineAvgLatency.milliseconds)ms, P95: \(baselineP95.milliseconds)ms")
        
        // Simulate performance degradation by creating artificial load
        // In a real test, this might involve other operations competing for resources
        
        // Run performance test under load simulation
        let loadStart = DateTime.now()
        var loadLatencies: Array<Duration> = []
        let loadCount = self.testConfig.acceptanceTestOperationCount
        
        for i in 0..<loadCount {
            // Simulate additional load by adding small delays
            Thread.sleep(Duration.milliseconds(5))  // Artificial load simulation
            
            let opStart = DateTime.now()
            
            do {
                let result = try self.executeSimpleSync()
                
                if result.success {
                    let opDuration = DateTime.now().timeIntervalSince(opStart)
                    loadLatencies.append(opDuration)
                } else {
                    loadLatencies.append(Duration.seconds(30))
                }
            } catch error {
                loadLatencies.append(Duration.seconds(30))
                self.logger.error("Load test operation failed: \(error)")
            }
        }
        
        let loadEnd = DateTime.now()
        let loadAvgLatency = self.calculateAverage(latencies: loadLatencies)
        let loadP95 = self.calculatePercentile(latencies: loadLatencies, percentile: 95.0)
        let loadCompliance = self.calculateSlaCompliance(latencies: loadLatencies, target: self.testConfig.slaTargetLatency)
        
        self.logger.info("Simulated load performance - Avg: \(loadAvgLatency.milliseconds)ms, P95: \(loadP95.milliseconds)ms, Compliance: \(loadCompliance.formatted(to: 2))%")
        
        // The load simulation may not actually cause performance degradation with SQLite,
        // but the test validates the ability to measure and compare performance under different conditions
        let degradationRate = self.calculatePerformanceDegradationRate(
            baseline: baselineP95,
            current: loadP95
        )
        
        self.logger.info("Performance degradation rate: \(degradationRate.formatted(to: 2))%")
        
        // Validate that compliance is still acceptable even under simulated load
        XCTAssertTrue(
            loadCompliance >= self.testConfig.minAcceptableCompliance,
            message: "Even under load, compliance should be >= \(self.testConfig.minAcceptableCompliance)%, actual: \(loadCompliance.formatted(to: 2))%"
        )
        
        self.logger.info("âœ?Performance degradation detection test PASSED")
    }
    
    /// Test sync operation performance for different sync types
    @Test
    public func testPerformanceForDifferentSyncTypes() throws {
        self.logger.info("Testing performance across different sync operation types")
        
        let syncTypes = [
            (SyncType.FullSync, "Full Sync"),
            (SyncType.IncrementalSync, "Incremental Sync"),
            (SyncType.RealTimeSync, "Real-time Sync")
        ]
        
        var results: Array<SyncTypePerformanceResult> = []
        
        for (syncType, typeName) in syncTypes {
            self.logger.info("Testing performance for \(typeName)")
            
            // Clear and set up appropriate data for the sync type
            try self.clearTestData()
            
            if syncType == .FullSync {
                // For full sync, we'll start with more data
                try self.generateTestData(count: 5000)
            } else if syncType == .IncrementalSync {
                // For incremental, we'll use moderate amount of data
                try self.generateTestData(count: 1000)
            } else {
                // For real-time, we'll use smaller amount of data
                try self.generateTestData(count: 100)
            }
            
            var latencies: Array<Duration> = []
            let opsCount = self.testConfig.syncTypeTestOperationCount
            
            for i in 0..<opsCount {
                let opStart = DateTime.now()
                
                do {
                    let result = try self.executeSyncOfType(syncType: syncType)
                    
                    if result.success {
                        let opDuration = DateTime.now().timeIntervalSince(opStart)
                        latencies.append(opDuration)
                    } else {
                        latencies.append(Duration.seconds(30))
                    }
                } catch error {
                    latencies.append(Duration.seconds(30))
                    self.logger.error("\(typeName) operation failed: \(error)")
                }
            }
            
            let avgLatency = self.calculateAverage(latencies: latencies)
            let p95Latency = self.calculatePercentile(latencies: latencies, percentile: 95.0)
            let complianceRate = self.calculateSlaCompliance(latencies: latencies, target: self.testConfig.slaTargetLatency)
            
            let typeResult = SyncTypePerformanceResult(
                syncType: syncType,
                typeName: typeName,
                averageLatency: avgLatency,
                p95Latency: p95Latency,
                complianceRate: complianceRate,
                totalOperations: Int64(latencies.size)
            )
            
            results.append(typeResult)
            
            self.logger.info(
                "\(typeName) sync: Avg=\(avgLatency.milliseconds)ms, " +
                "P95=\(p95Latency.milliseconds)ms, " +
                "Compliance=\(complianceRate.formatted(to: 2))%"
            )
        }
        
        // Validate performance for each sync type
        for result in results {
            // Real-time sync has stricter requirements
            let targetLatency = result.syncType == .RealTimeSync ? 
                self.testConfig.realTimeSyncTargetLatency : 
                self.testConfig.slaTargetLatency
            
            XCTAssertTrue(
                result.p95Latency <= targetLatency,
                message: "\(result.typeName) sync must meet performance target: \(result.p95Latency.milliseconds)ms <= \(targetLatency.milliseconds)ms"
            )
            
            XCTAssertTrue(
                result.complianceRate >= self.testConfig.slaComplianceThreshold,
                message: "\(result.typeName) sync compliance must be >= \(self.testConfig.slaComplianceThreshold)%, actual: \(result.complianceRate.formatted(to: 2))%"
            )
        }
        
        self.logger.info("âœ?Different sync types performance test PASSED")
    }
    
    /// Test SLA violation alerting
    @Test
    public func testSlaViolationAlerting() throws {
        self.logger.info("Testing SLA violation alerting functionality")
        
        // Use a performance validator with SLA requirements
        let validator = self.performanceValidator!
        
        // Create latencies that violate the SLA (more than 5% exceed target)
        var problematicLatencies: Array<Duration> = []
        
        // Create 90% compliant latencies (within target) and 10% problematic (above target)
        let totalOps = 100
        let compliantOps = 90  // Only 90% compliant, less than 95% requirement
        let nonCompliantOps = 10
        
        // Add compliant latencies
        for _ in 0..<compliantOps {
            problematicLatencies.append(Duration.milliseconds(Int64.random(in: 10...Int64(self.testConfig.slaTargetLatency.milliseconds - 100))))
        }
        
        // Add non-compliant latencies (exceeding target)
        for _ in 0..<nonCompliantOps {
            problematicLatencies.append(Duration.milliseconds(Int64.random(in: Int64(self.testConfig.slaTargetLatency.milliseconds + 100)...5000)))
        }
        
        // Shuffle the latencies to mix compliant and non-compliant operations
        problematicLatencies.shuffle()
        
        // Validate performance - this should return a result with violations
        let validationResult = validator.validatePerformance(latencies: problematicLatencies)
        
        self.logger.info(
            "SLA violation test - Compliance: \(validationResult.complianceRate.formatted(to: 2))%, " +
            "Target: \(self.testConfig.slaComplianceThreshold)%"
        )
        
        // The validation should show that SLA is not met
        XCTAssertFalse(
            validationResult.isValid,
            message: "Validation should fail when SLA compliance is below threshold"
        )
        
        // Check that alert should be triggered
        let shouldAlert = validator.shouldTriggerAlert(result: validationResult)
        assertTrue(
            shouldAlert,
            message: "Alert should be triggered when SLA compliance is below threshold"
        )
        
        self.logger.info("âœ?SLA violation alerting test PASSED")
    }
    
    // MARK: - Helper Methods
    
    /// Execute a simple sync operation
    private func executeSimpleSync() throws -> SyncResult {
        // Create a simple sync operation
        let syncOp = SyncOperation(
            id: "perf_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: "users",
            target: "users",
            status: .Pending
        )
        
        return try self.syncEngine!.performSync(operation: syncOp)
    }
    
    /// Execute sync of a specific type
    private func executeSyncOfType(syncType: SyncType) throws -> SyncResult {
        let syncOp = SyncOperation(
            id: "synctype_test_" + String(Int64.random(in: 0...Int64.max)),
            type: syncType,
            source: "users",
            target: "users",
            status: .Pending
        )
        
        return try self.syncEngine!.performSync(operation: syncOp)
    }
    
    /// Calculate average latency
    private func calculateAverage(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = latencies.reduce(Int64(0)) { sum, latency in
            sum + latency.nanoseconds
        }
        
        return Duration.nanoseconds(totalNs / Int64(latencies.size))
    }
    
    /// Calculate percentile latency
    private func calculatePercentile(latencies: Array<Duration>, percentile: Double) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let sortedLatencies = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        let index = Int(Double(sortedLatencies.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sortedLatencies.size - 1))
        
        return sortedLatencies[clampedIndex]
    }
    
    /// Calculate SLA compliance rate
    private func calculateSlaCompliance(latencies: Array<Duration>, target: Duration) -> Double {
        if latencies.isEmpty {
            return 0.0
        }
        
        let compliant = latencies.filter { $0 <= target }.size
        return Double(compliant) / Double(latencies.size) * 100.0
    }
    
    /// Calculate performance degradation rate
    private func calculatePerformanceDegradationRate(baseline: Duration, current: Duration) -> Double {
        if baseline.nanoseconds == 0 {
            return 0.0
        }
        
        let change = Double(current.nanoseconds - baseline.nanoseconds)
        return change / Double(baseline.nanoseconds) * 100.0
    }
    
    /// Create test tables in both databases
    private func createTestTables() throws {
        let tableSchema = """
        CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            age INTEGER DEFAULT 0,
            is_active BOOLEAN DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT
        );
        
        CREATE INDEX idx_users_email ON users(email);
        CREATE INDEX idx_users_active ON users(is_active);
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: tableSchema, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: tableSchema, parameters: [])
        
        self.logger.debug("Test tables created successfully")
    }
    
    /// Generate test data for performance testing
    private func generateTestData(count: Int64 = 1000) throws {
        let insertSql = "INSERT INTO users (name, email, age, is_active) VALUES (?, ?, ?, ?)"
        
        for i in 0..<count {
            let userData = [
                "User \(i)",
                "user\(i)@example.com",
                String(Int32(i % 100)),  // Age 0-99
                String((i % 3) != 2)     // Active 2/3 of the time
            ]
            
            _ = try self.sourceAdapter!.executeUpdate(sql: insertSql, parameters: userData)
        }
        
        self.logger.debug("Generated \(count) test records")
    }
    
    /// Generate data specifically for performance test
    private func generateTestDataForPerformanceTest() throws {
        try self.generateTestData(count: self.testConfig.performanceTestRecordCount)
    }
    
    /// Clear test data
    private func clearTestData() throws {
        _ = try self.sourceAdapter!.executeUpdate(sql: "DELETE FROM users", parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: "DELETE FROM users", parameters: [])
    }
}

/// Performance Test Configuration
public class PerformanceTestConfig {
    public let slaTargetLatency: Duration
    public let slaComplianceThreshold: Double
    public let acceptanceTestOperationCount: Int64
    public let warmupCount: Int64
    public let defaultSampleSize: Int64
    public let measurementWindow: Duration
    public let defaultBatchSize: Int64
    public let baselineOperationCount: Int64
    public let minAcceptableCompliance: Double
    public let syncTypeTestOperationCount: Int64
    public let performanceTestRecordCount: Int64
    public let realTimeSyncTargetLatency: Duration
    
    public init(
        slaTargetLatency: Duration = Duration.seconds(3),  // 3 seconds per requirement SC-004
        slaComplianceThreshold: Double = 95.0,  // 95% per requirement SC-004
        acceptanceTestOperationCount: Int64 = 500,  // Number of operations for acceptance test
        warmupCount: Int64 = 50,  // Number of warm-up operations
        defaultSampleSize: Int64 = 1000,  // Default sample size for validation
        measurementWindow: Duration = Duration.minutes(5),  // Window for SLA measurement
        defaultBatchSize: Int64 = 100,
        baselineOperationCount: Int64 = 100,  // Operations for baseline measurement
        minAcceptableCompliance: Double = 85.0,  // Minimum acceptable compliance during load
        syncTypeTestOperationCount: Int64 = 100,  // Operations per sync type test
        performanceTestRecordCount: Int64 = 5000,  // Number of records for performance tests
        realTimeSyncTargetLatency: Duration = Duration.milliseconds(500)  // Strict target for real-time sync
    ) {
        self.slaTargetLatency = slaTargetLatency
        self.slaComplianceThreshold = slaComplianceThreshold
        self.acceptanceTestOperationCount = acceptanceTestOperationCount
        self.warmupCount = warmupCount
        self.defaultSampleSize = defaultSampleSize
        self.measurementWindow = measurementWindow
        self.defaultBatchSize = defaultBatchSize
        self.baselineOperationCount = baselineOperationCount
        self.minAcceptableCompliance = minAcceptableCompliance
        self.syncTypeTestOperationCount = syncTypeTestOperationCount
        self.performanceTestRecordCount = performanceTestRecordCount
        self.realTimeSyncTargetLatency = realTimeSyncTargetLatency
    }
}

/// Data Size Test Result
public class DataSizeTestResult {
    public let dataSize: Int64
    public let averageLatency: Duration
    public let p95Latency: Duration
    public let complianceRate: Double
    public let totalOperations: Int64
    public let totalTime: Duration
    
    public init(
        dataSize: Int64,
        averageLatency: Duration,
        p95Latency: Duration,
        complianceRate: Double,
        totalOperations: Int64,
        totalTime: Duration
    ) {
        self.dataSize = dataSize
        self.averageLatency = averageLatency
        self.p95Latency = p95Latency
        self.complianceRate = complianceRate
        self.totalOperations = totalOperations
        self.totalTime = totalTime
    }
}

/// Concurrency Test Result
public class ConcurrencyTestResult {
    public let concurrencyLevel: Int32
    public let averageLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let complianceRate: Double
    public let totalOperations: Int64
    public let errorCount: Int64
    public let totalTime: Duration
    public let throughput: Double  // ops/sec
    
    public init(
        concurrencyLevel: Int32,
        averageLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        complianceRate: Double,
        totalOperations: Int64,
        errorCount: Int64,
        totalTime: Duration,
        throughput: Double
    ) {
        self.concurrencyLevel = concurrencyLevel
        self.averageLatency = averageLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.complianceRate = complianceRate
        self.totalOperations = totalOperations
        self.errorCount = errorCount
        self.totalTime = totalTime
        self.throughput = throughput
    }
}

/// Sync Type Performance Result
public class SyncTypePerformanceResult {
    public let syncType: SyncType
    public let typeName: String
    public let averageLatency: Duration
    public let p95Latency: Duration
    public let complianceRate: Double
    public let totalOperations: Int64
    
    public init(
        syncType: SyncType,
        typeName: String,
        averageLatency: Duration,
        p95Latency: Duration,
        complianceRate: Double,
        totalOperations: Int64
    ) {
        self.syncType = syncType
        self.typeName = typeName
        self.averageLatency = averageLatency
        self.p95Latency = p95Latency
        self.complianceRate = complianceRate
        self.totalOperations = totalOperations
    }
}

/// Validation Result for Performance
public class PerformanceValidationResult {
    public let isValid: Bool
    public let violations: Array<String>
    public let warnings: Array<String>
    public let complianceRate: Double
    public let totalOperations: Int64
    public let compliantOperations: Int64
    public let nonCompliantOperations: Int64
    public let avgLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let maxLatency: Duration
    public let minLatency: Duration
    public let throughput: Double
    public let timestamp: DateTime
    
    public init(
        isValid: Bool,
        violations: Array<String>,
        warnings: Array<String>,
        complianceRate: Double,
        totalOperations: Int64,
        compliantOperations: Int64,
        nonCompliantOperations: Int64,
        avgLatency: Duration,
        p95Latency: Duration,
        p99Latency: Duration,
        maxLatency: Duration,
        minLatency: Duration,
        throughput: Double,
        timestamp: DateTime = DateTime.now()
    ) {
        self.isValid = isValid
        self.violations = violations
        self.warnings = warnings
        self.complianceRate = complianceRate
        self.totalOperations = totalOperations
        self.compliantOperations = compliantOperations
        self.nonCompliantOperations = nonCompliantOperations
        self.avgLatency = avgLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.maxLatency = maxLatency
        self.minLatency = minLatency
        self.throughput = throughput
        self.timestamp = timestamp
    }
}

/// Test-specific error for sync performance validation
public enum TestSyncPerformanceError : Error {
    case baselinePerformanceNotMet(expected: Duration, actual: Duration)
    case slavViolation(actualCompliance: Double, requiredCompliance: Double)
    case performanceRegression(previous: Duration, current: Duration, threshold: Double)
    case resourceConstraint(message: String)
    case timeout(operation: String)
    
    public var message: String {
        switch self {
            case .baselinePerformanceNotMet(let expected, let actual):
                return "Baseline performance not met. Expected: \(expected.milliseconds)ms, Actual: \(actual.milliseconds)ms"
            case .slaViolation(let actualCompliance, let requiredCompliance):
                return "SLA violated. Required: \(requiredCompliance)% compliance, Actual: \(actualCompliance)%"
            case .performanceRegression(let previous, let current, let threshold):
                let degradation = Double(current.nanoseconds - previous.nanoseconds) / Double(previous.nanoseconds) * 100.0
                return "Performance regression detected. Degradation: \(degradation.formatted(to: 2))% exceeds threshold: \(threshold)%"
            case .resourceConstraint(let message):
                return "Resource constraint: \(message)"
            case .timeout(let operation):
                return "Operation '\(operation)' timed out"
        }
    }
}

/// Performance Validation Utilities
public class PerformanceValidationUtils {
    /// Calculate percentile from latencies
    public static func calculatePercentile(latencies: Array<Duration>, percentile: Double) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let sorted = latencies.sorted { $0.nanoseconds < $1.nanoseconds }
        let index = Int(Double(sorted.size - 1) * percentile / 100.0)
        let clampedIndex = max(0, min(index, sorted.size - 1))
        
        return sorted[clampedIndex]
    }
    
    /// Calculate SLA compliance rate
    public static func calculateSlaCompliance(latencies: Array<Duration>, target: Duration) -> Double {
        if latencies.isEmpty {
            return 0.0
        }
        
        let compliantCount = latencies.filter { $0 <= target }.size
        return Double(compliantCount) / Double(latencies.size) * 100.0
    }
    
    /// Calculate average duration
    public static func calculateAverage(latencies: Array<Duration>) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let totalNs = latencies.reduce(Int64(0)) { $0 + $1.nanoseconds }
        return Duration.nanoseconds(totalNs / Int64(latencies.size))
    }
    
    /// Calculate standard deviation
    public static func calculateStandardDeviation(latencies: Array<Duration>, mean: Duration) -> Duration {
        if latencies.isEmpty {
            return Duration.zero
        }
        
        let meanNs = mean.nanoseconds
        let squaredDiffs = latencies.map { duration in
            let diff = duration.nanoseconds - meanNs
            return diff * diff
        }
        
        let variance = squaredDiffs.reduce(Int64(0)) { $0 + $1 } / Int64(latencies.size)
        return Duration.nanoseconds(Int64(sqrt(Double(variance))))
    }
    
    /// Determine performance rating based on metrics
    public static func getPerformanceRating(metrics: PerformanceMetrics) -> PerformanceRating {
        if metrics.complianceRate >= 95.0 && metrics.p95Latency <= Duration.seconds(3) {
            return .Excellent
        } else if metrics.complianceRate >= 90.0 && metrics.p95Latency <= Duration.seconds(4) {
            return .Good
        } else if metrics.complianceRate >= 80.0 && metrics.p95Latency <= Duration.seconds(5) {
            return .Fair
        } else if metrics.complianceRate >= 70.0 {
            return .Poor
        } else {
            return .Unacceptable
        }
    }
}

/// Performance Metrics
public class PerformanceMetrics {
    public let complianceRate: Double
    public let averageLatency: Duration
    public let p95Latency: Duration
    public let p99Latency: Duration
    public let maxLatency: Duration
    public let minLatency: Duration
    public let throughput: Double  // ops/sec
    public let errorRate: Double   // percentage
    
    public init(
        complianceRate: Double = 0.0,
        averageLatency: Duration = Duration.zero,
        p95Latency: Duration = Duration.zero,
        p99Latency: Duration = Duration.zero,
        maxLatency: Duration = Duration.zero,
        minLatency: Duration = Duration.zero,
        throughput: Double = 0.0,
        errorRate: Double = 0.0
    ) {
        self.complianceRate = complianceRate
        self.averageLatency = averageLatency
        self.p95Latency = p95Latency
        self.p99Latency = p99Latency
        self.maxLatency = maxLatency
        self.minLatency = minLatency
        self.throughput = throughput
        self.errorRate = errorRate
    }
}

/// Performance Rating
public enum PerformanceRating {
    case Excellent   // 95%+ compliance with < 3s P95 latency
    case Good       // 90-94.9% compliance with < 4s P95 latency
    case Fair       // 80-89.9% compliance with < 5s P95 latency
    case Poor       // 70-79.9% compliance or higher latency
    case Unacceptable // < 70% compliance or very high latency
    
    public func getColorCode() -> String {
        switch self {
            case .Excellent: return "green"
            case .Good: return "lightgreen"
            case .Fair: return "yellow"
            case .Poor: return "orange"
            case .Unacceptable: return "red"
        }
    }
    
    public func getScore() -> Double {
        switch self {
            case .Excellent: return 95.0
            case .Good: return 85.0
            case .Fair: return 70.0
            case .Poor: return 50.0
            case .Unacceptable: return 25.0
        }
    }
}

// Additional supporting types

/// Extension to make array shuffling available for tests
extension Array {
    /// Shuffle the array in place
    public func shuffle() {
        for i in (1..<self.size).reversed() {
            let j = Int.random(in: 0...i)
            if i != j {
                let temp = self[i]
                self[i] = self[j]
                self[j] = temp
            }
        }
    }
    
    /// Get a shuffled copy of the array
    public func shuffled() -> Array<Element> {
        var shuffledArray = self
        shuffledArray.shuffle()
        return shuffledArray
    }
}

/// Alert Statistics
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
            let diff = DateTime.now().timeIntervalSince(lastTime)
            let minutes = max(1.0, diff.seconds / 60.0)  // Minimum 1 minute to avoid division by zero
            return Double(self.totalAlerts) / minutes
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

/// Helper to map alert level to logger level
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
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastTime) < cooldown
        }
        
        // Update the time for this operation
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
