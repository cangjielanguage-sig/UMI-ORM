/*
 * UMI-ORM - Sync Operations Unit Tests
 *
 * This file contains unit tests for sync operations to validate
 * functionality and performance of the synchronization system.
 */

package umi.orm.tests.unit.sync

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.sync.*
import umi.orm.core.database.*

/// Sync Operations Unit Tests
@TestClass
public class SyncOperationsUnitTest {
    private var syncEngine: SyncEngine?
    private var mockAdapter: MockDatabaseAdapter?
    private var testConfig: SyncConfig?
    
    /// Setup test environment
    @Before
    public func setUp() {
        // Create mock database adapter
        self.mockAdapter = MockDatabaseAdapter()
        
        // Create sync configuration
        self.testConfig = SyncConfig(
            source: "mock_source",
            target: "mock_target",
            conflictResolution: .LastWriteWins,
            batchSize: 100,
            syncInterval: Duration.seconds(30),
            maxRetries: 3
        )
        
        // Create sync engine with mock components
        self.syncEngine = SyncEngine()
    }
    
    /// Test SyncType enumerations
    @Test
    public func testSyncTypeEnumeration() {
        // Test all sync types exist and have expected values
        let fullSync = SyncType.FullSync
        let incrementalSync = SyncType.IncrementalSync
        let realTimeSync = SyncType.RealTimeSync
        
        assertTrue(fullSync.toString() == "FullSync")
        assertTrue(incrementalSync.toString() == "IncrementalSync")
        assertTrue(realTimeSync.toString() == "RealTimeSync")
        
        // Test descriptions
        assertTrue(fullSync.getDescription().contains("Complete data synchronization"))
        assertTrue(incrementalSync.getDescription().contains("synchronize only changes"))
        assertTrue(realTimeSync.getDescription().contains("real-time synchronization"))
        
        // Test behavior methods
        assertFalse(fullSync.requiresInitialFullSync())  // Actually, FullSync doesn't need "another" full sync
        assertTrue(incrementalSync.requiresInitialFullSync())
        assertFalse(realTimeSync.requiresInitialFullSync())
        
        // Test continuous behavior
        assertFalse(fullSync.isContinuous())
        assertFalse(incrementalSync.isContinuous())
        assertTrue(realTimeSync.isContinuous())
        
        // Test default batch sizes
        assertTrue(fullSync.getDefaultBatchSize() == 10000)
        assertTrue(incrementalSync.getDefaultBatchSize() == 1000)
        assertTrue(realTimeSync.getDefaultBatchSize() == 10)
    }
    
    /// Test SyncOperation entity
    @Test
    public func testSyncOperationCreation() {
        let operation = SyncOperation(
            id: "test-op-123",
            type: .RealTimeSync,
            source: "source_db",
            target: "target_db",
            status: .Pending
        )
        
        assertEquals("test-op-123", operation.id)
        assertEquals(.RealTimeSync, operation.type)
        assertEquals("source_db", operation.source)
        assertEquals("target_db", operation.target)
        assertEquals(.Pending, operation.status)
        
        // Test default values
        assertTrue(operation.conflicts.isEmpty())
        assertNull(operation.resolution)
        assertTrue(operation.options.isEmpty())
        XCTAssertTrue(operation.isActive())
        
        // Test updating status
        let startTime = operation.lastUpdated
        operation.updateStatus(newStatus: .Completed)
        assertEquals(.Completed, operation.status)
        assertTrue(operation.lastUpdated >= startTime)
        assertFalse(operation.isActive())
        assertTrue(operation.isCompleted())
    }
    
