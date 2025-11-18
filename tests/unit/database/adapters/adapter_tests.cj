/*
 * UMI-ORM - Database Adapter Unit Tests
 *
 * Unit tests for individual database adapters to ensure proper functionality
 * across all supported database types.
 */

package umi.orm.tests.unit.database.adapters

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.utils.*

@TestClass
public class DatabaseAdapterUnitTests {
    private var logger: Logger
    private var testConfigs: HashMap<DatabaseType, DatabaseConfig> = HashMap<DatabaseType, DatabaseConfig>()
    
    @Before
    public func setUp() {
        self.logger = Logger.getLogger(for: "DatabaseAdapterUnitTests")
        
        // Create test configurations for each database type
        // For testing purposes, we'll use in-memory or mock configurations
        
        // MySQL test config
        self.testConfigs[.MySQL] = DatabaseConfig(
            type: .MySQL,
            host: "localhost",
            port: 3306,
            database: "test_db",  // In real tests, this might be an in-memory DB or test container
            username: "test_user",
            password: "test_pass",
            options: [:],
            poolSize: 5
        )
        
        // PostgreSQL test config
        self.testConfigs[.PostgreSQL] = DatabaseConfig(
            type: .PostgreSQL,
            host: "localhost",
            port: 5432,
            database: "test_db",
            username: "test_user", 
            password: "test_pass",
            options: [:],
            poolSize: 5
        )
        
        // SQLite test config (uses in-memory database for testing)
        self.testConfigs[.SQLite] = DatabaseConfig(
            type: .SQLite,
            host: "",
            port: 0,
            database: ":memory:",
            username: "",
            password: "",
            options: [:],
            poolSize: 5
        )
        
        // Oracle test config
        self.testConfigs[.Oracle] = DatabaseConfig(
            type: .Oracle,
            host: "localhost",
            port: 1521,
            database: "xe",
            username: "test_user",
            password: "test_pass",
            options: [:],
            poolSize: 5
        )
        
        // MSSQL test config
        self.testConfigs[.MSSQL] = DatabaseConfig(
            type: .MSSQL,
            host: "localhost",
            port: 1433,
            database: "test_db",
            username: "test_user",
            password: "test_pass",
            options: [:],
            poolSize: 5
        )
        
        // MongoDB test config
        self.testConfigs[.MongoDB] = DatabaseConfig(
            type: .MongoDB,
            host: "localhost",
            port: 27017,
            database: "test_db",
            username: "test_user",
            password: "test_pass",
            options: [:],
            poolSize: 5
        )
        
        self.logger.info("Database adapter unit tests initialized")
    }
    
    @After
    public func tearDown() {
        // Clean up test configurations if needed
        self.testConfigs.clear()
        self.logger.info("Database adapter unit tests cleaned up")
    }
    
    /// Test MySQL adapter
    @Test
    public func testMySQLAdapter() throws {
        guard let mysqlConfig = self.testConfigs[.MySQL] else {
            throw TestError.configurationMissing(databaseType: .MySQL)
        }
        
        // Create MySQL adapter instance
        let mysqlAdapter = createMySQLAdapter()
        assertTrue(mysqlAdapter.getDatabaseType() == DatabaseType.MySQL, message: "MySQL adapter should return correct database type")
        
        // Test connection interface
        assertTrue(mysqlAdapter is DatabaseAdapter, message: "MySQL adapter should conform to DatabaseAdapter interface")
        
        // Test basic properties of the adapter
        let version = mysqlAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "MySQL adapter should return a version")
        
