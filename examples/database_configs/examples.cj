/*
 * UMI-ORM - Database Configuration Examples
 *
 * Examples demonstrating how to configure different database types for UMI-ORM
 */

package umi.orm.examples.database_configs

import std.collections.*
import std.string.*
import std.convert.*
import umi.orm.core.database.*
import umi.orm.core.schema.*

/// Database Configuration Examples
/// Shows how to configure UMI-ORM for different database systems
public class DatabaseConfigExamples {
    /// MySQL Configuration Example
    public static func getMySQLConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.MySQL,
            host: "localhost",
            port: 3306,
            database: "umi_orm_example",
            username: "umi_user",
            password: "umi_password",
            options: [
                "charset": "utf8mb4",
                "collation": "utf8mb4_unicode_ci",
                "connectTimeout": "10000",  // 10 seconds
                "socketTimeout": "30000",   // 30 seconds
                "useSSL": "true",
                "allowPublicKeyRetrieval": "true"
            ],
            poolSize: 10,
            timeout: Duration.seconds(30),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500)
        )
    }
    
    /// PostgreSQL Configuration Example
    public static func getPostgreSQLConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.PostgreSQL,
            host: "localhost",
            port: 5432,
            database: "umi_orm_example",
            username: "umi_user",
            password: "umi_password",
            options: [
                "sslmode": "require",
                "application_name": "UMI-ORM Application",
                "connect_timeout": "10",
                "keepalives_idle": "600",
                "tcp_keepalives_interval": "30",
                "tcp_keepalives_count": "3"
            ],
            poolSize: 10,
            timeout: Duration.seconds(30),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500)
        )
    }
    
    /// SQLite Configuration Example
    public static func getSQLiteConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.SQLite,
            host: "",  // SQLite is file-based
            port: 0,
            database: "./umi_orm_example.db",  // File path
            username: "",
            password: "",
            options: [
                "foreign_keys": "on",
                "journal_mode": "wal",
                "synchronous": "normal",
                "cache_size": "2000",
                "busy_timeout": "30000"  // 30 seconds
            ],
            poolSize: 1,  // Typically use just 1 connection for SQLite
            timeout: Duration.seconds(10),
            maxRetries: 1,
            retryDelay: Duration.milliseconds(100)
        )
    }
    
    /// Oracle Configuration Example
    public static func getOracleConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.Oracle,
            host: "localhost",
            port: 1521,
            database: "XEPDB1",  // Oracle service name or SID
            username: "umi_user",
            password: "umi_password",
            options: [
                "driverType": "thin",
                "internal_logon": "sysdba",  // if needed
                "oracle.net.encryption_client": "REQUIRED",
                "oracle.jdbc.trace": "false",
                "oracle.net.ssl_cipher_suites_client": "TLS_RSA_WITH_AES_128_CBC_SHA,TLS_RSA_WITH_AES_256_CBC_SHA"
            ],
            poolSize: 5,
            timeout: Duration.seconds(60),
            maxRetries: 3,
            retryDelay: Duration.seconds(1)
        )
    }
    
    /// Microsoft SQL Server Configuration Example
    public static func getMSSQLConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.MSSQL,
            host: "localhost",
            port: 1433,
            database: "UMI_ORM_Example",
            username: "umi_user",
            password: "umi_password",
            options: [
                "encrypt": "true",
                "trustServerCertificate": "false",
                "loginTimeout": "30",
                "queryTimeout": "120",
                "multiSubnetFailover": "true",
                "applicationName": "UMI-ORM Application"
            ],
            poolSize: 8,
            timeout: Duration.seconds(45),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500)
        )
    }
    
    /// MongoDB Configuration Example
    public static func getMongoDBConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.MongoDB,
            host: "localhost",
            port: 27017,
            database: "umi_orm_example",
            username: "umi_user",
            password: "umi_password",
            options: [
                "connectTimeoutMS": "30000",
                "socketTimeoutMS": "30000",
                "serverSelectionTimeoutMS": "30000",
                "maxPoolSize": "10",
                "minPoolSize": "5",
                "maxIdleTimeMS": "300000",
                "appName": "UMI-ORM Application",
                "retryWrites": "true",
                "retryReads": "true"
            ],
            poolSize: 10,
            timeout: Duration.seconds(30),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500)
        )
    }
    
    /// Configuration with custom connection options
    public static func getCustomConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.PostgreSQL,
            host: "cluster.example.com",
            port: 5432,
            database: "umi_orm_prod",
            username: "app_user",
            password: "secure_password",
            options: [
                "sslmode": "verify-full",
                "sslcert": "/path/to/client-cert.pem",
                "sslkey": "/path/to/client-key.pem",
                "sslrootcert": "/path/to/ca-cert.pem",
                "statement_timeout": "30000",
                "idle_in_transaction_session_timeout": "30000",
                "tcp_user_timeout": "60000"
            ],
            poolSize: 20,
            timeout: Duration.seconds(60),
            maxRetries: 5,
            retryDelay: Duration.seconds(2),
            sslEnabled: true,
            sslOptions: [
                "certificatePath": "/path/to/certificate",
                "keyPath": "/path/to/key",
                "caPath": "/path/to/ca"
            ]
        )
    }
    
    /// Test configuration (with in-memory database)
    public static func getTestConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.SQLite,
            host: "",
            port: 0,
            database: ":memory:",  // In-memory database for testing
            username: "",
            password: "",
            options: [
                "foreign_keys": "on",
                "journal_mode": "memory",
                "synchronous": "off"  // Faster for tests
            ],
            poolSize: 1,  // Single connection for tests
            timeout: Duration.seconds(5),
            maxRetries: 1,
            retryDelay: Duration.milliseconds(100)
        )
    }
    
    /// Development configuration example
    public static func getDevelopmentConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.PostgreSQL,
            host: "dev.db.company.com",
            port: 5432,
            database: "umi_orm_dev",
            username: "dev_user",
            password: "dev_password",
            options: [
                "application_name": "UMI-ORM Dev Environment",
                "statement_timeout": "60000",
                "idle_in_transaction_session_timeout": "60000",
                "log_statement_stats": "true",
                "log_min_duration_statement": "1000"
            ],
            poolSize: 5,
            timeout: Duration.seconds(30),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500),
            enableDebugging: true
        )
    }
    
    /// Production configuration example
    public static func getProductionConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.PostgreSQL,
            host: "prod-cluster.internal",
            port: 5432,
            database: "umi_orm_prod",
            username: "umi_app",
            password: "",  // In production, set via environment variable
            options: [
                "application_name": "UMI-ORM Production",
                "statement_timeout": "30000",
                "idle_in_transaction_session_timeout": "30000",
                "log_statement_stats": "false",
                "log_min_duration_statement": "5000",
                "max_connections": "100",
                "shared_buffers": "25%",
                "effective_cache_size": "50%"
            ],
            poolSize: 15,
            timeout: Duration.seconds(15),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(1000),
            sslEnabled: true
        )
    }
    
    /// Multi-database configuration example
    public static func getMultiDatabaseConfig() -> HashMap<String, DatabaseConfig> {
        var configs: HashMap<String, DatabaseConfig> = HashMap<String, DatabaseConfig>()
        
        configs["primary"] = getPostgreSQLConfig()
        configs["analytics"] = getMySQLConfig()
        configs["cache"] = getRedisConfig()  // If Redis adapter existed
        configs["archive"] = getMongoDBConfig()
        
        return configs
    }
    
    /// Configuration with connection pooling settings
    public static func getPooledConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.PostgreSQL,
            host: "high-perf.db.example.com",
            port: 5432,
            database: "umi_orm_hiperf",
            username: "hiperf_user",
            password: "hiperf_password",
            options: [
                "application_name": "UMI-ORM High Performance",
                "max_prepared_transactions": "100",
                "max_connections": "200",
                "shared_buffers": "25%",
                "work_mem": "10MB",
                "effective_cache_size": "50%"
            ],
            poolSize: 50,  // Large pool for high performance
            timeout: Duration.seconds(10),
            maxRetries: 2,
            retryDelay: Duration.milliseconds(250),
            sslEnabled: true
        )
    }
    
    /// Get Redis config (hypothetical, as not in original types)
    private static func getRedisConfig() -> DatabaseConfig {
        return DatabaseConfig(
            type: DatabaseType.Custom("Redis"),
            host: "cache.example.com",
            port: 6379,
            database: "0",
            username: "",
            password: "redis_password",
            options: [
                "connect_timeout": "2000",
                "socket_timeout": "2000",
                "max_attempts": "3",
                "retry_delay": "100"
            ],
            poolSize: 20,
            timeout: Duration.seconds(2),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(100)
        )
    }
}