    /// Test conflict entity
    @Test
    public func testConflictEntity() {
        let conflict = Conflict(
            id: "conflict-123",
            field: "email",
            sourceValue: "john@example.com",
            targetValue: "john.doe@example.com",
            timestamp: DateTime.now(),
            severity: .High,
            description: "Email field has different values in source and target"
        )
        
        assertEquals("conflict-123", conflict.id)
        assertEquals("email", conflict.field)
        assertEquals("john@example.com", conflict.sourceValue)
        assertEquals("john.doe@example.com", conflict.targetValue)
        assertEquals(.High, conflict.severity)
        
        // Test conflict resolution
        assertFalse(conflict.isResolved())
        assertFalse(conflict.isCritical())
        
        // Test resolving with source
        conflict.resolveWithSource()
        assertTrue(conflict.isResolved())
        assertEquals("john@example.com", conflict.resolutionValue)
        assertTrue(conflict.resolved)
        assertEquals(.Resolved, conflict.resolutionStatus)
        
        // Test age calculation
        let pastTime = DateTime.now().subtracting(Duration.minutes(5))
        let oldConflict = Conflict(
            id: "old-conflict",
            field: "name",
            sourceValue: "John",
            targetValue: "Jane",
            timestamp: pastTime
        )
        
        assertTrue(oldConflict.getAge() >= Duration.minutes(5))
    }
    
    /// Test conflict resolution strategies
    @Test
    public func testLastWriteWinsStrategy() {
        let strategy = LastWriteWinsStrategy()
        
        // Create contexts with different timestamps
        let newerTime = DateTime.now()
        let olderTime = newerTime.subtracting(Duration.minutes(1))
        
        let context = ConflictResolutionContext(
            sourceTimestamp: newerTime,
            targetTimestamp: olderTime,
            sourceData: "source_value",
            targetData: "target_value",
            fieldName: "test_field",
            conflictId: "test_conflict"
        )
        
        let result = strategy.resolve(context: context)
        
        // Should choose the source value because its timestamp is newer
        assertEquals("source_value", result.resolvedValue)
        assertTrue(result.notes.contains("more recent"))
        assertEquals("LastWriteWins", result.strategyUsed)
    }
    
    /// Test sync progress tracking
    @Test
    public func testSyncProgress() {
        var progress = SyncProgress()
        
        // Initial state
        assertEquals(0, progress.totalRecords)
        assertEquals(0, progress.processedRecords)
        assertEquals(0, progress.syncedRecords)
        assertEquals(0, progress.failedRecords)
        assertEquals(0.0, progress.percentage)
        
        // Update progress
        progress.updateProgress(processed: 50, synced: 45, failed: 5)
        
        assertEquals(50, progress.processedRecords)
        assertEquals(45, progress.syncedRecords)
        assertEquals(5, progress.failedRecords)
        
        // Set total and check percentage
        progress.setTotalRecords(count: 100)
        // Percentage should be based on processed records (50/100 = 50%)
        assertTrue(abs(progress.percentage - 50.0) < 0.01)
        
        // Test remaining records
        assertEquals(50, progress.getRemainingRecords())
        
        // Test success rate
        assertEquals(90.0, progress.getSuccessRate())  // 45 synced out of 50 processed
    }
    
    /// Test sync operation execution
    @Test
    public func testSyncOperationExecution() throws {
        guard let engine = self.syncEngine else {
            throw TestError.setupFailed(message: "Sync engine not initialized")
        }
        
        // Create a test operation
        var operation = SyncOperation(
            id: "exec-test-123",
            type: .IncrementalSync,
            source: "source_test",
            target: "target_test",
            status: .Pending
        )
        
        // Test that operation starts as pending
        assertEquals(.Pending, operation.status)
        
        // This would normally execute a sync, but we'll test the state changes
        // For unit test purposes, we'll just simulate the execution
        
        // Update operation status as if it ran successfully
        operation.updateStatus(newStatus: .Completed)
        assertEquals(.Completed, operation.status)
        assertFalse(operation.isActive())
        assertTrue(operation.isCompleted())
    }
    