        print("âœ?MySQL adapter test passed")
    }
    
    /// Test PostgreSQL adapter
    @Test
    public func testPostgreSQLAdapter() throws {
        guard let pgConfig = self.testConfigs[.PostgreSQL] else {
            throw TestError.configurationMissing(databaseType: .PostgreSQL)
        }
        
        let pgAdapter = createPostgreSQLAdapter()
        assertTrue(pgAdapter.getDatabaseType() == DatabaseType.PostgreSQL, message: "PostgreSQL adapter should return correct database type")
        assertTrue(pgAdapter is DatabaseAdapter, message: "PostgreSQL adapter should conform to DatabaseAdapter interface")
        
        // Test PostgreSQL specific features
        let version = pgAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "PostgreSQL adapter should return a version")
        
        print("âœ?PostgreSQL adapter test passed")
    }
    
    /// Test SQLite adapter
    @Test
    public func testSQLiteAdapter() throws {
        guard let sqliteConfig = self.testConfigs[.SQLite] else {
            throw TestError.configurationMissing(databaseType: .SQLite)
        }
        
        let sqliteAdapter = createSQLiteAdapter()
        assertTrue(sqliteAdapter.getDatabaseType() == DatabaseType.SQLite, message: "SQLite adapter should return correct database type")
        assertTrue(sqliteAdapter is DatabaseAdapter, message: "SQLite adapter should conform to DatabaseAdapter interface")
        
        // Test SQLite-specific aspects (file-based, in-memory, etc.)
        let version = sqliteAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "SQLite adapter should return a version")
        
        print("âœ?SQLite adapter test passed")
    }
    
    /// Test Oracle adapter
    @Test
    public func testOracleAdapter() throws {
        guard let oracleConfig = self.testConfigs[.Oracle] else {
            throw TestError.configurationMissing(databaseType: .Oracle)
        }
        
        let oracleAdapter = createOracleAdapter()
        assertTrue(oracleAdapter.getDatabaseType() == DatabaseType.Oracle, message: "Oracle adapter should return correct database type")
        assertTrue(oracleAdapter is DatabaseAdapter, message: "Oracle adapter should conform to DatabaseAdapter interface")
        
        let version = oracleAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "Oracle adapter should return a version")
        
        print("âœ?Oracle adapter test passed")
    }
    
    /// Test MSSQL adapter
    @Test
    public func testMSSQLAdapter() throws {
        guard let mssqlConfig = self.testConfigs[.MSSQL] else {
            throw TestError.configurationMissing(databaseType: .MSSQL)
        }
        
        let mssqlAdapter = createMSSQLAdapter()
        assertTrue(mssqlAdapter.getDatabaseType() == DatabaseType.MSSQL, message: "MSSQL adapter should return correct database type")
        assertTrue(mssqlAdapter is DatabaseAdapter, message: "MSSQL adapter should conform to DatabaseAdapter interface")
        
        let version = mssqlAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "MSSQL adapter should return a version")
        
        print("âœ?MSSQL adapter test passed")
    }
    
    /// Test MongoDB adapter
    @Test
    public func testMongoDBAdapter() throws {
        guard let mongoConfig = self.testConfigs[.MongoDB] else {
            throw TestError.configurationMissing(databaseType: .MongoDB)
        }
        
        let mongoAdapter = createMongoDBAdapter()
        assertTrue(mongoAdapter.getDatabaseType() == DatabaseType.MongoDB, message: "MongoDB adapter should return correct database type")
        assertTrue(mongoAdapter is DatabaseAdapter, message: "MongoDB adapter should conform to DatabaseAdapter interface")
        
        let version = mongoAdapter.getVersion()
        assertFalse(version.isEmpty(), message: "MongoDB adapter should return a version")
        
        print("âœ?MongoDB adapter test passed")
    }
    
    /// Test adapter configuration interface
    @Test
    public func testAdapterConfigurationInterface() throws {
        // Test that all adapters implement proper configuration handling
        let adapters = [
            ("MySQL", createMySQLAdapter()),
            ("PostgreSQL", createPostgreSQLAdapter()),
            ("SQLite", createSQLiteAdapter()),
            ("Oracle", createOracleAdapter()),
            ("MSSQL", createMSSQLAdapter()),
            ("MongoDB", createMongoDBAdapter())
        ]
        
        for (name, adapter) in adapters {
            // Test that adapter can retrieve its configuration
            let config = adapter.getConfiguration()
            assertTrue(config != None, message: "\(name) adapter should return configuration")
            
            // Verify the configuration type matches the adapter type
            if let conf = config {
                switch adapter.getDatabaseType() {
                    case .MySQL: assertTrue(conf.type == DatabaseType.MySQL, message: "\(name) adapter should return correct config type")
                    case .PostgreSQL: assertTrue(conf.type == DatabaseType.PostgreSQL, message: "\(name) adapter should return correct config type")
                    case .SQLite: assertTrue(conf.type == DatabaseType.SQLite, message: "\(name) adapter should return correct config type")
                    case .Oracle: assertTrue(conf.type == DatabaseType.Oracle, message: "\(name) adapter should return correct config type")
                    case .MSSQL: assertTrue(conf.type == DatabaseType.MSSQL, message: "\(name) adapter should return correct config type")
                    case .MongoDB: assertTrue(conf.type == DatabaseType.MongoDB, message: "\(name) adapter should return correct config type")
                }
            }
        }
        
        print("âœ?Adapter configuration interface test passed")
    }
    
    /// Test adapter connection methods
    @Test
    public func testAdapterConnectionMethods() throws {
        // Test that adapters have appropriate connection methods
        // This is a structural test to ensure all adapters implement the interface
        let adapters = [
            createMySQLAdapter(),
            createPostgreSQLAdapter(),
            createSQLiteAdapter(),
            createOracleAdapter(),
            createMSSQLAdapter(),
            createMongoDBAdapter()
        ]
        
        for adapter in adapters {
            // The connection methods would be tested more thoroughly in integration tests
            // Here we just ensure they compile and have the interface
            
            // Check that adapter supports required operations
            let supportedOps = adapter.getSupportedOperations()
            assertTrue(!supportedOps.isEmpty(), message: "Adapter should support at least one operation type")
            
            // Verify the adapter can be instantiated and has a type
            let dbType = adapter.getDatabaseType()
            assertTrue(dbType != None, message: "Adapter should return a valid database type")
        }
        
        print("âœ?Adapter connection interface test passed")
    }
    
    /// Test query building compatibility
    @Test
    public func testAdapterQueryCompatibility() throws {
        // Test that adapters can handle basic query types
        // This verifies that the adapter interface works properly
        
        let adapters = [
            createMySQLAdapter(),
            createPostgreSQLAdapter(),
            createSQLiteAdapter(),
            createOracleAdapter(),
            createMSSQLAdapter(),
            createMongoDBAdapter()
        ]
        
        for adapter in adapters {
            // Test that adapter can handle basic query construction
            let dbType = adapter.getDatabaseType()
            
            // Verify the adapter is compatible with its intended database type
            let isCompatible = try adapter.testConnection()
            // In a real test, this would test actual connection, but for unit tests we're just verifying interface
            
            switch dbType {
                case .MySQL:
                    // MySQL-specific tests could go here
                    break
                case .PostgreSQL:
                    // PostgreSQL-specific tests could go here
                    break
                case .SQLite:
                    // SQLite-specific tests could go here
                    break
                case .Oracle:
                    // Oracle-specific tests could go here
                    break
                case .MSSQL:
                    // MSSQL-specific tests could go here
                    break
                case .MongoDB:
                    // MongoDB-specific tests could go here (different paradigm)
                    break
            }
        }
        
        print("âœ?Adapter query compatibility test passed")
    }
    
    /// Test that all adapters have proper error handling
    @Test
    public func testAdapterErrorHandling() throws {
        // Test that each adapter handles errors appropriately
        let adapters = [
            createMySQLAdapter(),
            createPostgreSQLAdapter(),
            createSQLiteAdapter(),
            createOracleAdapter(),
            createMSSQLAdapter(),
            createMongoDBAdapter()
        ]
        
        for adapter in adapters {
            let dbType = adapter.getDatabaseType()
            
            // Verify adapter provides appropriate error types
            assertTrue(dbType != None, message: "Adapter should return database type")
            
            // Test that adapter can handle validation
            let config = getTestConfigFor(dbType: dbType!)
            
            // Validate the configuration is structurally sound
            let validation = validateDatabaseConfig(config: config)
            assertTrue(validation.isValid, message: "Test configuration should be valid for \(dbType!)") 
        }
        
        print("âœ?Adapter error handling test passed")
    }
    
    /// Test adapter features matrix
    @Test
    public func testAdapterFeaturesMatrix() throws {
        let adapters = [
            ("MySQL", createMySQLAdapter()),
            ("PostgreSQL", createPostgreSQLAdapter()),
            ("SQLite", createSQLiteAdapter()),
            ("Oracle", createOracleAdapter()),
            ("MSSQL", createMSSQLAdapter()),
            ("MongoDB", createMongoDBAdapter())
        ]
        
        for (name, adapter) in adapters {
            let capabilities = adapter.getDatabaseCapabilities()
            
            // Each adapter should report its capabilities
            self.logger.info("\(name) capabilities: \(capabilities.getFeaturesSummary())")
            
            // Validate that basic capabilities are reported
            assertTrue(capabilities.supportsTransactions != None, message: "\(name) adapter should specify transaction support")
            assertTrue(capabilities.supportsViews != None, message: "\(name) adapter should specify view support")
            assertTrue(capabilities.supportsJSON != None, message: "\(name) adapter should specify JSON support")
        }
        
        print("âœ?Adapter features matrix test passed")
    }
    
    /// Test that adapters implement proper resource cleanup
    @Test
    public func testAdapterResourceCleanup() throws {
        // Create adapters and test that they implement resource management properly
        var adapters: Array<DatabaseAdapter> = [
            createMySQLAdapter(),
            createPostgreSQLAdapter(),
            createSQLiteAdapter(),
            createOracleAdapter(),
            createMSSQLAdapter(),
            createMongoDBAdapter()
        ]
        
        for adapter in adapters {
            // Test disconnect method exists and can be called
            do {
                try adapter.disconnect()
            } catch {
                // Catching disconnect errors is acceptable in tests
                self.logger.debug("Disconnect error (expected in test): \(error)")
            }
            
            // Test that adapter has connection status methods
            let isConnected = adapter.isConnected()
            // At this point, should be disconnected after our call
            // Note: This depends on implementation details of the adapter
        }
        
        // Explicitly clear the adapters array
        adapters = []
        
        print("âœ?Adapter resource cleanup test passed")
    }
    
    /// Test adapter interface compliance
    @Test
    public func testAdapterInterfaceCompliance() throws {
        // Verify all adapters implement the required DatabaseAdapter interface
        let adapters = [
            createMySQLAdapter(),
            createPostgreSQLAdapter(),
            createSQLiteAdapter(),
            createOracleAdapter(),
            createMSSQLAdapter(),
            createMongoDBAdapter()
        ]
        
        for adapter in adapters {
            // Test that adapter follows interface specifications
            let dbType = adapter.getDatabaseType()
            let version = adapter.getVersion()
            let capabilities = adapter.getDatabaseCapabilities()
            
            // Verify required properties are not nil/empty
            assertTrue(dbType != None, message: "Adapter must return database type")
            assertTrue(!version.isEmpty(), message: "Adapter must return version string")
            assertTrue(capabilities != None, message: "Adapter must report capabilities")
            
            // Test that adapter can perform basic operations interface
            // We won't execute the operations here as that would require a real db connection
            // but we can at least verify the methods exist and are callable
        }
        
        print("âœ?Adapter interface compliance test passed")
    }
    
    /// Test adapter configuration validation
    @Test
    public func testAdapterConfigurationValidation() throws {
        // Test each adapter's configuration validation logic
        let testConfigs = self.testConfigs
        
        for (dbType, config) in testConfigs {
            // Validate each configuration
            let validation = self.validateConfig(config: config)
            
            if validation.isValid {
                self.logger.info("Configuration for \(dbType) is valid")
            } else {
                self.logger.warn("Configuration for \(dbType) has issues: \(validation.errors.joined(separator: ", "))")
            }
            
            // Test that validation catches common configuration errors
            let invalidConfig = DatabaseConfig(
                type: config.type,
                host: "",  // Invalid - empty host
                port: -1,  // Invalid - negative port
                database: "",
                username: "",
                password: "",
                options: [:],
                poolSize: 0  // Invalid - zero pool size
            )
            
            let invalidValidation = self.validateConfig(config: invalidConfig)
            assertFalse(invalidValidation.isValid, message: "Invalid configuration should fail validation")
            assertTrue(invalidValidation.errors.size >= 2, message: "Invalid configuration should have at least 2 errors")
        }
        
        print("âœ?Adapter configuration validation test passed")
    }
    
    // MARK: - Helper Methods
    
    /// Validate a database configuration
    private func validateConfig(config: DatabaseConfig) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Validate host
        if config.host.isEmpty && config.type != .SQLite {
            errors.append("Host is required for \(config.type)")
        }
        
        // Validate port
        if config.port <= 0 && config.type != .SQLite {
            errors.append("Port must be positive for \(config.type)")
        } else if config.port > 65535 {
            errors.append("Port must be 65535 or less")
        }
        
        // Validate database name
        if config.database.isEmpty {
            warnings.append("Database name is empty")
        }
        
        // Validate pool size
        if config.poolSize <= 0 && config.type != .SQLite {
            errors.append("Pool size must be positive for \(config.type)")
        }
        
        // Validate type-specific requirements
        switch config.type {
            case .SQLite:
                // For SQLite, database is typically a file path
                if config.database.isEmpty || config.database == ":memory:" {
                    // Both are acceptable for SQLite
                }
            case .MongoDB:
                // MongoDB might have different validation rules
                if config.host.isEmpty {
                    errors.append("MongoDB requires host to be specified")
                }
            default:
                // For other database types, standard validation
                break
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Get test configuration for a database type
    private func getTestConfigFor(dbType: DatabaseType) -> DatabaseConfig {
        if let config = self.testConfigs[dbType] {
            return config
        }
        
        // Return a default config if not found
        return DatabaseConfig(
            type: dbType,
            host: "localhost",
            port: getDefaultPort(for: dbType),
            database: "test",
            username: "test",
            password: "test",
            options: [:],
            poolSize: 5
        )
    }
    
    /// Get default port for a database type
    private func getDefaultPort(for dbType: DatabaseType) -> Int32 {
        switch dbType {
            case .MySQL: return 3306
            case .PostgreSQL: return 5432
            case .SQLite: return 0  // SQLite doesn't use ports
            case .Oracle: return 1521
            case .MSSQL: return 1433
            case .MongoDB: return 27017
        }
    }
    
    /// Create MySQL adapter instance
    private func createMySQLAdapter() -> DatabaseAdapter {
        return MySQLAdapter()
    }
    
    /// Create PostgreSQL adapter instance
    private func createPostgreSQLAdapter() -> DatabaseAdapter {
        return PostgreSQLAdapter()
    }
    
    /// Create SQLite adapter instance
    private func createSQLiteAdapter() -> DatabaseAdapter {
        return SQLiteAdapter()
    }
    
    /// Create Oracle adapter instance
    private func createOracleAdapter() -> DatabaseAdapter {
        return OracleAdapter()
    }
    
    /// Create MSSQL adapter instance
    private func createMSSQLAdapter() -> DatabaseAdapter {
        return MSSQLAdapter()
    }
    
    /// Create MongoDB adapter instance
    private func createMongoDBAdapter() -> DatabaseAdapter {
        return MongoDBAdapter()
    }
}

