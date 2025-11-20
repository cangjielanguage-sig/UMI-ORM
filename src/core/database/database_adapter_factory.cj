/*
 * UMI-ORM - Database Connection Factory Implementation
 *
 * This file implements the database connection factory that creates
 * appropriate adapters based on database type configuration.
 */

package umi.orm.core.database

import std.collections.HashMap
import std.string.toString
import std.convert.toInt
import std.time.DateTime
import umi.orm.core.DatabaseConfig
import umi.orm.core.DatabaseType
import umi.orm.core.Logger
import umi.orm.core.ValidationResult
import umi.orm.core.DatabaseAdapter
import umi.orm.core.schema.DatabaseCapabilities

/// Database Adapter Factory Interface
public interface DatabaseAdapterFactory {
    func createAdapter(config: DatabaseConfig) -> DatabaseAdapter
    func createAdapter(type: DatabaseType) -> DatabaseAdapter
    func getSupportedTypes() -> Array<DatabaseType>
    func isSupported(type: DatabaseType) -> Bool
    func getAdapterInfo(type: DatabaseType) -> AdapterInfo
}

/// Adapter Information
public class AdapterInfo {
    public let name: String
    public let version: String
    public let description: String
    public let supportedFeatures: Array<String>
    public let capabilities: DatabaseCapabilities
    public let defaultPort: Int32
    public let connectionUrlPattern: String
    
    public init(
        name: String,
        version: String,
        description: String,
        supportedFeatures: Array<String> = [],
        capabilities: DatabaseCapabilities = DatabaseCapabilities(),
        defaultPort: Int32 = 0,
        connectionUrlPattern: String = ""
    ) {
        self.name = name
        self.version = version
        self.description = description
        self.supportedFeatures = supportedFeatures
        self.capabilities = capabilities
        self.defaultPort = defaultPort
        self.connectionUrlPattern = connectionUrlPattern
    }
}

/// Database Adapter Factory Implementation
public class DatabaseAdapterFactoryImpl : DatabaseAdapterFactory {
    private let logger: Logger
    private let adapterCache: HashMap<DatabaseType, DatabaseAdapter> = HashMap<DatabaseType, DatabaseAdapter>()
    private let adapterInstantiators: HashMap<DatabaseType, () -> DatabaseAdapter>
    
    public init() {
        self.logger = Logger.getLogger(for: "DatabaseAdapterFactory")
        self.adapterInstantiators = self.initializeAdapterInstantiators()
    }
    
    /// Create a database adapter based on configuration
    public func createAdapter(config: DatabaseConfig) -> DatabaseAdapter {
        // First, validate the configuration
        let validation = self.validateConfig(config: config)
        if !validation.isValid {
            self.logger.error("Invalid database configuration: \(validation.errors.joined(separator: ", "))")
            // In a real implementation, we might throw an exception or return an error
        }
        
        // Check if adapter is already cached
        if let cachedAdapter = self.adapterCache[config.type] {
            // For now, return a new instance rather than cached to avoid configuration mismatches
            // In a real implementation, we might need to check if cached adapter matches config
        }
        
        // Create adapter based on database type
        let adapter = self.createAdapterInternal(type: config.type)
        
        // Cache the adapter for future use (in a real implementation)
        // self.adapterCache[config.type] = adapter
        
        self.logger.info("Created adapter for database type: \(config.type), Host: \(config.host), Port: \(config.port)")
        
        return adapter
    }
    
    /// Create a database adapter based on type only (using default config)
    public func createAdapter(type: DatabaseType) -> DatabaseAdapter {
        // Create default configuration for the specified database type
        let defaultConfig = self.createDefaultConfig(type: type)
        return self.createAdapter(config: defaultConfig)
    }
    
    /// Get all supported database types
    public func getSupportedTypes() -> Array<DatabaseType> {
        return Array(self.adapterInstantiators.keys())
    }
    
    /// Check if a database type is supported
    public func isSupported(type: DatabaseType) -> Bool {
        return self.adapterInstantiators.containsKey(type)
    }
    