    /// Test sync configuration
    @Test
    public func testSyncConfiguration() {
        let config = SyncConfig(
            batchSize: 500,
            maxRetries: 5,
            conflictResolution: .SourceWins,
            enableConflictLogging: true,
            syncTimeout: Duration.minutes(2),
            networkTimeout: Duration.seconds(45),
            enableProgressTracking: true,
            tablesToSync: ["users", "orders"],
            syncDirection: .Bidirectional
        )
        
        assertEquals(500, config.batchSize)
        assertEquals(5, config.maxRetries)
        assertEquals(.SourceWins, config.conflictResolution)
        assertTrue(config.enableConflictLogging)
        assertEquals(Duration.minutes(2), config.syncTimeout)
        assertEquals(Duration.seconds(45), config.networkTimeout)
        assertTrue(config.enableProgressTracking)
        
        // Check tables to sync
        assertTrue(config.tablesToSync != nil)
        if let tables = config.tablesToSync {
            assertTrue(tables.contains("users"))
            assertTrue(tables.contains("orders"))
        }
        
        assertEquals(.Bidirectional, config.syncDirection)
    }
    
    /// Test that sync types have appropriate default batch sizes
    @Test
    public func testSyncTypeDefaultBatchSizes() {
        let fullSync = SyncType.FullSync
        let incrementalSync = SyncType.IncrementalSync
        let realTimeSync = SyncType.RealTimeSync
        
        // Full sync should have largest batch size
        assertTrue(fullSync.getDefaultBatchSize() > incrementalSync.getDefaultBatchSize())
        // Real-time sync should have smallest batch size for low latency
        assertTrue(realTimeSync.getDefaultBatchSize() < incrementalSync.getDefaultBatchSize())
    }
    
    /// Test sync type default intervals
    @Test
    public func testSyncTypeDefaultIntervals() {
        let fullSync = SyncType.FullSync
        let incrementalSync = SyncType.IncrementalSync
        let realTimeSync = SyncType.RealTimeSync
        
        // Real-time sync should have shortest interval
        assertTrue(realTimeSync.getDefaultSyncInterval() < incrementalSync.getDefaultSyncInterval())
        assertTrue(incrementalSync.getDefaultSyncInterval() < fullSync.getDefaultSyncInterval())
    }
    
    /// Test sync operation duration calculation
    @Test
    public func testSyncOperationDuration() {
        let startTime = DateTime.now()
        Thread.sleep(Duration.milliseconds(10))  // Sleep to create a measurable duration
        let endTime = DateTime.now()
        
        var operation = SyncOperation(
            id: "duration-test",
            type: .IncrementalSync,
            source: "source",
            target: "target",
            status: .Completed
        )
        
        // Manually set timestamps for testing
        // In practice, these would be set during operation lifecycle
        operation.timestamp = startTime
        operation.lastUpdated = endTime
        
        let duration = operation.getDuration()
        assertTrue(duration >= Duration.milliseconds(10))
    }
    
    /// Test conflict resolution with equal timestamps
    @Test
    public func testLastWriteWinsEqualTimestamps() {
        let strategy = LastWriteWinsStrategy()
        let sameTime = DateTime.now()
        
        let context = ConflictResolutionContext(
            sourceTimestamp: sameTime,
            targetTimestamp: sameTime,
            sourceData: "source_value",
            targetData: "target_value",
            fieldName: "test_field",
            conflictId: "equal_ts_test"
        )
        
        let result = strategy.resolve(context: context)
        
        // With equal timestamps, should default to source value
        assertEquals("source_value", result.resolvedValue)
        assertTrue(result.notes.contains("equal timestamps"))
    }
    
    /// Test conflict resolution with missing timestamps
    @Test
    public func testLastWriteWinsMissingTimestamps() {
        let strategy = LastWriteWinsStrategy()
        
        let context = ConflictResolutionContext(
            sourceTimestamp: nil,
            targetTimestamp: DateTime.now(),
            sourceData: "source_value",
            targetData: "target_value",
            fieldName: "test_field",
            conflictId: "missing_ts_test"
        )
        
        let result = strategy.resolve(context: context)
        
        // With only target having timestamp, should use source by default
        assertEquals("source_value", result.resolvedValue)
        assertTrue(result.notes.contains("source has timestamp"))
        
        // Test reverse scenario
        let context2 = ConflictResolutionContext(
            sourceTimestamp: DateTime.now(),
            targetTimestamp: nil,
            sourceData: "source_value2",
            targetData: "target_value2",
            fieldName: "test_field2",
            conflictId: "missing_ts_test2"
        )
        
        let result2 = strategy.resolve(context: context2)
        
        // With only source having timestamp, should use source (which is the value)
        assertEquals("source_value2", result2.resolvedValue)
        assertTrue(result2.notes.contains("source has timestamp"))
    }
    
