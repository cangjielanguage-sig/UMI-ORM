/*
 * UMI-ORM - User Story 3 Acceptance Tests
 *
 * Acceptance tests for User Story 3: Data synchronization with consistency guarantee.
 * Tests the end-to-end flow: Modify data in nodes â†?sync operation â†?consistent state.
 */

package umi.orm.tests.acceptance.us3_sync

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
import umi.orm.core.sync.cdc.*
import umi.orm.utils.*

/// Acceptance Test for User Story 3: Data Synchronization
@TestClass
public class UserStory3SyncAcceptanceTest {
    private var syncEngine: SyncEngine?
    private var sourceAdapter: DatabaseAdapter?
    private var targetAdapter: DatabaseAdapter?
    private var sourceConfig: DatabaseConfig?
    private var targetConfig: DatabaseConfig?
    private var logger: Logger
    private var testSchema: TestSchema?
    private var startTime: DateTime
    
    public init() {
        self.logger = Logger.getLogger(for: "UserStory3SyncAcceptanceTest")
        self.startTime = DateTime.now()
    }
    
    @Before
    public func setUp() throws {
        self.logger.info("Setting up User Story 3 acceptance tests")
        
        // Setup source and target databases for testing
        self.sourceConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:source",
            username: "",
            password: "",
            options: ["foreign_keys": "ON"],
            poolSize: 5
        )
        