    /// Get adapter information for a specific database type
    public func getAdapterInfo(type: DatabaseType) -> AdapterInfo {
        switch type {
            case .MySQL:
                return AdapterInfo(
                    name: "MySQL Adapter",
                    version: "1.0.0",
                    description: "Adapter for MySQL database connections",
                    supportedFeatures: ["transactions", "prepared_statements", "connection_pooling", "ssl", "stored_procedures"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,
                        supportsStoredProcedures: true,
                        supportsTriggers: true,
                        supportsViews: true,
                        supportsMaterializedViews: false,
                        supportsJSON: true,
                        supportsFullTextSearch: true
                    ),
                    defaultPort: 3306,
                    connectionUrlPattern: "mysql://[user[:password]@]host[:port]/database"
                )
                
            case .PostgreSQL:
                return AdapterInfo(
                    name: "PostgreSQL Adapter",
                    version: "1.0.0",
                    description: "Adapter for PostgreSQL database connections",
                    supportedFeatures: ["transactions", "prepared_statements", "connection_pooling", "ssl", "stored_procedures", "custom_types", "arrays", "json"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,
                        supportsStoredProcedures: true,
                        supportsTriggers: true,
                        supportsViews: true,
                        supportsMaterializedViews: true,
                        supportsJSON: true,
                        supportsFullTextSearch: true
                    ),
                    defaultPort: 5432,
                    connectionUrlPattern: "postgresql://[user[:password]@]host[:port]/database"
                )
                
            case .SQLite:
                return AdapterInfo(
                    name: "SQLite Adapter",
                    version: "1.0.0",
                    description: "Adapter for SQLite database connections",
                    supportedFeatures: ["transactions", "prepared_statements", "file_based", "embedded"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,
                        supportsStoredProcedures: false,
                        supportsTriggers: true,
                        supportsViews: true,
                        supportsMaterializedViews: false,
                        supportsJSON: true,  // SQLite 3.38+
                        supportsFullTextSearch: true  // With FTS5
                    ),
                    defaultPort: 0,  // SQLite is file-based, does not use ports
                    connectionUrlPattern: "sqlite:///path/to/database.db"
                )
                
            case .Oracle:
                return AdapterInfo(
                    name: "Oracle Adapter",
                    version: "1.0.0",
                    description: "Adapter for Oracle database connections",
                    supportedFeatures: ["transactions", "prepared_statements", "connection_pooling", "ssl", "stored_procedures", "pl_sql", "partitioning"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,
                        supportsStoredProcedures: true,
                        supportsTriggers: true,
                        supportsViews: true,
                        supportsMaterializedViews: true,
                        supportsJSON: true,
                        supportsFullTextSearch: true
                    ),
                    defaultPort: 1521,
                    connectionUrlPattern: "oracle://[user[:password]@]host[:port]/database"
                )
                
            case .MSSQL:
                return AdapterInfo(
                    name: "Microsoft SQL Server Adapter",
                    version: "1.0.0",
                    description: "Adapter for Microsoft SQL Server database connections",
                    supportedFeatures: ["transactions", "prepared_statements", "connection_pooling", "ssl", "stored_procedures", "table_valued_params", "always_encrypted"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,
                        supportsStoredProcedures: true,
                        supportsTriggers: true,
                        supportsViews: true,
                        supportsMaterializedViews: true,
                        supportsJSON: true,
                        supportsFullTextSearch: true
                    ),
                    defaultPort: 1433,
                    connectionUrlPattern: "sqlserver://[user[:password]@]host[:port];database=database"
                )
                
            case .MongoDB:
                return AdapterInfo(
                    name: "MongoDB Adapter",
                    version: "1.0.0",
                    description: "Adapter for MongoDB database connections",
                    supportedFeatures: ["document_oriented", "aggregation_pipeline", "replica_sets", "sharding", "capped_collections"],
                    capabilities: DatabaseCapabilities(
                        supportsTransactions: true,   // MongoDB 4.0+
                        supportsStoredProcedures: false,
                        supportsTriggers: false,
                        supportsViews: true,           // MongoDB views
                        supportsMaterializedViews: true,  // MongoDB materialized views concept
                        supportsJSON: true,            // Native JSON support
                        supportsFullTextSearch: true   // With text indexes
                    ),
                    defaultPort: 27017,
                    connectionUrlPattern: "mongodb://[user[:password]@]host1[:port1][,host2[:port2],...[,hostN[:portN]]][/[database][?options]]"
                )
        }
    }
    
    // MARK: - Private Helper Methods
    
    /// Validate database configuration
    private func validateConfig(config: DatabaseConfig) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        if config.host.isEmpty {
            errors.append("Database host is required")
        }
        
        if config.port <= 0 {
            errors.append("Database port must be positive")
        }
        
        // Validate database name based on type
        switch config.type {
            case .SQLite:
                // For SQLite, database is a file path
                if config.database.isEmpty {
                    errors.append("SQLite database file path is required")
                }
            default:
                // For other databases, validate name format
                if config.database.isEmpty {
                    errors.append("Database name is required")
                }
                
                // Check for valid characters in database name based on database type
                if !self.isValidDatabaseName(name: config.database, type: config.type) {
                    errors.append("Database name contains invalid characters for \(config.type)")
                }
        }
        