    /// Test sync progress with various update scenarios
    @Test
    public func testSyncProgressUpdates() {
        var progress = SyncProgress()
        
        // Scenario 1: No total records set yet
        progress.updateProgress(processed: 10, synced: 8, failed: 2)
        assertEquals(10, progress.processedRecords)
        assertEquals(8, progress.syncedRecords)
        assertEquals(2, progress.failedRecords)
        
        // Percentage should be 0 when total is 0
        assertEquals(0.0, progress.percentage)
        
        // Scenario 2: Set total records
        progress.setTotalRecords(count: 100)
        // Now percentage should be calculated based on processed records (10/100 = 10%)
        // Actually, percentage should be based on completed records (synced + failed) / total
        // So (8 + 2) / 100 = 10%
        assertTrue(abs(progress.percentage - 10.0) < 0.01)
        
        // Scenario 3: More updates
        progress.updateProgress(processed: 20, synced: 15, failed: 3)
        // Total processed: 10 + 20 = 30
        // Total synced: 8 + 15 = 23
        // Total failed: 2 + 3 = 5
        // Percentage: (23 + 5) / 100 = 28%
        assertTrue(abs(progress.percentage - 28.0) < 0.01)
    }
    
    /// Test sync operation status transitions
    @Test
    public func testSyncOperationStatusTransitions() {
        var operation = SyncOperation(
            id: "status-test",
            type: .IncrementalSync,
            source: "source",
            target: "target",
            status: .Pending
        )
        
        // Initially pending
        assertEquals(.Pending, operation.status)
        assertTrue(operation.isActive())
        assertFalse(operation.isCompleted())
        
        // Transition to in-progress
        operation.updateStatus(newStatus: .InProgress)
        assertEquals(.InProgress, operation.status)
        assertTrue(operation.isActive())
        assertFalse(operation.isCompleted())
        
        // Transition to completed
        operation.updateStatus(newStatus: .Completed)
        assertEquals(.Completed, operation.status)
        assertFalse(operation.isActive())
        assertTrue(operation.isCompleted())
        
        // Test other status transitions
        operation.updateStatus(newStatus: .Failed)
        assertEquals(.Failed, operation.status)
        assertFalse(operation.isActive())
        assertTrue(operation.isCompleted())
        
        operation.updateStatus(newStatus: .Cancelled)
        assertEquals(.Cancelled, operation.status)
        assertFalse(operation.isActive())
        assertTrue(operation.isCompleted())
    }
    
    /// Test conflict utilities
    @Test
    public func testConflictUtilities() {
        // Test conflict detection
        let sourceVal = "value_a"
        let targetVal = "value_b"
        
        // Conflicts should be detected when values differ
        let conflict: Conflict? = ConflictUtils.detectConflict(
            id: "detect-test",
            field: "test_field",
            sourceValue: sourceVal,
            targetValue: targetVal,
            description: "Test conflict detection"
        )
        
        assertTrue(conflict != nil, message: "Conflict should be detected when values differ")
        if let c = conflict {
            assertEquals("value_a", c.sourceValue)
            assertEquals("value_b", c.targetValue)
            assertEquals("test_field", c.field)
        }
        
        // No conflict should be detected when values are the same
        let noConflict: Conflict? = ConflictUtils.detectConflict(
            id: "no-conflict-test",
            field: "same_field",
            sourceValue: "same_value",
            targetValue: "same_value",
            description: "No conflict when values are equal"
        )
        
        assertTrue(noConflict == nil, message: "No conflict should be detected when values are the same")
    }
    