/// Configuration Validation Utilities
public class ConfigValidationUtils {
    /// Validate database configuration
    public static func validateConfig(config: DatabaseConfig) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        
        // Validate host for non-SQLite databases
        if config.type != .SQLite && config.host.isEmpty {
            errors.append("Host is required for \(config.type) database")
        }
        
        // Validate port
        if config.type != .SQLite && (config.port <= 0 || config.port > 65535) {
            errors.append("Port must be between 1 and 65535 for \(config.type) database")
        }
        
        // Validate database name for non-SQLite
        if config.type != .SQLite && config.database.isEmpty {
            errors.append("Database name is required for \(config.type)")
        }
        
        // Validate SQLite database path
        if config.type == .SQLite && config.database.isEmpty {
            errors.append("Database path/file is required for SQLite")
        }
        
        // Validate pool size
        if config.poolSize <= 0 {
            errors.append("Pool size must be positive")
        }
        
        if config.type == .SQLite && config.poolSize > 5 {
            warnings.append("SQLite typically performs better with smaller connection pools (recommend 1-3)")
        }
        
        // Validate timeout
        if config.timeout.milliseconds <= 0 {
            errors.append("Timeout must be positive")
        }
        
        if config.type != .SQLite && config.timeout.milliseconds < 1000 {
            warnings.append("Timeout may be too short for network databases (recommended: 5000ms+)")
        }
        