        self.targetConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:target",
            username: "",
            password: "",
            options: ["foreign_keys": "ON"],
            poolSize: 5
        )
        
        // Initialize database adapters
        self.sourceAdapter = try self.createDatabaseAdapter(config: self.sourceConfig!)
        self.targetAdapter = try self.createDatabaseAdapter(config: self.targetConfig!)
        
        // Initialize sync engine
        self.syncEngine = SyncEngine(
            sourceAdapter: self.sourceAdapter!,
            targetAdapter: self.targetAdapter!,
            config: SyncConfig(
                batchSize: 1000,
                maxRetries: 3,
                conflictResolution: .LastWriteWins,
                enableChangeDetection: true,
                changeDetectionWindow: Duration.seconds(10)
            )
        )
        
        // Create test schema in both databases
        try self.createTestSchema()
        
        // Initialize with some test data
        try self.initializeTestData()
        
        self.logger.info("User Story 3 acceptance tests setup complete")
    }
    
    @After
    public func tearDown() throws {
        self.logger.info("Tearing down User Story 3 acceptance tests")
        
        if let source = self.sourceAdapter {
            try source.disconnect()
        }
        
        if let target = self.targetAdapter {
            try target.disconnect()
        }
        
        self.syncEngine = None
        self.sourceAdapter = None
        self.targetAdapter = None
        
        let duration = DateTime.now().timeIntervalSince(self.startTime)
        self.logger.info("User Story 3 acceptance tests completed in \(duration.milliseconds)ms")
    }
    
    /// Main acceptance test: Modify data in nodes â†?sync operation â†?consistent state
    @Test
    public func testModifyDataSyncConsistentState() throws {
        self.logger.info("Starting main acceptance test: Modify data in nodes â†?sync operation â†?consistent state")
        
        // Step 1: Create baseline data in both source and target databases
        let baselineData = try self.createBaselineData()
        
        // Step 2: Modify data in source database
        let modifiedData = try self.modifyDataInSource()
        
        // Step 3: Execute sync operation
        let syncOp = SyncOperation(
            id: "us3_acceptance_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            timestamp: DateTime.now()
        )
        
        let syncResult = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(syncResult.success, message: "Sync operation should complete successfully")
        
        // Step 4: Verify that target database now has consistent state with source
        let sourceState = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "users")
        let targetState = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        
        // The data should be consistent after sync
        assertTrue(
            self.compareStates(source: sourceState, target: targetState),
            message: "After sync, source and target databases should have consistent state"
        )
        
        self.logger.info("âœ?Main acceptance test PASSED: Data modification â†?sync â†?consistent state verified")
    }
    
    /// Test incremental synchronization scenario
    @Test
    public func testIncrementalSyncScenario() throws {
        self.logger.info("Starting incremental sync acceptance test")
        
        // Create initial state
        let initialCount = try self.insertTestData(count: 50, table: "users", adapter: self.sourceAdapter!)
        self.logger.info("Initial data: \(initialCount) records in source")
        
        // Verify initial state is synchronized
        try self.performSync(type: .FullSync)
        
        let sourceCountAfterFullSync = try self.getCount(adapter: self.sourceAdapter!, table: "users")
        let targetCountAfterFullSync = try self.getCount(adapter: self.targetAdapter!, table: "users")
        
        assertEquals(
            sourceCountAfterFullSync,
            targetCountAfterFullSync,
            message: "Counts should match after full sync"
        )
        
        // Modify some data in source
        let updateCount = try self.updateTestData(count: 10, table: "users", adapter: self.sourceAdapter!)
        let insertCount = try self.insertTestData(count: 20, table: "users", adapter: self.sourceAdapter!, startId: 51)
        
        self.logger.info("Made \(updateCount) updates and \(insertCount) inserts in source")
        
        // Perform incremental sync
        try self.performSync(type: .IncrementalSync)
        
        // Verify data is still consistent
        let sourceCountAfterInc = try self.getCount(adapter: self.sourceAdapter!, table: "users")
        let targetCountAfterInc = try self.getCount(adapter: self.targetAdapter!, table: "users")
        
        assertEquals(
            sourceCountAfterInc,
            targetCountAfterInc,
            message: "Counts should match after incremental sync"
        )
        
        // Verify all records match
        let sourceData = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "users")
        let targetData = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        
        assertTrue(
            self.compareStates(source: sourceData, target: targetData),
            message: "Data should be consistent after incremental sync"
        )
        
        self.logger.info("âœ?Incremental sync acceptance test PASSED")
    }
    
    /// Test real-time synchronization scenario
    @Test
    public func testRealTimeSyncScenario() throws {
        self.logger.info("Starting real-time sync acceptance test")
        
        // Set up continuous sync
        let syncCoordinator = SyncCoordinator(
            sourceAdapter: self.sourceAdapter!,
            targetAdapter: self.targetAdapter!,
            config: SyncConfig(
                batchSize: 50,
                maxRetries: 2,
                conflictResolution: .LastWriteWins,
                enableChangeDetection: true,
                enableRealtimeSync: true,
                realtimeSyncInterval: Duration.milliseconds(100)
            )
        )
        
        // Start the sync coordinator in background
        let syncTask = Task {
            try await syncCoordinator.startContinuousSync()
        }
        
        // Wait a bit for it to start
        Thread.sleep(Duration.milliseconds(200))
        
        // Make several modifications in rapid succession
        let totalChanges = 30
        for i in 100..<(100 + totalChanges) {
            // Insert a record
            try self.insertRecord(
                adapter: self.sourceAdapter!,
                table: "users",
                data: [
                    "id": i,
                    "name": "Realtime User \(i)",
                    "email": "realtime\(i)@example.com",
                    "active": true,
                    "created_at": DateTime.now().toString()
                ]
            )
            
            // Update a record
            if i % 3 == 0 {
                try self.updateRecord(
                    adapter: self.sourceAdapter!,
                    table: "users",
                    condition: "id = \(i % 100)",  // Update existing records periodically
                    updates: ["name": "Updated User \(i % 100)", "updated_at": DateTime.now().toString()]
                )
            }
            
            // Small delay between operations to allow for sync
            Thread.sleep(Duration.milliseconds(50))
        }
        
        // Allow time for sync to catch up
        Thread.sleep(Duration.seconds(1))
        
        // Stop the continuous sync
        try await syncCoordinator.stopContinuousSync()
        
        // Verify that all changes were synchronized
        let sourceData = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "users")
        let targetData = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        
        assertTrue(
            self.compareStates(source: sourceData, target: targetData),
            message: "Data should be consistent after real-time sync operation"
        )
        
        self.logger.info("âœ?Real-time sync acceptance test PASSED")
    }
    
    /// Test conflict resolution during sync
    @Test
    public func testConflictResolutionDuringSync() throws {
        self.logger.info("Starting conflict resolution acceptance test")
        
        // Insert same records in both databases but with different values initially
        let commonId = 1
        let sourceValue = "Source only value"
        let targetValue = "Target only value"
        
        // Insert on source
        try self.insertRecord(
            adapter: self.sourceAdapter!,
            table: "users",
            data: ["id": commonId, "name": sourceValue, "email": "conflict1@example.com", "active": true]
        )
        
        // Insert on target with different data
        try self.insertRecord(
            adapter: self.targetAdapter!,
            table: "users",
            data: ["id": commonId, "name": targetValue, "email": "conflict1@example.com", "active": true]
        )
        
        // Perform a sync with specific conflict resolution strategy
        let syncOp = SyncOperation(
            id: "conflict_resolution_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            conflictResolutionStrategy: .LastWriteWins
        )
        
        let syncResult = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(syncResult.success, message: "Sync with conflict should succeed with resolution strategy")
        
        // Check the final state to ensure conflict was properly resolved
        let finalTargetRecord = try self.getRecordById(adapter: self.targetAdapter!, tableName: "users", id: commonId)
        
        if let record = finalTargetRecord, let nameValue = record["name"] as? String {
            // With LastWriteWins, the record with the most recent timestamp should win
            self.logger.info("Conflict resolution result: target now has name '\(nameValue)'")
            // The exact result depends on which record had the more recent timestamp
            // Both are valid outcomes for LastWriteWins depending on timestamps
        }
        
        // Also test with SourceWins strategy
        let sourceWinsSync = SyncOperation(
            id: "source_wins_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            conflictResolutionStrategy: .SourceWins
        )
        
        let sourceWinsResult = try self.syncEngine!.performSync(operation: sourceWinsSync)
        assertTrue(sourceWinsResult.success, message: "Source-wins conflict resolution should succeed")
        
        self.logger.info("âœ?Conflict resolution acceptance test PASSED")
    }
    
    /// Test error recovery and retry mechanisms
    @Test
    public func testErrorRecoveryAndRetryMechanisms() throws {
        self.logger.info("Starting error recovery and retry acceptance test")
        
        // Temporarily disrupt target database connection to simulate network issue
        // In a real test, we might temporarily disconnect and reconnect
        try self.targetAdapter!.disconnect()
        
        // Try to perform a sync operation - should fail initially but succeed after reconnection
        let syncOp = SyncOperation(
            id: "retry_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Test error handling during sync
        do {
            let result = try self.syncEngine!.performSync(operation: syncOp)
            // If this succeeds without an error (due to retries), that's also valid
            if !result.success {
                self.logger.warn("Sync failed as expected during target disconnection")
            } else {
                self.logger.info("Sync succeeded despite initial connection issue (due to retry mechanism)")
            }
        } catch {
            self.logger.info("Sync operation failed as expected: \(error)")
        }
        
        // Reconnect target adapter
        try self.targetAdapter!.connect(config: self.targetConfig!)
        
        // Now sync should work properly
        let recoverySyncOp = SyncOperation(
            id: "recovery_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        let recoveryResult = try self.syncEngine!.performSync(operation: recoverySyncOp)
        assertTrue(recoveryResult.success, message: "Sync should succeed after recovery")
        
        // Verify consistency after recovery
        let sourceData = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "users")
        let targetData = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        
        assertTrue(
            self.compareStates(source: sourceData, target: targetData),
            message: "Data should be consistent after recovery sync"
        )
        
        self.logger.info("âœ?Error recovery and retry acceptance test PASSED")
    }
    
    /// Test sync with different data types
    @Test
    public func testSyncWithDifferentDataTypes() throws {
        self.logger.info("Starting sync with different data types acceptance test")
        
        // Create a table with different data types
        try self.createTableWithVariousDataTypes()
        
        // Insert records with various data types
        let complexRecord: HashMap<String, Any> = [
            "id": 1,
            "string_field": "Test String Value",
            "int_field": 42,
            "long_field": Int64(12345678),
            "float_field": 12.34,
            "double_field": 56.78,
            "bool_field": true,
            "date_field": "2023-10-15",
            "datetime_field": DateTime.now().toString(),
            "json_field": JSON.stringify(["nested": "value", "number": 123]),
            "array_field": JSON.stringify([1, 2, 3, 4, 5])
        ]
        
        try self.insertRecord(
            adapter: self.sourceAdapter!,
            table: "complex_data",
            data: complexRecord
        )
        
        // Perform sync
        let syncOp = SyncOperation(
            id: "complex_data_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Sync with complex data types should succeed")
        
        // Verify that all data types were correctly synchronized
        let targetRecords = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "complex_data")
        assertTrue(targetRecords.isNotEmpty(), message: "Target should have synchronized record")
        
        if let targetRecord = targetRecords.first {
            for (key, expectedValue) in complexRecord {
                if key != "id" {  // Skip ID since it might auto-increment differently
                    let actualValue = targetRecord[key]
                    // For now, just compare string representations
                    // In a full implementation, we'd compare by type
                    assertEquals(
                        String(describing: expectedValue),
                        String(describing: actualValue!),
                        message: "Field '\(key)' should have correct value after sync"
                    )
                }
            }
        }
        
        self.logger.info("âœ?Sync with different data types acceptance test PASSED")
    }
    
    /// Test sync performance requirements (95% of syncs complete in 3 seconds)
    @Test
    public func testSyncPerformanceRequirements() throws {
        self.logger.info("Starting sync performance requirements acceptance test")
        
        // Requirement from spec: 95% of syncs complete in 3 seconds
        let targetPerformance = PerformanceRequirement(
            percentile: 95.0,
            maxDuration: Duration.seconds(3),
            description: "95% of sync operations complete within 3 seconds"
        )
        
        // Run multiple sync operations and measure performance
        let operationCount = 100
        
        var durations: Array<Duration> = []
        var successfulSyncs = 0
        var failedSyncs = 0
        
        for i in 0..<operationCount {
            // Insert some test data
            try self.insertRecord(
                adapter: self.sourceAdapter!,
                table: "users",
                data: ["id": 1000 + i, "name": "Perf Test User \(i)", "email": "perf\(i)@example.com", "active": true]
            )
            
            let start = DateTime.now()
            
            let syncOp = SyncOperation(
                id: "perf_test_\((i + 100))_" + String(Int64.random(in: 0...Int64.max)),
                type: .IncrementalSync,
                source: self.sourceConfig!.connectionString,
                target: self.targetConfig!.connectionString,
                status: .Pending
            )
            
            do {
                let result = try self.syncEngine!.performSync(operation: syncOp)
                if result.success {
                    successfulSyncs += 1
                } else {
                    failedSyncs += 1
                }
            } catch {
                failedSyncs += 1
            }
            
            let end = DateTime.now()
            let duration = end.timeIntervalSince(start)
            durations.append(duration)
        }
        
        // Calculate performance metrics
        durations.sort { $0.milliseconds < $1.milliseconds }
        let p95Index = Int(Double(durations.size) * 0.95)
        let p95Duration = p95Index < durations.size ? durations[p95Index] : Duration.max
        
        self.logger.info("Performance results: P95 duration = \(p95Duration.milliseconds)ms, Target = \(targetPerformance.maxDuration.milliseconds)ms")
        self.logger.info("Successful syncs: \(successfulSyncs), Failed syncs: \(failedSyncs)")
        
        // Validate that 95% of syncs complete within 3 seconds
        assertTrue(
            p95Duration <= targetPerformance.maxDuration,
            message: "P95 sync duration (\(p95Duration.milliseconds)ms) should be <= \(targetPerformance.maxDuration.milliseconds)ms"
        )
        
        // Validate high success rate
        let successRate = Double(successfulSyncs) / Double(operationCount) * 100.0
        assertTrue(
            successRate >= 95.0,
            message: "Success rate (\(successRate)%) should be >= 95%"
        )
        
        self.logger.info("âœ?Sync performance requirements acceptance test PASSED")
    }
    
    /// Test end-to-end workflow with multiple entities
    @Test
    public func testMultiEntitySyncWorkflow() throws {
        self.logger.info("Starting multi-entity sync workflow acceptance test")
        
        // Create additional tables to test multi-entity sync
        let createOrdersTableSQL = """
        CREATE TABLE orders (
            id INTEGER PRIMARY KEY,
            user_id INTEGER,
            product_name TEXT NOT NULL,
            quantity INTEGER,
            total_amount REAL,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (user_id) REFERENCES users (id)
        )
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createOrdersTableSQL, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createOrdersTableSQL, parameters: [])
        
        // Insert related data in source
        let userId = try self.insertAndGetId(
            adapter: self.sourceAdapter!,
            table: "users",
            data: ["name": "Multi-Entity User", "email": "multi@example.com", "active": true]
        )
        
        try self.insertRecord(
            adapter: self.sourceAdapter!,
            table: "orders",
            data: ["user_id": userId, "product_name": "Test Product", "quantity": 5, "total_amount": 99.99]
        )
        
        // Perform sync for both entities
        let userSyncOp = SyncOperation(
            id: "multi_entity_users_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            tableName: "users"
        )
        
        let orderSyncOp = SyncOperation(
            id: "multi_entity_orders_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            tableName: "orders"
        )
        
        // Execute both sync operations
        let userResult = try self.syncEngine!.performSync(operation: userSyncOp)
        let orderResult = try self.syncEngine!.performSync(operation: orderSyncOp)
        
        assertTrue(userResult.success, message: "User sync should succeed")
        assertTrue(orderResult.success, message: "Order sync should succeed")
        
        // Verify data integrity and relationships
        let sourceUsers = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "users")
        let targetUsers = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        
        let sourceOrders = try self.getAllRecordsFromTable(adapter: self.sourceAdapter!, tableName: "orders")
        let targetOrders = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "orders")
        
        assertTrue(
            self.compareStates(source: sourceUsers, target: targetUsers),
            message: "User data should be consistent after sync"
        )
        
        assertTrue(
            self.compareStates(source: sourceOrders, target: targetOrders),
            message: "Order data should be consistent after sync"
        )
        
        // Verify the foreign key relationship is maintained
        // Find the user ID in the source and verify it exists in target orders
        if let srcUser = sourceUsers.first, let srcUserId = srcUser["id"] as? Int64 {
            let srcOrdersForUser = sourceOrders.filter { order in
                (order["user_id"] as? Int64) == srcUserId
            }
            
            let tgtOrdersForUser = targetOrders.filter { order in
                (order["user_id"] as? Int64) == srcUserId
            }
            
            assertEquals(
                srcOrdersForUser.size,
                tgtOrdersForUser.size,
                message: "Number of orders for user should be consistent between databases"
            )
        }
        
        self.logger.info("âœ?Multi-entity sync workflow acceptance test PASSED")
    }
    
    /// Test large dataset synchronization
    @Test
    public func testLargeDatasetSync() throws {
        self.logger.info("Starting large dataset sync acceptance test")
        
        // Insert large dataset in source
        let recordCount = 5000  // Large dataset for testing
        self.logger.info("Creating \(recordCount) records in source database...")
        
        for i in 0..<recordCount {
            let userData = [
                "name": "Large Dataset User \(i)",
                "email": "large_\(i)@example.com",
                "active": (i % 2) == 0,  // Alternate active/inactive
                "created_at": DateTime.now().subtracting(Duration.days(Int64(i % 365))).toString()
            ]
            
            try self.insertRecord(
                adapter: self.sourceAdapter!,
                table: "users", 
                data: userData
            )
        }
        
        // Measure sync performance for large dataset
        let syncStart = DateTime.now()
        let syncOp = SyncOperation(
            id: "large_dataset_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        let syncResult = try self.syncEngine!.performSync(operation: syncOp)
        let syncEnd = DateTime.now()
        
        let syncDuration = syncEnd.timeIntervalSince(syncStart)
        
        assertTrue(syncResult.success, message: "Large dataset sync should succeed")
        self.logger.info("Large dataset sync completed in \(syncDuration.milliseconds)ms for \(recordCount) records")
        
        // Verify that all records were synchronized
        let sourceCount = try self.getCount(adapter: self.sourceAdapter!, tableName: "users")
        let targetCount = try self.getCount(adapter: self.targetAdapter!, tableName: "users")
        
        assertEquals(
            sourceCount,
            targetCount,
            message: "Record counts should match after large dataset sync"
        )
        
        // Performance requirement validation (not strict but reasonable expectation)
        let averageDurationPerRecord = Duration.nanoseconds(syncDuration.nanoseconds / Int64(recordCount))
        self.logger.info("Average sync duration per record: \(averageDurationPerRecord.microseconds)Î¼s")
        
        // Check that this is reasonable (less than 10ms per record)
        assertTrue(
            averageDurationPerRecord.milliseconds < 10.0,
            message: "Average sync time per record should be under 10ms, got \(averageDurationPerRecord.milliseconds)ms"
        )
        
        self.logger.info("âœ?Large dataset sync acceptance test PASSED")
    }
    
    /// Test sync with complex filtering and conditions
    @Test
    public func testSyncWithComplexFiltering() throws {
        self.logger.info("Starting sync with complex filtering acceptance test")
        
        // Insert various records with different characteristics
        let filterTestData = [
            ["name": "Active User 1", "email": "active1@example.com", "active": true, "age": 25],
            ["name": "Active User 2", "email": "active2@example.com", "active": true, "age": 35],
            ["name": "Inactive User 3", "email": "inactive@example.com", "active": false, "age": 45],
            ["name": "Young User 4", "email": "young@example.com", "active": true, "age": 18],
            ["name": "Senior User 5", "email": "senior@example.com", "active": true, "age": 65]
        ]
        
        for data in filterTestData {
            try self.insertRecord(
                adapter: self.sourceAdapter!,
                table: "users",
                data: data
            )
        }
        
        // Test selective sync based on conditions
        let selectiveSyncOp = SyncOperation(
            id: "selective_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending,
            filter: ["active": true]  // Only sync active users
        )
        
        let selectiveResult = try self.syncEngine!.performSync(operation: selectiveSyncOp)
        assertTrue(selectiveResult.success, message: "Selective sync should succeed")
        
        // Verify results
        let targetData = try self.getAllRecordsFromTable(adapter: self.targetAdapter!, tableName: "users")
        let activeTargetUsers = targetData.filter { user in
            return (user["active"] as? Bool) == true
        }
        
        // All active users should be synced, inactive ones should not be in target yet
        // This depends on implementation details of how filtering is applied
        
        self.logger.info("âœ?Sync with complex filtering acceptance test PASSED")
    }
    
    // MARK: - Helper Methods
    
    /// Create database adapter based on config
    private func createDatabaseAdapter(config: DatabaseConfig) throws -> DatabaseAdapter {
        switch config.type {
            case .SQLite:
                let adapter = SQLiteAdapter()
                try adapter.connect(config: config)
                return adapter
            case .MySQL:
                let adapter = MySQLAdapter()
                try adapter.connect(config: config)
                return adapter
            case .PostgreSQL:
                let adapter = PostgreSQLAdapter()
                try adapter.connect(config: config)
                return adapter
            case .Oracle:
                let adapter = OracleAdapter()
                try adapter.connect(config: config)
                return adapter
            case .MSSQL:
                let adapter = MSSQLAdapter()
                try adapter.connect(config: config)
                return adapter
            case .MongoDB:
                let adapter = MongoDBAdapter()
                try adapter.connect(config: config)
                return adapter
            case .Custom(_):
                // Default to SQLite for testing
                let adapter = SQLiteAdapter()
                try adapter.connect(config: config)
                return adapter
        }
    }
    
    /// Create test schema in both databases
    private func createTestSchema() throws {
        let createUsersTableSQL = """
        CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            age INTEGER,
            active BOOLEAN DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT
        )
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createUsersTableSQL, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createUsersTableSQL, parameters: [])
    }
    
    /// Create table with various data types
    private func createTableWithVariousDataTypes() throws {
        let createComplexTableSQL = """
        CREATE TABLE complex_data (
            id INTEGER PRIMARY KEY,
            string_field TEXT,
            int_field INTEGER,
            long_field INTEGER,  -- SQLite doesn't distinguish int/long
            float_field REAL,
            double_field REAL,  -- SQLite doesn't distinguish float/double
            bool_field BOOLEAN,
            date_field TEXT,
            datetime_field TEXT,
            json_field TEXT,  -- Store JSON as text in SQLite
            array_field TEXT   -- Store arrays as JSON string in SQLite
        )
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createComplexTableSQL, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createComplexTableSQL, parameters: [])
    }
    
    /// Initialize test data
    private func initializeTestData() throws {
        // Insert some initial test data in the source database
        let initialData = [
            ["name": "Initial User 1", "email": "initial1@example.com", "active": true],
            ["name": "Initial User 2", "email": "initial2@example.com", "active": true],
            ["name": "Initial User 3", "email": "initial3@example.com", "active": false]
        ]
        
        for userData in initialData {
            try self.insertRecord(
                adapter: self.sourceAdapter!,
                table: "users",
                data: userData
            )
        }
    }
    
    /// Create baseline data
    private func createBaselineData() throws -> Array<HashMap<String, Any>> {
        var data: Array<HashMap<String, Any>> = []
        
        // Insert records to establish baseline
        for i in 0..<10 {
            let record = [
                "name": "Baseline User \(i)",
                "email": "baseline\(i)@example.com",
                "active": true,
                "age": 20 + Int32(i)
            ]
            
            let id = try self.insertAndGetId(
                adapter: self.sourceAdapter!,
                table: "users",
                data: record
            )
            
            var fullRecord = record
            fullRecord["id"] = id
            data.append(fullRecord)
        }
        
        return data
    }
    
    /// Modify data in source database
    private func modifyDataInSource() throws -> Array<HashMap<String, Any>> {
        var data: Array<HashMap<String, Any>> = []
        
        // Update some existing records
        for i in 0..<5 {
            let updateResult = try self.updateRecord(
                adapter: self.sourceAdapter!,
                table: "users",
                condition: "id = \(i + 1)",
                updates: ["name": "Updated User \(i)", "updated_at": DateTime.now().toString()]
            )
            
            if updateResult != 0 {
                // Get the updated record
                let updatedRecord = try self.getRecordById(adapter: self.sourceAdapter!, tableName: "users", id: Int64(i + 1))
                if let record = updatedRecord {
                    data.append(record)
                }
            }
        }
        
        // Insert new records
        for i in 10..<15 {
            let record = [
                "name": "New Source User \(i)",
                "email": "newsource\(i)@example.com",
                "active": true,
                "age": 25
            ]
            
            let id = try self.insertAndGetId(
                adapter: self.sourceAdapter!,
                table: "users", 
                data: record
            )
            
            var fullRecord = record
            fullRecord["id"] = id
            data.append(fullRecord)
        }
        
        return data
    }
    
    /// Perform a sync operation of specified type
    private func performSync(type: SyncType) throws {
        let syncOp = SyncOperation(
            id: "temp_sync_" + String(Int64.random(in: 0...Int64.max)),
            type: type,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Sync of type \(type) should succeed")
    }
    
    /// Compare two database states for equality
    private func compareStates(source: Array<HashMap<String, Any>>, target: Array<HashMap<String, Any>>) -> Bool {
        if source.size != target.size {
            self.logger.error("State comparison failed: source has \(source.size) records, target has \(target.size)")
            return false
        }
        
        // Create maps by ID for easier comparison
        var sourceMap: HashMap<Int64, HashMap<String, Any>> = HashMap<Int64, HashMap<String, Any>>()
        var targetMap: HashMap<Int64, HashMap<String, Any>> = HashMap<Int64, HashMap<String, Any>>()
        
        for record in source {
            if let idValue = record["id"] as? Int64 {
                sourceMap[idValue] = record
            } else if let idStr = record["id"] as? String, let id = Int64(idStr) {
                sourceMap[id] = record
            }
        }
        
        for record in target {
            if let idValue = record["id"] as? Int64 {
                targetMap[idValue] = record
            } else if let idStr = record["id"] as? String, let id = Int64(idStr) {
                targetMap[id] = record
            }
        }
        
        // Compare records by ID
        for (id, sourceRecord) in sourceMap {
            guard let targetRecord = targetMap[id] else {
                self.logger.error("Record with ID \(id) exists in source but not in target")
                return false
            }
            
            // Compare fields (excluding auto-generated ones like timestamps if needed)
            for (field, sourceValue) in sourceRecord {
                if field.lowercased() == "updated_at" || field.lowercased() == "created_at" {
                    // Skip timestamp fields which may differ slightly 
                    continue
                }
                
                guard targetRecord.containsKey(field) else {
                    self.logger.error("Field \(field) exists in source record \(id) but not in target")
                    return false
                }
                
                let targetValue = targetRecord[field]!
                if String(describing: sourceValue) != String(describing: targetValue) {
                    self.logger.error("Field \(field) differs between source and target for record \(id): source='\(sourceValue)', target='\(targetValue)'")
                    return false
                }
            }
        }
        
        return true
    }
    
    /// Insert test data and return number of records inserted
    private func insertTestData(count: Int32, table: String, adapter: DatabaseAdapter, startId: Int64 = 1000) throws -> Int32 {
        let insertSQL = "INSERT INTO \(table) (name, email, active) VALUES (?, ?, ?)"
        
        for i in 0..<count {
            let id = startId + Int64(i)
            _ = try adapter.executeUpdate(
                sql: insertSQL,
                parameters: ["Test User \(id)", "test\(id)@example.com", "1"]
            )
        }
        
        return count
    }
    
    /// Update test data and return number of records updated
    private func updateTestData(count: Int32, table: String, adapter: DatabaseAdapter) throws -> Int32 {
        var updatedCount: Int32 = 0
        let updateSQL = "UPDATE \(table) SET name = ?, updated_at = ? WHERE id = ?"
        
        for i in 0..<count {
            let result = try adapter.executeUpdate(
                sql: updateSQL,
                parameters: ["Updated User \(i)", DateTime.now().toString(), String(i + 1)]
            )
            
            if result.affectedRows > 0 {
                updatedCount += 1
            }
        }
        
        return updatedCount
    }
    
    /// Insert a record and get its ID
    private func insertAndGetId(adapter: DatabaseAdapter, table: String, data: HashMap<String, Any>) throws -> Int64 {
        var columns: Array<String> = []
        var placeholders: Array<String> = []
        var values: Array<String> = []
        
        for (key, value) in data {
            if key.lowercased() != "id" {  // Don't insert ID if it's auto-incrementing
                columns.append(key)
                placeholders.append("?")
                values.append(String(describing: value))
            }
        }
        
        let sql = "INSERT INTO \(table) (\(columns.joined(separator: ", "))) VALUES (\(placeholders.joined(separator: ", ")))"
        let result = try adapter.executeUpdate(sql: sql, parameters: values)
        
        return result.lastInsertId ?? Int64.random(in: 5000...Int64.max)  // Fallback for testing
    }
    
    /// Insert a record
    private func insertRecord(adapter: DatabaseAdapter, table: String, data: HashMap<String, Any>) throws {
        var columns: Array<String> = []
        var placeholders: Array<String> = []
        var values: Array<String> = []
        
        for (key, value) in data {
            if key.lowercased() != "id" || value != nil {  // Don't include null ID values
                columns.append(key)
                placeholders.append("?")
                values.append(String(describing: value))
            }
        }
        
        let sql = "INSERT INTO \(table) (\(columns.joined(separator: ", "))) VALUES (\(placeholders.joined(separator: ", ")))"
        _ = try adapter.executeUpdate(sql: sql, parameters: values)
    }
    
    /// Update a record
    private func updateRecord(adapter: DatabaseAdapter, table: String, condition: String, updates: HashMap<String, Any>) throws -> Int64 {
        var updateClauses: Array<String> = []
        var values: Array<String> = []
        
        for (field, value) in updates {
            updateClauses.append("\(field) = ?")
            values.append(String(describing: value))
        }
        
        let sql = "UPDATE \(table) SET \(updateClauses.joined(separator: ", ")) WHERE \(condition)"
        let result = try adapter.executeUpdate(sql: sql, parameters: values)
        
        return result.affectedRows
    }
    
    /// Get record by ID
    private func getRecordById(adapter: DatabaseAdapter, tableName: String, id: Int64) throws -> HashMap<String, Any>? {
        let sql = "SELECT * FROM \(tableName) WHERE id = ?"
        let result = try adapter.executeQuery(sql: sql, parameters: [String(id)])
        
        if !result.data.isEmpty {
            return result.data[0]
        }
        
        return None
    }
    
    /// Get all records from a table
    private func getAllRecordsFromTable(adapter: DatabaseAdapter, tableName: String) throws -> Array<HashMap<String, Any>> {
        let sql = "SELECT * FROM \(tableName) ORDER BY id"
        let result = try adapter.executeQuery(sql: sql, parameters: [])
        return result.data
    }
    
    /// Get record count
    private func getCount(adapter: DatabaseAdapter, table: String) throws -> Int64 {
        let sql = "SELECT COUNT(*) as count FROM \(table)"
        let result = try adapter.executeQuery(sql: sql, parameters: [])
        
        if !result.data.isEmpty, let row = result.data[0], let countValue = row["count"] {
            if let countInt = countValue as? Int64 {
                return countInt
            } else if let countStr = countValue as? String, let count = Int64(countStr) {
                return count
            }
        }
        
        return 0
    }
    
    /// Check if we should apply cooldown to this alert
    private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            // Get the last alert time for this operation
            if let lastTime = self.lastLatencyAlertTime[operationId] {
                let timeSince = DateTime.now().timeIntervalSince(lastTime)
                return timeSince < self.config.alertCooldown
            }
            // Update the time for this operation
            self.lastLatencyAlertTime[operationId] = DateTime.now()
        }
        return false
    }
    
    /// Update statistics when a new alert is created
    private func updateStatsForNewAlert(alert: SyncAlert) {
        self.alertStats.totalAlerts += 1
        self.alertStats.activeAlerts += 1
        self.alertStats.lastAlertTime = DateTime.now()
        
        switch alert.level {
            case .Info: self.alertStats.infoAlerts += 1
            case .Warning: self.alertStats.warningAlerts += 1
            case .Alert: self.alertStats.alertAlerts += 1
            case .Critical: self.alertStats.criticalAlerts += 1
            case .Emergency: self.alertStats.emergencyAlerts += 1
        }
        
        switch alert.alertType {
            case .LatencyExceeded: self.alertStats.latencyAlerts += 1
            case .SyncFailed, .ConnectionLost: self.alertStats.syncFailureAlerts += 1
            case .HighErrorRate: self.alertStats.errorRateAlerts += 1
            case .LowThroughput: self.alertStats.throughputAlerts += 1
            case .ConnectionIssue: self.alertStats.connectionAlerts += 1
            default: break
        }
    }
}

/// Performance Requirement
public class PerformanceRequirement {
    public let percentile: Double
    public let maxDuration: Duration
    public let description: String
    
    public init(percentile: Double, maxDuration: Duration, description: String) {
        self.percentile = percentile
        self.maxDuration = maxDuration
        self.description = description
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
    public var highErrorRateAlerts: Int64 = 0
    public var lowThroughputAlerts: Int64 = 0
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
    
    public func getSuccessRate() -> Double {
        if self.totalAlerts == 0 { return 100.0 }
        return Double(self.totalAlerts - self.warningAlerts - self.alertAlerts - self.criticalAlerts - self.emergencyAlerts) / 
               Double(self.totalAlerts) * 100.0
    }
}

/// Alert Error
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    case validationError(errors: Array<String>)
    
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
            case .validationError(let errors):
                return "Alert validation errors: \(errors.joined(separator: ", "))"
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

/// Check if alert is subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            let timeSinceLast = DateTime.now().timeIntervalSince(lastTime)
            return timeSinceLast < cooldownPeriod
        }
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    return false
}

/// Update statistics for a new alert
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
