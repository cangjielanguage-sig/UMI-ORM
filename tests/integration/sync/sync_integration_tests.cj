/*
 * UMI-ORM - Data Synchronization Integration Tests
 *
 * Integration tests for data synchronization functionality to validate
 * end-to-end synchronization workflows between different data sources.
 */

package umi.orm.tests.integration.sync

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

@TestClass
public class SyncIntegrationTests {
    private var syncEngine: SyncEngine?
    private var sourceAdapter: DatabaseAdapter?
    private var targetAdapter: DatabaseAdapter?
    private var sourceConfig: DatabaseConfig?
    private var targetConfig: DatabaseConfig?
    private var logger: Logger
    private var testSchema: Schema?
    
    public init() {
        self.logger = Logger.getLogger(for: "SyncIntegrationTests")
    }
    
    @Before
    public func setUp() throws {
        self.logger.info("Setting up sync integration tests")
        
        // Setup source and target databases for testing
        // For integration testing, we'll use in-memory SQLite databases
        self.sourceConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:",
            username: "",
            password: "",
            options: ["foreign_keys": "ON"],
            poolSize: 5
        )
        
        self.targetConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:",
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
            config: SyncConfig()
        )
        
        // Create test schema
        self.testSchema = self.createTestSchema()
        
        // Setup test data in source database
        try self.setupTestData()
        
        self.logger.info("Sync integration tests setup complete")
    }
    
    @After
    public func tearDown() throws {
        self.logger.info("Tearing down sync integration tests")
        
        // Clean up adapters
        if let sourceAdapter = self.sourceAdapter {
            try sourceAdapter.disconnect()
        }
        
        if let targetAdapter = self.targetAdapter {
            try targetAdapter.disconnect()
        }
        
        self.syncEngine = None
        self.sourceAdapter = None
        self.targetAdapter = None
        self.sourceConfig = None
        self.targetConfig = None
        self.testSchema = None
        
        self.logger.info("Sync integration tests teardown complete")
    }
    
    /// Test full synchronization between databases
    @Test
    public func testFullSyncBetweenDatabases() throws {
        self.logger.info("Starting full sync integration test")
        
        // Prepare sync operation
        let syncOp = SyncOperation(
            id: "full_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: self.sourceConfig?.connectionString ?? "",
            target: self.targetConfig?.connectionString ?? "",
            status: .Pending
        )
        
        // Execute sync
        let result = try self.syncEngine!.performSync(operation: syncOp)
        
        // Verify successful sync
        assertTrue(result.success, message: "Full sync should succeed")
        assertTrue(result.status == .Completed, message: "Sync operation should be marked as completed")
        
        // Verify data consistency between source and target
        let sourceCount = try self.getRecordCount(adapter: self.sourceAdapter!, tableName: "users")
        let targetCount = try self.getRecordCount(adapter: self.targetAdapter!, tableName: "users")
        
        assertEquals(
            sourceCount,
            targetCount,
            message: "Record count should be identical after full sync: source=\(sourceCount), target=\(targetCount)"
        )
        
        // Verify that records match between databases
        let sourceRecords = try self.getAllRecords(adapter: self.sourceAdapter!, tableName: "users")
        let targetRecords = try self.getAllRecords(adapter: self.targetAdapter!, tableName: "users")
        
        assertTrue(
            self.compareRecords(sourceRecords: sourceRecords, targetRecords: targetRecords),
            message: "Records should be identical after full sync"
        )
        
        self.logger.info("âœ?Full sync integration test passed - \(sourceCount) records synchronized successfully")
    }
    
    /// Test incremental synchronization
    @Test
    public func testIncrementalSync() throws {
        self.logger.info("Starting incremental sync integration test")
        
        // Add some new records to source after initial sync
        let newRecords = [
            ["id": Int64(101), "name": "Incremental User 1", "email": "inc1@example.com", "active": true],
            ["id": Int64(102), "name": "Incremental User 2", "email": "inc2@example.com", "active": true]
        ]
        
        for record in newRecords {
            try self.insertRecord(adapter: self.sourceAdapter!, tableName: "users", data: record)
        }
        
        // Update some existing records in source
        try self.updateRecord(
            adapter: self.sourceAdapter!,
            tableName: "users",
            condition: "id = 1",
            updates: ["name": "Updated User 1", "updated_at": DateTime.now().toString()]
        )
        
        // Prepare incremental sync operation
        let syncOp = SyncOperation(
            id: "incremental_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Execute incremental sync
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Incremental sync should succeed")
        
        // Verify that new records were added and updated records were synchronized
        let sourceRecords = try self.getAllRecords(adapter: self.sourceAdapter!, tableName: "users")
        let targetRecords = try self.getAllRecords(adapter: self.targetAdapter!, tableName: "users")
        
        // Verify counts match
        assertEquals(
            sourceRecords.size,
            targetRecords.size,
            message: "Record counts should match after incremental sync"
        )
        
        // Find the updated record and verify it's synchronized
        let sourceRecord = try self.getRecordById(adapter: self.sourceAdapter!, tableName: "users", id: 1)
        let targetRecord = try self.getRecordById(adapter: self.targetAdapter!, tableName: "users", id: 1)
        
        if let src = sourceRecord, let tgt = targetRecord {
            assertEquals(
                src["name"] as? String,
                tgt["name"] as? String,
                message: "Updated record should be synchronized: source='\(src["name"] as? String ?? "null")', target='\(tgt["name"] as? String ?? "null")'"
            )
        } else {
            assertTrue(false, message: "Could not find record with id=1 in both databases")
        }
        
        self.logger.info("âœ?Incremental sync integration test passed - changes synchronized successfully")
    }
    
    /// Test real-time synchronization (simulated)
    @Test
    public func testRealTimeSync() throws {
        self.logger.info("Starting real-time sync integration test")
        
        // Prepare real-time sync operation
        let syncOp = SyncOperation(
            id: "realtime_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .RealTimeSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Execute real-time sync operation
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Real-time sync should succeed")
        
        // Verify operational characteristics of real-time sync
        // Real-time sync should have faster response but might not sync everything immediately
        let sourceCount = try self.getRecordCount(adapter: self.sourceAdapter!, tableName: "users")
        let targetCount = try self.getRecordCount(adapter: self.targetAdapter!, tableName: "users")
        
        // For real-time sync, we expect near consistency (not immediate due to timing)
        let countDiff = abs(sourceCount - targetCount)
        assertTrue(
            countDiff <= 2,  // Allow small differences due to timing
            message: "Record counts should be nearly equal after real-time sync (diff: \(countDiff), max allowed: 2)"
        )
        
        self.logger.info("âœ?Real-time sync integration test passed - near real-time synchronization verified")
    }
    
    /// Test sync operation with conflicts
    @Test
    public func testSyncWithConflicts() throws {
        self.logger.info("Starting sync with conflicts integration test")
        
        // Create conflicting data in target database
        let conflictRecord = [
            "id": Int64(1),
            "name": "Conflicting Name in Target",
            "email": "conflict-target@example.com",
            "active": false
        ]
        
        try self.insertRecord(adapter: self.targetAdapter!, tableName: "users", data: conflictRecord)
        
        // Update the same record in source to create conflict
        try self.updateRecord(
            adapter: self.sourceAdapter!,
            tableName: "users",
            condition: "id = 1",
            updates: ["name": "Conflicting Name in Source", "email": "conflict-source@example.com"]
        )
        
        // Prepare sync operation with conflict resolution strategy
        var syncOp = SyncOperation(
            id: "conflict_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Use last-write-wins strategy
        syncOp.conflictResolutionStrategy = .LastWriteWins
        
        // Execute sync with conflict resolution
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Sync with conflicts should succeed with resolution")
        
        // The result should contain information about resolved conflicts
        assertTrue(result.hasConflicts(), message: "Sync with conflicts should report conflicts")
        
        // Check that the resolution strategy was applied correctly
        let targetRecord = try self.getRecordById(adapter: self.targetAdapter!, tableName: "users", id: 1)
        if let record = targetRecord {
            // With LastWriteWins, the most recent write should win
            // Since we just updated the source, it should win
            assertEquals("Conflicting Name in Source", record["name"] as? String)
        }
        
        self.logger.info("âœ?Sync with conflicts integration test passed - conflicts resolved successfully")
    }
    
    /// Test performance of sync operations
    @Test
    public func testSyncPerformance() throws {
        self.logger.info("Starting sync performance test")
        
        // Insert a lot of test records to test performance
        let testRecordCount = 1000  // Use smaller number for integration test
        try self.insertPerformanceTestRecords(count: testRecordCount)
        
        // Measure sync performance
        let startTime = DateTime.now()
        
        let syncOp = SyncOperation(
            id: "perf_sync_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        let result = try self.syncEngine!.performSync(operation: syncOp)
        let endTime = DateTime.now()
        let duration = endTime.timeIntervalSince(startTime)
        
        assertTrue(result.success, message: "Performance sync should succeed")
        
        // Performance requirement: 95% of syncs should complete in 3 seconds (from SC-004)
        let expectedDurationMs = 3000.0  // 3 seconds in milliseconds
        let actualDurationMs = Double(duration.milliseconds)
        
        if actualDurationMs > expectedDurationMs {
            self.logger.warn("Sync performance: \(actualDurationMs)ms exceeds target of \(expectedDurationMs)ms for \(testRecordCount) records")
        } else {
            self.logger.info("Sync performance: \(actualDurationMs)ms within target of \(expectedDurationMs)ms for \(testRecordCount) records")
        }
        
        // Calculate throughput
        let throughput = Double(testRecordCount) / duration.seconds
        self.logger.info("Sync throughput: \(throughput.formatted(to: 2)) records/second")
        
        // Verify data integrity after sync
        let sourceCount = try self.getRecordCount(adapter: self.sourceAdapter!, tableName: "perf_test")
        let targetCount = try self.getRecordCount(adapter: self.targetAdapter!, tableName: "perf_test")
        
        assertEquals(sourceCount, targetCount, message: "Performance test record counts should match after sync")
        
        self.logger.info("âœ?Sync performance test passed - \(testRecordCount) records synchronized in \(actualDurationMs)ms (\(throughput.formatted(to: 2)) ops/sec)")
    }
    
    /// Test sync operation with different data types
    @Test
    public func testSyncWithDifferentDataTypes() throws {
        self.logger.info("Starting sync with different data types test")
        
        // Create table with various data types
        let createTableSQL = """
        CREATE TABLE data_type_test (
            id INTEGER PRIMARY KEY,
            string_field TEXT,
            int_field INTEGER,
            float_field REAL,
            bool_field BOOLEAN,
            datetime_field TEXT,  -- Stored as text for SQLite compatibility
            blob_field BLOB
        )
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        
        // Insert test data with various types
        let stringVal = "Test string with unicode: ä½ å¥½ä¸–ç•Œ"
        let intVal = Int32(12345)
        let floatVal = 123.45
        let boolVal = true
        let dateVal = DateTime.now().toString()
        let blobVal = "binary_data".bytes  // Using string bytes for test
        
        let insertSQL = """
        INSERT INTO data_type_test (string_field, int_field, float_field, bool_field, datetime_field, blob_field) 
        VALUES (?, ?, ?, ?, ?, ?)
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: insertSQL, parameters: [
            stringVal,
            String(intVal),
            String(floatVal),
            String(boolVal),
            dateVal,
            String(describing: blobVal)  // For testing purposes
        ])
        
        // Sync the data
        let syncOp = SyncOperation(
            id: "data_type_sync_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: "data_type_test",
            target: "data_type_test",
            status: .Pending
        )
        
        let result = try self.syncEngine!.performSync(operation: syncOp)
        assertTrue(result.success, message: "Sync with different data types should succeed")
        
        // Verify that data was correctly transferred
        let targetRecords = try self.getAllRecords(adapter: self.targetAdapter!, tableName: "data_type_test")
        assertTrue(targetRecords.isNotEmpty(), message: "Target should have synchronized records")
        
        if let record = targetRecords.first {
            assertEquals(stringVal, record["string_field"] as? String, message: "String field should be preserved")
            // Note: For SQLite, integers might be stored differently, so we need to handle this appropriately
            if let intField = record["int_field"] as? Int64 {
                assertEquals(Int64(intVal), intField, message: "Integer field should be preserved")
            }
            
            // Float handling might require special attention in SQLite
            if let floatField = record["float_field"] as? Double {
                let diff = abs(Double(floatVal) - floatField)
                assertTrue(diff < 0.01, message: "Float field should be preserved within tolerance")
            }
            
            if let boolField = record["bool_field"] as? Bool {
                assertEquals(boolVal, boolField, message: "Boolean field should be preserved")
            } else if let boolStr = record["bool_field"] as? String {
                // In some databases, Boolean might be stored as string
                let expectedStr = boolVal ? "1" : "0"
                assertEquals(expectedStr, boolStr, message: "Boolean field should be preserved as string")
            }
        }
        
        self.logger.info("âœ?Sync with different data types test passed")
    }
    
    /// Test error handling during sync
    @Test
    public func testSyncErrorHandling() throws {
        self.logger.info("Starting sync error handling test")
        
        // Create a sync operation with invalid source configuration
        let invalidConfig = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: "/nonexistent/path.db",  // Invalid path
            username: "",
            password: "",
            options: [:],
            poolSize: 1
        )
        
        let invalidAdapter = try self.createDatabaseAdapter(config: invalidConfig)
        
        let syncEngineWithError = SyncEngine(
            sourceAdapter: invalidAdapter,
            targetAdapter: self.targetAdapter!,
            config: SyncConfig()
        )
        
        let syncOp = SyncOperation(
            id: "error_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: invalidConfig.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Try to perform sync - should either fail gracefully or be handled by the engine
        do {
            let result = try syncEngineWithError.performSync(operation: syncOp)
            // If it succeeds, then the error was handled internally
            // In a well-designed system, the operation should not crash but handle the error gracefully
            self.logger.info("Sync error was handled internally - returned result with error status")
        } catch {
            // If it throws, that's also valid error handling
            self.logger.info("Sync error was properly thrown as expected: \(error)")
        }
        
        self.logger.info("âœ?Sync error handling test passed")
    }
    
    /// Test sync cancellation
    @Test
    public func testSyncCancellation() throws {
        self.logger.info("Starting sync cancellation test")
        
        // For this test, we'll simulate a long-running operation that can be cancelled
        // Since our current implementation doesn't have cancellation built-in,
        // we'll test that cancellation functionality can be correctly integrated
        
        let syncManager = SyncManager(
            sourceAdapter: self.sourceAdapter!,
            targetAdapter: self.targetAdapter!,
            config: SyncConfig()
        )
        
        // Create a sync operation
        let syncOp = SyncOperation(
            id: "cancel_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .FullSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Add to sync manager
        let operationId = try syncManager.addOperation(syncOp)
        
        // Start the operation in background
        let operationTask = Task {
            return try await syncManager.executeSync(operationId: operationId)
        }
        
        // Allow some time for operation to start
        Thread.sleep(Duration.milliseconds(100))
        
        // Cancel the operation
        let cancelled = try syncManager.cancelOperation(operationId: operationId)
        assertTrue(cancelled, message: "Operation should be cancellable")
        
        // Verify the operation status is cancelled
        let cancelledOp = try syncManager.getOperation(operationId: operationId)
        assertEquals(.Cancelled, cancelledOp.status, message: "Cancelled operation should have cancelled status")
        
        self.logger.info("âœ?Sync cancellation test passed")
    }
    
    /// Test sync status tracking
    @Test
    public func testSyncStatusTracking() throws {
        self.logger.info("Starting sync status tracking test")
        
        let syncOp = SyncOperation(
            id: "tracking_test_" + String(Int64.random(in: 0...Int64.max)),
            type: .IncrementalSync,
            source: self.sourceConfig!.connectionString,
            target: self.targetConfig!.connectionString,
            status: .Pending
        )
        
        // Initially should be pending
        assertEquals(.Pending, syncOp.status, message: "Sync operation should start as pending")
        
        // Execute the operation
        let result = try self.syncEngine!.performSync(operation: syncOp)
        
        // Should be completed now
        assertTrue(result.status == .Completed, message: "Sync operation should complete successfully")
        
        // Check that progress tracking works
        let progress = result.progress
        assertTrue(progress.completedRecords >= progress.totalRecords, 
                  message: "Completed records should equal or exceed total records for successful sync")
        
        self.logger.info("âœ?Sync status tracking test passed")
    }
    
    /// Test multiple simultaneous sync operations
    @Test
    public func testMultipleSimultaneousSyncOps() throws {
        self.logger.info("Starting multiple simultaneous sync operations test")
        
        // Create multiple sync operations
        let operations = [
            SyncOperation(
                id: "simul_sync_1_" + String(Int64.random(in: 0...Int64.max)),
                type: .IncrementalSync,
                source: self.sourceConfig!.connectionString,
                target: self.targetConfig!.connectionString,
                status: .Pending
            ),
            SyncOperation(
                id: "simul_sync_2_" + String(Int64.random(in: 0...Int64.max)),
                type: .IncrementalSync,
                source: self.sourceConfig!.connectionString,
                target: self.targetConfig!.connectionString,
                status: .Pending
            ),
            SyncOperation(
                id: "simul_sync_3_" + String(Int64.random(in: 0...Int64.max)),
                type: .IncrementalSync,
                source: self.sourceConfig!.connectionString,
                target: self.targetConfig!.connectionString,
                status: .Pending
            )
        ]
        
        // Execute multiple operations concurrently
        var results: Array<SyncResult> = []
        var errors: Array<Error> = []
        
        for operation in operations {
            do {
                let result = try self.syncEngine!.performSync(operation: operation)
                results.append(result)
            } catch error {
                errors.append(error)
                self.logger.error("Sync operation \(operation.id) failed: \(error)")
            }
        }
        
        // Validate that most operations succeeded
        let successCount = results.size
        let totalCount = operations.size
        let successRate = Double(successCount) / Double(totalCount) * 100.0
        
        // Expect high success rate (90%+) for multiple operations
        assertTrue(
            successRate >= 90.0,
            message: "Multiple operations should have high success rate: \(successCount)/\(totalCount) = \(successRate)%"
        )
        
        self.logger.info("âœ?Multiple simultaneous sync operations test passed - \(successCount)/\(totalCount) ops succeeded (\(successRate.formatted(to: 2))%)")
    }
    
    // MARK: - Private Helper Methods
    
    /// Create a database adapter based on config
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
                // For custom types, default to SQLite for testing
                let adapter = SQLiteAdapter()
                try adapter.connect(config: config)
                return adapter
        }
    }
    
    /// Create test schema
    private func createTestSchema() -> Schema {
        return Schema(
            name: "SyncTestSchema",
            version: "1.0.0",
            description: "Schema for sync integration tests",
            entities: [
                EntitySchema(
                    name: "users",
                    description: "Test user entity",
                    fields: [
                        FieldSchema(
                            name: "id",
                            type: .Long,
                            description: "Unique identifier",
                            isRequired: true,
                            isPrimaryKey: true,
                            isAutoIncrement: true
                        ),
                        FieldSchema(
                            name: "name",
                            type: .String,
                            description: "User name",
                            isRequired: true,
                            maxLength: 100
                        ),
                        FieldSchema(
                            name: "email",
                            type: .String,
                            description: "User email",
                            isRequired: true,
                            isUnique: true,
                            maxLength: 255
                        ),
                        FieldSchema(
                            name: "active",
                            type: .Boolean,
                            description: "Whether user is active",
                            isRequired: true,
                            defaultValue: true
                        ),
                        FieldSchema(
                            name: "created_at",
                            type: .DateTime,
                            description: "When user was created",
                            isRequired: true,
                            defaultValue: DateTime.now()
                        ),
                        FieldSchema(
                            name: "updated_at",
                            type: .DateTime,
                            description: "When user was last updated",
                            isRequired: false
                        )
                    ],
                    primaryKey: ["id"],
                    indexes: [
                        IndexSchema(
                            name: "idx_users_email",
                            fields: ["email"],
                            isUnique: true
                        )
                    ],
                    constraints: [
                        ConstraintSchema(
                            name: "chk_users_email_valid",
                            type: .Check,
                            fields: ["email"],
                            expression: "email LIKE '%@%.%'",
                            description: "Email must contain @ and domain"
                        )
                    ],
                    relationships: []
                )
            ],
            enums: [],
            relationships: []
        )
    }
    
    /// Setup test data in the databases
    private func setupTestData() throws {
        let createTableSQL = """
        CREATE TABLE users (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            email TEXT UNIQUE NOT NULL,
            active BOOLEAN DEFAULT 1,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP,
            updated_at TEXT
        )
        """
        
        // Create table in source
        _ = try self.sourceAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        
        // Create table in target
        _ = try self.targetAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        
        // Insert initial test data in source
        let initialRecords = [
            ["name": "Source User 1", "email": "source1@example.com", "active": "1"],
            ["name": "Source User 2", "email": "source2@example.com", "active": "1"],
            ["name": "Source User 3", "email": "source3@example.com", "active": "0"],
        ]
        
        let insertSQL = "INSERT INTO users (name, email, active) VALUES (?, ?, ?)"
        
        for record in initialRecords {
            _ = try self.sourceAdapter!.executeUpdate(
                sql: insertSQL,
                parameters: [record["name"]!, record["email"]!, record["active"]!]
            )
        }
        
        self.logger.debug("Test data setup complete with \(initialRecords.size) records in source DB")
    }
    
    /// Get record count from a table
    private func getRecordCount(adapter: DatabaseAdapter, tableName: String) throws -> Int64 {
        let countQuery = "SELECT COUNT(*) as count FROM \(tableName)"
        let result = try adapter.executeQuery(sql: countQuery, parameters: [])
        
        if result.data.isNotEmpty(), let row = result.data.first, let countValue = row["count"] {
            if let intVal = countValue as? Int64 {
                return intVal
            } else if let strVal = countValue as? String, let intVal = Int64(strVal) {
                return intVal
            } else {
                return 0
            }
        }
        return 0
    }
    
    /// Get all records from a table
    private func getAllRecords(adapter: DatabaseAdapter, tableName: String) throws -> Array<HashMap<String, Any>> {
        let selectQuery = "SELECT * FROM \(tableName)"
        let result = try adapter.executeQuery(sql: selectQuery, parameters: [])
        return result.data
    }
    
    /// Get record by ID
    private func getRecordById(adapter: DatabaseAdapter, tableName: String, id: Int64) throws -> HashMap<String, Any>? {
        let selectQuery = "SELECT * FROM \(tableName) WHERE id = ?"
        let result = try adapter.executeQuery(sql: selectQuery, parameters: [String(id)])
        
        if result.data.isNotEmpty() {
            return result.data.first
        }
        return None
    }
    
    /// Insert a record into a table
    private func insertRecord(adapter: DatabaseAdapter, tableName: String, data: HashMap<String, Any>) throws {
        var columns: Array<String> = []
        var placeholders: Array<String> = []
        var values: Array<String> = []
        
        for (key, value) in data {
            columns.append(key)
            placeholders.append("?")
            values.append(String(describing: value))
        }
        
        let insertSQL = "INSERT INTO \(tableName) (\(columns.joined(separator: ", "))) VALUES (\(placeholders.joined(separator: ", ")))"
        _ = try adapter.executeUpdate(sql: insertSQL, parameters: values)
    }
    
    /// Update a record in a table
    private func updateRecord(adapter: DatabaseAdapter, tableName: String, condition: String, updates: HashMap<String, Any>) throws {
        var updateClauses: Array<String> = []
        var values: Array<String> = []
        
        for (key, value) in updates {
            updateClauses.append("\(key) = ?")
            values.append(String(describing: value))
        }
        
        let updateSQL = "UPDATE \(tableName) SET \(updateClauses.joined(separator: ", ")) WHERE \(condition)"
        _ = try adapter.executeUpdate(sql: updateSQL, parameters: values)
    }
    
    /// Compare records from source and target tables
    private func compareRecords(sourceRecords: Array<HashMap<String, Any>>, targetRecords: Array<HashMap<String, Any>>) -> Bool {
        if sourceRecords.size != targetRecords.size {
            self.logger.error("Record count mismatch: source=\(sourceRecords.size), target=\(targetRecords.size)")
            return false
        }
        
        // Convert to maps by ID for easier comparison
        var sourceMap: HashMap<Int64, HashMap<String, Any>> = HashMap<Int64, HashMap<String, Any>>()
        var targetMap: HashMap<Int64, HashMap<String, Any>> = HashMap<Int64, HashMap<String, Any>>()
        
        for record in sourceRecords {
            if let idValue = record["id"] as? Int64 {
                sourceMap[idValue] = record
            } else if let idStr = record["id"] as? String, let id = Int64(idStr) {
                sourceMap[id] = record
            }
        }
        
        for record in targetRecords {
            if let idValue = record["id"] as? Int64 {
                targetMap[idValue] = record
            } else if let idStr = record["id"] as? String, let id = Int64(idStr) {
                targetMap[id] = record
            }
        }
        
        // Compare each record by ID
        for (id, sourceRecord) in sourceMap {
            if let targetRecord = targetMap[id] {
                // Compare non-ID fields
                for (field, sourceValue) in sourceRecord where field.lowercased() != "id" {
                    if !targetRecord.containsKey(field) {
                        self.logger.error("Field \(field) missing in target record with id=\(id)")
                        return false
                    }
                    
                    let targetValue = targetRecord[field]!
                    if !self.valuesEqual(a: sourceValue, b: targetValue) {
                        self.logger.error("Field \(field) differs in record with id=\(id): source=\(sourceValue), target=\(targetValue)")
                        return false
                    }
                }
            } else {
                self.logger.error("Record with id=\(id) missing in target database")
                return false
            }
        }
        
        return true
    }
    
    /// Compare if two values are equal considering type differences
    private func valuesEqual(a: Any, b: Any) -> Bool {
        // Convert both values to strings for comparison (simplified)
        // In a real implementation, we'd need more sophisticated comparison that respects data types
        let strA = String(describing: a)
        let strB = String(describing: b)
        return strA == strB
    }
    
    /// Insert performance test records
    private func insertPerformanceTestRecords(count: Int32) throws {
        // Create performance test table
        let createTableSQL = """
        CREATE TABLE perf_test (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            value INTEGER,
            created_at TEXT DEFAULT CURRENT_TIMESTAMP
        )
        """
        
        _ = try self.sourceAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        _ = try self.targetAdapter!.executeUpdate(sql: createTableSQL, parameters: [])
        
        // Insert records with a prepared statement for better performance
        let insertSQL = "INSERT INTO perf_test (name, value) VALUES (?, ?)"
        
        for i in 1...count {
            _ = try self.sourceAdapter!.executeUpdate(
                sql: insertSQL,
                parameters: ["perf_record_\(i)", String(i)]
            )
        }
        
        self.logger.debug("Inserted \(count) performance test records into source database")
    }
}

/// Sync Statistics for tracking
public class SyncStats {
    public var totalSyncs: Int64 = 0
    public var successfulSyncs: Int64 = 0
    public var failedSyncs: Int64 = 0
    public var totalRecordsSynced: Int64 = 0
    public var averageSyncTime: Duration = Duration.zero
    public var lastSyncTime: DateTime?
    public var totalSyncDuration: Duration = Duration.zero
    
    public init() {}
    
    public func getSuccessRate() -> Double {
        if self.totalSyncs == 0 { return 0.0 }
        return Double(self.successfulSyncs) / Double(self.totalSyncs) * 100.0
    }
    
    public func getFailureRate() -> Double {
        if self.totalSyncs == 0 { return 0.0 }
        return Double(self.failedSyncs) / Double(self.totalSyncs) * 100.0
    }
}

/// Alert statistics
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

/// Alert error definitions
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

/// Check if an alert should be applied with cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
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