        // Validate retries
        if config.maxRetries < 0 {
            errors.append("Max retries cannot be negative")
        }
        
        if config.maxRetries > 10 {
            warnings.append("High retry count (>10) may cause long delays on connection issues")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings
        )
    }
    
    /// Secure credential handling
    public static func sanitizeConfigForLogging(config: DatabaseConfig) -> DatabaseConfig {
        return DatabaseConfig(
            type: config.type,
            host: config.host,
            port: config.port,
            database: config.database,
            username: config.username,
            password: "***HIDDEN***",  // Hide password in logs
            options: config.options,
            poolSize: config.poolSize,
            timeout: config.timeout,
            maxRetries: config.maxRetries,
            retryDelay: config.retryDelay
        )
    }
    
    /// Load config from environment variables
    public static func loadConfigFromEnv(prefix: String = "UMI_DB_") -> DatabaseConfig? {
        let dbTypeStr = System.getenv("\(prefix)TYPE") ?? ""
        let host = System.getenv("\(prefix)HOST") ?? "localhost"
        let portStr = System.getenv("\(prefix)PORT") ?? ""
        let database = System.getenv("\(prefix)NAME") ?? ""
        let username = System.getenv("\(prefix)USER") ?? ""
        let password = System.getenv("\(prefix)PASSWORD") ?? ""
        let poolSizeStr = System.getenv("\(prefix)POOL_SIZE") ?? ""
        
        guard let dbType = self.parseDatabaseType(typeStr: dbTypeStr) else {
            return None
        }
        
        let port = Int32(portStr) ?? self.getDefaultPort(for: dbType)
        let poolSize = Int32(poolSizeStr) ?? 5
        
        return DatabaseConfig(
            type: dbType,
            host: host,
            port: port,
            database: database,
            username: username,
            password: password,
            options: self.getEnvOptions(prefix: prefix),
            poolSize: poolSize,
            timeout: Duration.seconds(30),
            maxRetries: 3,
            retryDelay: Duration.milliseconds(500)
        )
    }
    
    /// Parse database type from string
    private static func parseDatabaseType(typeStr: String) -> DatabaseType? {
        switch typeStr.lowercased() {
            case "mysql": return .MySQL
            case "postgresql", "postgres": return .PostgreSQL
            case "sqlite": return .SQLite
            case "oracle": return .Oracle
            case "mssql", "sqlserver": return .MSSQL
            case "mongodb", "mongo": return .MongoDB
            default: return None
        }
    }
    
    /// Get default port for database type
    private static func getDefaultPort(for type: DatabaseType) -> Int32 {
        switch type {
            case .MySQL: return 3306
            case .PostgreSQL: return 5432
            case .SQLite: return 0
            case .Oracle: return 1521
            case .MSSQL: return 1433
            case .MongoDB: return 27017
        }
    }
    
    /// Get options from environment variables
    private static func getEnvOptions(prefix: String) -> HashMap<String, String> {
        var options: HashMap<String, String> = HashMap<String, String>()
        
        // Common environment-based options
        if let charset = System.getenv("\(prefix)CHARSET") {
            options["charset"] = charset
        }
        
        if let sslMode = System.getenv("\(prefix)SSL_MODE") {
            options["sslmode"] = sslMode
        }
        
        if let timeout = System.getenv("\(prefix)SOCKET_TIMEOUT") {
            options["socket_timeout"] = timeout
        }
        
        return options
    }
}