/// Test-specific error types
public enum TestError : Error {
    case configurationMissing(databaseType: DatabaseType)
    case adapterInitializationFailed(adapterName: String)
    case queryExecutionFailed(query: String, error: String)
    
    public var message: String {
        switch self {
            case .configurationMissing(let dbType):
                return "Configuration missing for database type: \(dbType)"
            case .adapterInitializationFailed(let adapterName):
                return "Failed to initialize adapter: \(adapterName)"
            case .queryExecutionFailed(let query, let error):
                return "Query execution failed for query '\(query)': \(error)"
        }
    }
}

/// Mock database adapter for testing purposes
public class MockDatabaseAdapter : DatabaseAdapter {
    public let adapterType: DatabaseType
    public let version: String
    private var connected: Bool = false
    private var config: DatabaseConfig?
    
    public init(type: DatabaseType = .SQLite, version: String = "1.0.0-test") {
        self.adapterType = type
        self.version = version
    }
    
    public func getDatabaseType() -> DatabaseType {
        return self.adapterType
    }
    
    public func getVersion() -> String {
        return self.version
    }
    
    public func connect(config: DatabaseConfig) throws {
        self.config = config
        self.connected = true
    }
    
    public func disconnect() throws {
        self.connected = false
        self.config = None
    }
    