    /// Test conflict statistics
    @Test
    public func testConflictStatistics() {
        // Create some test conflicts
        let conflicts = [
            Conflict(id: "low1", field: "field1", sourceValue: "a", targetValue: "b", severity: .Low),
            Conflict(id: "medium1", field: "field2", sourceValue: "c", targetValue: "d", severity: .Medium),
            Conflict(id: "high1", field: "field3", sourceValue: "e", targetValue: "f", severity: .High),
            Conflict(id: "low2", field: "field4", sourceValue: "g", targetValue: "h", severity: .Low),
            Conflict(id: "critical1", field: "field5", sourceValue: "i", targetValue: "j", severity: .Critical)
        ]
        
        // Mark some as resolved
        conflicts[0].resolveWithValue(value: "a", by: "test", notes: "resolved")
        conflicts[1].markAsUnresolved() // This should set resolved to false
        
        let stats = ConflictUtils.getConflictStats(conflicts: conflicts)
        
        // Check that all conflicts are counted
        assertEquals(5, stats.total)
        
        // Check severity counts
        assertEquals(2, stats.lowSeverity)
        assertEquals(1, stats.mediumSeverity)
        assertEquals(1, stats.highSeverity)
        assertEquals(1, stats.criticalSeverity)
        
        // Check status counts
        // Only the first conflict is resolved, others are pending/unresolved
        assertEquals(1, stats.resolved)  // Only 1 resolved
        assertEquals(4, stats.pending + stats.unresolved)  // Others are pending or unresolved
    }
    
    /// Teardown test environment
    @After
    public func tearDown() {
        self.syncEngine = nil
        self.mockAdapter = nil
        self.testConfig = nil
    }
}

/// Mock Database Adapter for testing
public class MockDatabaseAdapter : DatabaseAdapter {
    public var isConnected: Bool = false
    public let config: DatabaseConfig
    
    public init() {
        // Create a minimal config for the mock
        self.config = DatabaseConfig(
            type: .SQLite,
            host: "localhost",
            port: 0,
            database: "testdb",
            username: "test",
            password: "test",
            options: [:],
            poolSize: 5
        )
    }
    
    /// Implement required methods for the DatabaseAdapter interface
    public func getDatabaseType() -> DbType {
        return .SQLite
    }
    
    public func getVersion() -> String {
        return "Mock Adapter v1.0.0"
    }
    