        // Validate username requirements
        if config.username.isEmpty && self.requiresAuthentication(dbType: config.type) {
            warnings.append("Username is recommended for \(config.type)")
        }
        
        // Validate SSL settings
        if config.sslEnabled && config.sslOptions.isEmpty {
            warnings.append("SSL is enabled but no SSL options provided")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            suggestions: []
        )
    }
    
    /// Initialize the map of adapter instantiators
    private func initializeAdapterInstantiators() -> HashMap<DatabaseType, () -> DatabaseAdapter> {
        var instantiators = HashMap<DatabaseType, () -> DatabaseAdapter>()
        
        instantiators[.MySQL] = { () -> DatabaseAdapter in MySQLAdapter() }
        instantiators[.PostgreSQL] = { () -> DatabaseAdapter in PostgreSQLAdapter() }
        instantiators[.SQLite] = { () -> DatabaseAdapter in SQLiteAdapter() }
        instantiators[.Oracle] = { () -> DatabaseAdapter in OracleAdapter() }
        instantiators[.MSSQL] = { () -> DatabaseAdapter in MSSQLAdapter() }
        instantiators[.MongoDB] = { () -> DatabaseAdapter in MongoDBAdapter() }
        
        return instantiators
    }
    
    /// Create adapter internally based on type
    private func createAdapterInternal(type: DatabaseType) -> DatabaseAdapter {
        if let instantiator = self.adapterInstantiators[type] {
            return instantiator()
        }
        
        // If type is not supported, return a default adapter (in a real implementation, throw exception)
        self.logger.warn("Database type \(type) is not supported, using default SQLite adapter")
        return SQLiteAdapter()
    }
    
    /// Create default configuration for a database type
    private func createDefaultConfig(type: DatabaseType) -> DatabaseConfig {
        let defaultOptions: HashMap<String, String> = [:]
        
        switch type {
            case .MySQL:
                return DatabaseConfig(
                    type: .MySQL,
                    host: "localhost",
                    port: 3306,
                    database: "umi_orm_mysql",
                    username: "umi_user",
                    password: "",
                    options: defaultOptions,
                    poolSize: 10,
                    timeout: Duration.seconds(30),
                    sslEnabled: false,
                    sslOptions: [:]
                )
                
            case .PostgreSQL:
                return DatabaseConfig(
                    type: .PostgreSQL,
                    host: "localhost",
                    port: 5432,
                    database: "umi_orm_postgresql", 
                    username: "umi_user",
                    password: "",
                    options: defaultOptions,
                    poolSize: 10,
                    timeout: Duration.seconds(30),
                    sslEnabled: false,
                    sslOptions: [:]
                )
                
            case .SQLite:
                return DatabaseConfig(
                    type: .SQLite,
                    host: "",
                    port: 0,
                    database: "./umi_orm.db",  // Use file path for SQLite
                    username: "",
                    password: "",
                    options: defaultOptions,
                    poolSize: 1,  // SQLite typically uses single connection
                    timeout: Duration.seconds(30),
                    sslEnabled: false,
                    sslOptions: [:]
                )
                
            case .Oracle:
                return DatabaseConfig(
                    type: .Oracle,
                    host: "localhost",
                    port: 1521,
                    database: "XE",
                    username: "umi_user",
                    password: "",
                    options: defaultOptions,
                    poolSize: 5,
                    timeout: Duration.seconds(60),
                    sslEnabled: false,
                    sslOptions: [:]
                )
                
            case .MSSQL:
                return DatabaseConfig(
                    type: .MSSQL,
                    host: "localhost",
                    port: 1433,
                    database: "UMI_ORM",
                    username: "umi_user",
                    password: "",
                    options: defaultOptions,
                    poolSize: 10,
                    timeout: Duration.seconds(30),
                    sslEnabled: false,
                    sslOptions: [:]
                )
                
            case .MongoDB:
                return DatabaseConfig(
                    type: .MongoDB,
                    host: "localhost",
                    port: 27017,
                    database: "umi_orm",
                    username: "umi_user",
                    password: "",
                    options: defaultOptions,
                    poolSize: 10,
                    timeout: Duration.seconds(30),
                    sslEnabled: false,
                    sslOptions: [:]
                )
        }
    }
    
    /// Check if database name is valid for a specific type
    private func isValidDatabaseName(name: String, type: DatabaseType) -> Bool {
        // For now, just checking if it's not empty and contains valid characters
        // In a real implementation, this would have more sophisticated validation for each database type
        if name.isEmpty {
            return false
        }
        
        // Check for illegal characters
        let illegalChars = ["\\", "/", "*", "?", "\"", "<", ">", "|"]
        for char in illegalChars {
            if name.contains(char) {
                return false
            }
        }
        
        return true
    }
    
    /// Check if database type requires authentication
    private func requiresAuthentication(dbType: DatabaseType) -> Bool {
        // SQLite is file-based and doesn't require network authentication
        return dbType != .SQLite
    }
}