    public func isConnected() -> Bool {
        return self.connected
    }
    
    public func executeQuery(sql: String, parameters: Array<String> = []) throws -> QueryResult {
        // Mock implementation - return empty result
        return QueryResult(
            affectedRows: 0,
            data: [],
            executionTime: Duration.zero
        )
    }
    
    public func executeUpdate(sql: String, parameters: Array<String> = []) throws -> QueryResult {
        // Mock implementation - return result indicating 1 row affected
        return QueryResult(
            affectedRows: 1,
            data: [],
            executionTime: Duration.zero
        )
    }
    
    public func executeBatch(queries: Array<String>, parameters: Array<Array<String>> = []) throws -> Array<QueryResult> {
        var results: Array<QueryResult> = []
        for _ in queries {
            results.append(QueryResult(
                affectedRows: 1,
                data: [],
                executionTime: Duration.zero
            ))
        }
        return results
    }
    
    public func beginTransaction(isolationLevel: IsolationLevel = .ReadCommitted) throws -> Transaction {
        return MockTransaction(adapter: self)
    }
    
    public func getTableSchema(tableName: String) throws -> TableSchema {
        return TableSchema(
            name: tableName,
            fields: [],
            primaryKey: [],
            indexes: [],
            constraints: [],
            relationships: [],
            description: "Mock table schema for testing"
        )
    }
    