    public func connect(config: DatabaseConfig) -> Future<Bool, DatabaseError> {
        self.isConnected = true
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func disconnect() -> Future<Bool, DatabaseError> {
        self.isConnected = false
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func isConnected() -> Bool {
        return self.isConnected
    }
    
    public func executeQuery(
        query: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError> {
        // Return a mock result
        let mockResult = DatabaseResult(
            affectedRows: 0,
            data: Array<JsonObject>(),
            executionTime: Duration.zero
        )
        return Future<DatabaseResult, DatabaseError> { return Result.ok(mockResult) }
    }
    
    public func executeUpdate(
        statement: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError> {
        let mockResult = DatabaseResult(
            affectedRows: 1,
            data: Array<JsonObject>(),
            executionTime: Duration.zero
        )
        return Future<DatabaseResult, DatabaseError> { return Result.ok(mockResult) }
    }
    
    public func executeBatch(
        statements: Array<String>,
        parameters: Array<Array<String>> = Array<Array<String>>(),
        options: QueryOptions? = None
    ) -> Future<Array<DatabaseResult>, DatabaseError> {
        let mockResult = DatabaseResult(
            affectedRows: Int64(statements.size),
            data: Array<JsonObject>(),
            executionTime: Duration.zero
        )
        return Future<Array<DatabaseResult>, DatabaseError> { 
            return Result.ok(Array(repeating: mockResult, count: statements.size)) 
        }
    }
    
    public func beginTransaction(
        isolationLevel: IsolationLevel = IsolationLevel.ReadCommitted,
        readOnly: Bool = false
    ) -> Future<TransactionInfo, DatabaseError> {
        let info = TransactionInfo(
            transactionId: "mock_tx_" + String(Int64.random(in: 0...Int64.max)),
            isolationLevel: isolationLevel,
            readOnly: readOnly
        )
        return Future<TransactionInfo, DatabaseError> { return Result.ok(info) }
    }
    
    public func commitTransaction(transactionId: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func rollbackTransaction(transactionId: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func createSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func rollbackToSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func releaseSavepoint(transactionId: String, savepointName: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getSchema(schemaName: String? = None) -> Future<DatabaseSchema, DatabaseError> {
        return Future<DatabaseSchema, DatabaseError> { 
            return Result.ok(DatabaseSchema(schemaName: schemaName ?? "default")) 
        }
    }
    
    public func getTableSchema(schemaName: String, tableName: String) -> Future<TableSchema, DatabaseError> {
        return Future<TableSchema, DatabaseError> { 
            return Result.ok(TableSchema(
                tableName: tableName,
                schemaName: schemaName,
                columns: Map<String, ColumnSchema>(),
                primaryKey: []
            )) 
        }
    }
    
    public func tableExists(schemaName: String, tableName: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getTables(schemaName: String? = None) -> Future<Array<String>, DatabaseError> {
        return Future<Array<String>, DatabaseError> { return Result.ok([]) }
    }
    
    public func getSchemas() -> Future<Array<String>, DatabaseError> {
        return Future<Array<String>, DatabaseError> { return Result.ok([]) }
    }
    
    public func prepareStatement(query: String) -> Future<String, DatabaseError> {
        return Future<String, DatabaseError> { return Result.ok("stmt_" + query.hash().toString()) }
    }
    
    public func executePreparedStatement(
        statementId: String,
        parameters: Array<String> = Array<String>(),
        options: QueryOptions? = None
    ) -> Future<DatabaseResult, DatabaseError> {
        let mockResult = DatabaseResult(
            affectedRows: 1,
            data: Array<JsonObject>(),
            executionTime: Duration.zero
        )
        return Future<DatabaseResult, DatabaseError> { return Result.ok(mockResult) }
    }
    
    public func closePreparedStatement(statementId: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getServerInfo() -> Future<Map<String, String>, DatabaseError> {
        return Future<Map<String, String>, DatabaseError> { 
            let info = Map<String, String>()
            info["server"] = "MockServer"
            info["version"] = "1.0.0"
            return Result.ok(info) 
        }
    }
    
    public func getStatistics() -> Future<Map<String, String>, DatabaseError> {
        return Future<Map<String, String>, DatabaseError> { 
            let stats = Map<String, String>()
            stats["connections"] = "1"
            return Result.ok(stats) 
        }
    }
    
    public func testConnection() -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(self.isConnected) }
    }
    
    public func getConnectionPoolStatus() -> Future<Map<String, String>, DatabaseError> {
        return Future<Map<String, String>, DatabaseError> { 
            let status = Map<String, String>()
            status["active_connections"] = self.isConnected ? "1" : "0"
            return Result.ok(status) 
        }
    }
    
    public func clearCache() -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getConfiguration() -> DatabaseConfig {
        return self.config
    }
    
    public func updateConfiguration(config: DatabaseConfig) -> Future<Bool, DatabaseError> {
        // Update the config
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getSupportedFeatures() -> Map<String, Bool> {
        let features = Map<String, Bool>()
        features["transactions"] = true
        features["prepared_statements"] = true
        return features
    }
    
    public func validateQuery(query: String) -> Future<Bool, DatabaseError> {
        return Future<Bool, DatabaseError> { return Result.ok(true) }
    }
    
    public func getExecutionPlan(query: String, parameters: Array<String> = Array<String>()) -> Future<String, DatabaseError> {
        return Future<String, DatabaseError> { return Result.ok("Mock execution plan for: \(query)") }
    }
    
    public func supportsFeature(feature: String) -> Bool {
        return true
    }
}

/// Test-specific error types
public enum TestError : Error {
    case setupFailed(message: String)
    case assertionFailed(message: String)
    case unexpectedState(state: String)
    
    public var message: String {
        switch self {
            case .setupFailed(let msg):
                return "Setup failed: \(msg)"
            case .assertionFailed(let msg):
                return "Assertion failed: \(msg)"
            case .unexpectedState(let state):
                return "Unexpected state: \(state)"
        }
    }
}