/// Example usage of configuration
public class ConfigExampleUsage {
    /// Example: Initialize ORM with PostgreSQL config
    public static func usePostgreSQLConfig() throws {
        let config = DatabaseConfigExamples.getPostgreSQLConfig()
        let validator = ConfigValidationUtils.validateConfig(config: config)
        
        if !validator.isValid {
            print("Configuration errors: \(validator.errors.joined(separator: ", "))")
            return
        }
        
        // Initialize the ORM with the configuration
        let ormClient = try ORMClient(config: config)
        print("‚ú?PostgreSQL configuration loaded and validated")
        
        // Test the connection
        let connected = try ormClient.testConnection()
        print("‚ú?Connection test result: \(connected ? 'SUCCESS' : 'FAILED')")
    }
    
    /// Example: Initialize ORM with multi-database setup
    public static func useMultiDatabaseConfig() throws {
        let configs = DatabaseConfigExamples.getMultiDatabaseConfig()
        
        // Initialize clients for each database
        var clients: HashMap<String, ORMClient> = HashMap<String, ORMClient>()
        
        for (dbName, config) in configs {
            let client = try ORMClient(config: config)
            clients[dbName] = client
            print("‚ú?Initialized \(dbName) database client")
        }
        
        // Use specific clients for operations
        if let primaryClient = clients["primary"] {
            // Perform operations on primary database
        }
        
        if let analyticsClient = clients["analytics"] {
            // Perform analytics operations
        }
        
        if let archiveClient = clients["archive"] {
            // Perform archive operations
        }
        
        // Close all connections when done
        for (_, client) in clients {
            try? client.close()
        }
        
        print("‚ú?Multi-database setup completed")
    }
    