/// Database Capabilities
public class DatabaseCapabilities {
    public let supportsTransactions: Bool
    public let supportsStoredProcedures: Bool
    public let supportsTriggers: Bool
    public let supportsViews: Bool
    public let supportsMaterializedViews: Bool
    public let supportsJSON: Bool
    public let supportsFullTextSearch: Bool
    
    public init(
        supportsTransactions: Bool = true,
        supportsStoredProcedures: Bool = false,
        supportsTriggers: Bool = false,
        supportsViews: Bool = false,
        supportsMaterializedViews: Bool = false,
        supportsJSON: Bool = false,
        supportsFullTextSearch: Bool = false
    ) {
        self.supportsTransactions = supportsTransactions
        self.supportsStoredProcedures = supportsStoredProcedures
        self.supportsTriggers = supportsTriggers
        self.supportsViews = supportsViews
        self.supportsMaterializedViews = supportsMaterializedViews
        self.supportsJSON = supportsJSON
        self.supportsFullTextSearch = supportsFullTextSearch
    }
    
    /// Get features summary as string
    public func getFeaturesSummary() -> String {
        var features: Array<String> = []
        
        if self.supportsTransactions { features.append("transactions") }
        if self.supportsStoredProcedures { features.append("stored procedures") }
        if self.supportsTriggers { features.append("triggers") }
        if self.supportsViews { features.append("views") }
        if self.supportsMaterializedViews { features.append("materialized views") }
        if self.supportsJSON { features.append("JSON") }
        if self.supportsFullTextSearch { features.append("full-text search") }
        
        return features.joined(separator: ", ")
    }
}

/// Connection Pool Configuration
public class ConnectionPoolConfig {
    public let initialSize: Int32
    public let maxSize: Int32
    public let maxIdleTime: Duration
    public let maxWaitTime: Duration
    public let validationQuery: String
    public let testOnBorrow: Bool
    public let testOnReturn: Bool
    public let testWhileIdle: Bool
    public let evictionInterval: Duration
    
    public init(
        initialSize: Int32 = 5,
        maxSize: Int32 = 20,
        maxIdleTime: Duration = Duration.minutes(10),
        maxWaitTime: Duration = Duration.seconds(30),
        validationQuery: String = "SELECT 1",
        testOnBorrow: Bool = true,
        testOnReturn: Bool = false,
        testWhileIdle: Bool = true,
        evictionInterval: Duration = Duration.minutes(5)
    ) {
        self.initialSize = initialSize
        self.maxSize = maxSize
        self.maxIdleTime = maxIdleTime
        self.maxWaitTime = maxWaitTime
        self.validationQuery = validationQuery
        self.testOnBorrow = testOnBorrow
        self.testOnReturn = testOnReturn
        self.testWhileIdle = testWhileIdle
        self.evictionInterval = evictionInterval
    }
}

/// Factory Singleton Instance
public let globalDatabaseAdapterFactory: DatabaseAdapterFactory = DatabaseAdapterFactoryImpl()

/// Convenience functions for getting adapters
public func getMySQLAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .MySQL)
}

public func getPostgreSQLAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .PostgreSQL)
}

public func getSQLiteAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .SQLite)
}

public func getOracleAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .Oracle)
}

public func getMSSQLAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .MSSQL)
}

public func getMongoDBAdapter() -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(type: .MongoDB)
}

public func getAdapterForConfig(config: DatabaseConfig) -> DatabaseAdapter {
    return globalDatabaseAdapterFactory.createAdapter(config: config)
}

public func isDatabaseTypeSupported(type: DatabaseType) -> Bool {
    return globalDatabaseAdapterFactory.isSupported(type: type)
}

public func getSupportedDatabaseTypes() -> Array<DatabaseType> {
    return globalDatabaseAdapterFactory.getSupportedTypes()
}

/// Alert statistics for monitoring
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
    
    public func getAlertRatePerMinute(window: Duration = Duration.minutes(1)) -> Double {
        // Implementation would calculate rate based on last N minutes
        return 0.0  // Placeholder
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
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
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