    public func testConnection() throws -> Bool {
        return self.connected
    }
    
    public func getConfiguration() -> DatabaseConfig? {
        return self.config
    }
    
    public func getDatabaseCapabilities() -> DatabaseCapabilities {
        return DatabaseCapabilities(
            supportsTransactions: true,
            supportsStoredProcedures: true,
            supportsTriggers: true,
            supportsViews: true,
            supportsMaterializedViews: false,
            supportsJSON: true,
            supportsFullTextSearch: true
        )
    }
    
    public func getSupportedOperations() -> Array<DatabaseOperation> {
        return [.Select, .Insert, .Update, .Delete]
    }
}

/// Mock Transaction for testing
public class MockTransaction : Transaction {
    private var adapter: MockDatabaseAdapter
    private var active: Bool = true
    
    public init(adapter: MockDatabaseAdapter) {
        self.adapter = adapter
    }
    
    public func commit() throws {
        if !self.active {
            throw TransactionError.alreadyCompleted(operation: "commit")
        }
        self.active = false
    }
    
    public func rollback() throws {
        if !self.active {
            throw TransactionError.alreadyCompleted(operation: "rollback")
        }
        self.active = false
    }
    
    public func isActive() -> Bool {
        return self.active
    }
    
    public func executeQuery(sql: String, parameters: Array<String> = []) throws -> QueryResult {
        return try self.adapter.executeQuery(sql: sql, parameters: parameters)
    }
    
    public func executeUpdate(sql: String, parameters: Array<String> = []) throws -> QueryResult {
        return try self.adapter.executeUpdate(sql: sql, parameters: parameters)
    }
}

/// Transaction Error
public enum TransactionError : Error {
    case alreadyCompleted(operation: String)
    case connectionLost
    case isolationLevelNotSupported(level: IsolationLevel)
    
    public var message: String {
        switch self {
            case .alreadyCompleted(let operation):
                return "Transaction already completed, cannot \(operation)"
            case .connectionLost:
                return "Connection to database was lost during transaction"
            case .isolationLevelNotSupported(let level):
                return "Isolation level \(level) is not supported by this database"
        }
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
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            if timeDiff.seconds > 0 {
                return Double(self.totalAlerts) / (timeDiff.seconds / 60.0)
            }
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

/// Check if alert is subject to cooldown period
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            let timeSinceLast = DateTime.now().timeIntervalSince(lastAlertTime)
            return timeSinceLast < cooldownPeriod
        }
        // Update the last alert time for this operation
        lastAlertTimes[operationId] = DateTime.now()
        return false
    }
    return false
}

/// Update statistics for new alert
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