    /// Example: Load configuration from environment
    public static func useEnvironmentConfig() throws {
        if let config = ConfigValidationUtils.loadConfigFromEnv() {
            let sanitizedConfig = ConfigValidationUtils.sanitizeConfigForLogging(config: config)
            print("‚ú?Configuration loaded from environment: \(sanitizedConfig)")
            
            // Validate the loaded config
            let validation = ConfigValidationUtils.validateConfig(config: config)
            if !validation.isValid {
                throw ConfigValidationError(errors: validation.errors)
            }
        } else {
            print("‚ö†Ô∏è  No environment configuration found, using default")
            // Fall back to default configuration
        }
    }
    
    /// Example: Use configuration with custom options
    public static func useCustomOptionsConfig() throws {
        var customConfig = DatabaseConfigExamples.getPostgreSQLConfig()
        
        // Add custom options for specific use case
        customConfig.options["application_name"] = "Custom Analytics App"
        customConfig.options["statement_timeout"] = "60000"  // 60 seconds for analytics queries
        customConfig.options["log_min_duration_statement"] = "500"  // Log slow queries
        
        // Increase pool size for analytics workload
        customConfig.poolSize = 20
        
        // Initialize client with custom config
        let client = try ORMClient(config: customConfig)
        print("‚ú?Custom configuration applied successfully")
    }
}

/// Configuration validation error
public enum ConfigValidationError : Error {
    case invalidConfiguration(errors: Array<String>)
    
    public var message: String {
        switch self {
            case .invalidConfiguration(let errors):
                return "Invalid configuration: \(errors.joined(separator: ", "))"
        }
    }
}

/// Configuration utility extensions
public extension DatabaseConfig {
    /// Check if SSL is enabled
    func isSSLEnabled() -> Bool {
        return self.sslEnabled || 
               self.options.containsKey("ssl") || 
               self.options.containsKey("sslmode") || 
               self.options.containsKey("encrypt")
    }
    
    /// Get connection string representation
    func getConnectionString() -> String {
        switch self.type {
            case .MySQL:
                return "jdbc:mysql://\(self.host):\(self.port)/\(self.database)"
            case .PostgreSQL:
                return "jdbc:postgresql://\(self.host):\(self.port)/\(self.database)"
            case .SQLite:
                return "jdbc:sqlite:\(self.database)"
            case .Oracle:
                return "jdbc:oracle:thin:@\(self.host):\(self.port):\(self.database)"
            case .MSSQL:
                return "jdbc:sqlserver://\(self.host):\(self.port);database=\(self.database)"
            case .MongoDB:
                return "mongodb://\(self.username):\(self.password)@\(self.host):\(self.port)/\(self.database)"
            case .Custom(_):
                return "custom://\(self.host):\(self.port)/\(self.database)"
        }
    }
    
    /// Clone configuration with modified properties
    func copy(
        type: DatabaseType? = None,
        host: String? = None,
        port: Int32? = None,
        database: String? = None,
        username: String? = None,
        password: String? = None,
        options: HashMap<String, String>? = None,
        poolSize: Int32? = None,
        timeout: Duration? = None,
        maxRetries: Int32? = None,
        retryDelay: Duration? = None
    ) -> DatabaseConfig {
        return DatabaseConfig(
            type: type ?? self.type,
            host: host ?? self.host,
            port: port ?? self.port,
            database: database ?? self.database,
            username: username ?? self.username,
            password: password ?? self.password,
            options: options ?? self.options,
            poolSize: poolSize ?? self.poolSize,
            timeout: timeout ?? self.timeout,
            maxRetries: maxRetries ?? self.maxRetries,
            retryDelay: retryDelay ?? self.retryDelay
        )
    }
}

/// Documentation for alert statistics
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
    
    public func getAverageResolutionTime() -> Duration? {
        // In a real implementation, this would calculate based on resolved alert timestamps
        return None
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

/// Check if alert should be subject to cooldown period
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            let timeSinceLast = DateTime.now().timeIntervalSince(lastTime)
            return timeSinceLast < cooldown
        }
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
