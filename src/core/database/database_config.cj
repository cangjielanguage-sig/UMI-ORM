/*
 * UMI-ORM - Database Configuration Management
 * 
 * This file implements the DatabaseConfig class for managing database connection
 * settings and configuration for all supported database types.
 */

package umi.database

import std.unittest.TestCase
import std.regex.Regex
import stdx.encoding.json.JsonValue
import stdx.encoding.json.JsonObject
import std.io.File
import std.net.Uri
import std.time.Time
import std.time.Duration
import std.crypto.Hash
import std.crypto.SecureString

/**
 * Database types supported by UMI-ORM
 */
public enum DbType {
    PostgreSQL
    MySQL  
    SQLite
    Oracle
    MSSQL
    MongoDB
}

/**
 * Connection pool configuration
 */
public class ConnectionPoolConfig {
    public let minSize: Int64
    public let maxSize: Int64  
    public let maxIdleTime: Duration
    public let connectionTimeout: Duration
    public let validationTimeout: Duration
    
    public init(
        minSize: Int64 = 2,
        maxSize: Int64 = 10,
        maxIdleTime: Duration = Duration.second * 30,
        connectionTimeout: Duration = Duration.second * 10,
        validationTimeout: Duration = Duration.second * 5
    ) {
        self.minSize = minSize
        self.maxSize = maxSize
        self.maxIdleTime = maxIdleTime
        self.connectionTimeout = connectionTimeout
        self.validationTimeout = validationTimeout
    }
}

/**
 * Security configuration for database connections
 */
public class SecurityConfig {
    public let useSSL: Bool
    public let sslCertPath: String?
    public let sslKeyPath: String?
    public let sslCAPath: String?
    public let verifySSL: Bool
    public let sshTunnel: SSHTunnelConfig?
    
    public init(
        useSSL: Bool = false,
        sslCertPath: String? = None,
        sslKeyPath: String? = None,
        sslCAPath: String? = None,
        verifySSL: Bool = true,
        sshTunnel: SSHTunnelConfig? = None
    ) {
        self.useSSL = useSSL
        self.sslCertPath = sslCertPath
        self.sslKeyPath = sslKeyPath
        self.sslCAPath = sslCAPath
        self.verifySSL = verifySSL
        self.sshTunnel = sshTunnel
    }
}

/**
 * SSH tunnel configuration for secure database access
 */
public class SSHTunnelConfig {
    public let host: String
    public let port: Int32
    public let user: String
    public let password: SecureString?
    public let privateKeyPath: String?
    public let remoteHost: String
    public let remotePort: Int32
    
    public init(
        host: String,
        port: Int32 = 22,
        user: String,
        password: String? = None,
        privateKeyPath: String? = None,
        remoteHost: String,
        remotePort: Int32
    ) {
        self.host = host
        self.port = port
        self.user = user
        self.password = password != None ? SecureString(password!) : None
        self.privateKeyPath = privateKeyPath
        self.remoteHost = remoteHost
        self.remotePort = remotePort
    }
}

/**
 * Database retry and failover configuration
 */
public class RetryConfig {
    public let maxRetries: Int32
    public let retryDelay: Duration
    public let exponentialBackoff: Bool
    public let maxDelay: Duration
    public let failoverEnabled: Bool
    public let failoverConfigs: Array<DatabaseConfig>
    
    public init(
        maxRetries: Int32 = 3,
        retryDelay: Duration = Duration.millisecond * 1000,
        exponentialBackoff: Bool = true,
        maxDelay: Duration = Duration.second * 30,
        failoverEnabled: Bool = false,
        failoverConfigs: Array<DatabaseConfig> = Array<DatabaseConfig>()
    ) {
        self.maxRetries = maxRetries
        self.retryDelay = retryDelay
        self.exponentialBackoff = exponentialBackoff
        self.maxDelay = maxDelay
        self.failoverEnabled = failoverEnabled
        self.failoverConfigs = failoverConfigs
    }
}

/**
 * Performance tuning configuration
 */
public class PerformanceConfig {
    public let batchSize: Int64
    public let fetchSize: Int64
    public let queryTimeout: Duration
    public let cacheEnabled: Bool
    public let cacheSize: Int64
    public let cacheTTL: Duration
    public let preparedStatementCacheSize: Int32
    
    public init(
        batchSize: Int64 = 1000,
        fetchSize: Int64 = 100,
        queryTimeout: Duration = Duration.second * 30,
        cacheEnabled: Bool = true,
        cacheSize: Int64 = 10000,
        cacheTTL: Duration = Duration.minute * 5,
        preparedStatementCacheSize: Int32 = 100
    ) {
        self.batchSize = batchSize
        self.fetchSize = fetchSize
        self.queryTimeout = queryTimeout
        self.cacheEnabled = cacheEnabled
        self.cacheSize = cacheSize
        self.cacheTTL = cacheTTL
        self.preparedStatementCacheSize = preparedStatementCacheSize
    }
}

/**
 * Main database configuration class
 * 
 * This class encapsulates all configuration needed to connect to various database types
 * including connection parameters, security settings, performance tuning, and retry logic.
 */
public class DatabaseConfig {
    // Basic connection parameters
    public let dbType: DbType
    public let host: String
    public let port: Int32
    public let database: String
    public let username: String
    public let password: SecureString
    
    // Configuration objects
    public let poolConfig: ConnectionPoolConfig
    public let securityConfig: SecurityConfig
    public let retryConfig: RetryConfig
    public let performanceConfig: PerformanceConfig
    
    // Additional properties
    public let schema: String?
    public let charset: String?
    public let timezone: String?
    public let applicationName: String?
    public let customParams: Map<String, String>
    public let connectionId: String
    
    /**
     * Initialize a new database configuration
     */
    public init(
        dbType: DbType,
        host: String,
        port: Int32,
        database: String,
        username: String,
        password: String,
        poolConfig: ConnectionPoolConfig = ConnectionPoolConfig(),
        securityConfig: SecurityConfig = SecurityConfig(),
        retryConfig: RetryConfig = RetryConfig(),
        performanceConfig: PerformanceConfig = PerformanceConfig(),
        schema: String? = None,
        charset: String? = None,
        timezone: String? = None,
        applicationName: String? = None,
        customParams: Map<String, String> = Map<String, String>(),
        connectionId: String? = None
    ) {
        self.dbType = dbType
        self.host = host
        self.port = port
        self.database = database
        self.username = username
        self.password = SecureString(password)
        self.poolConfig = poolConfig
        self.securityConfig = securityConfig
        self.retryConfig = retryConfig
        self.performanceConfig = performanceConfig
        self.schema = schema
        self.charset = charset
        self.timezone = timezone
        self.applicationName = applicationName
        self.customParams = customParams
        self.connectionId = connectionId ?? "${dbType}_${host}_${port}_${database}"
    }
    
    /**
     * Generate connection string for the specific database type
     */
    public func generateConnectionString() -> String {
        match (dbType) {
            case DbType.PostgreSQL:
                return generatePostgreSQLString()
            case DbType.MySQL:
                return generateMySQLString()
            case DbType.SQLite:
                return generateSQLiteString()
            case DbType.Oracle:
                return generateOracleString()
            case DbType.MSSQL:
                return generateMSSQLString()
            case DbType.MongoDB:
                return generateMongoDBString()
        }
    }
    
    /**
     * Generate PostgreSQL connection string
     */
    private func generatePostgreSQLString() -> String {
        var connStr = "postgresql://"
        connStr += username
        connStr += ":"
        connStr += password.toString()
        connStr += "@"
        connStr += host
        connStr += ":"
        connStr += port.toString()
        connStr += "/"
        connStr += database
        
        var params = Array<String>()
        
        if (schema != None) {
            params.push("search_path=${schema}")
        }
        
        if (charset != None) {
            params.push("client_encoding=${charset}")
        }
        
        if (applicationName != None) {
            params.push("application_name=${applicationName}")
        }
        
        if (securityConfig.useSSL) {
            params.push("sslmode=require")
        }
        
        for ((key, value)) in customParams {
            params.push("${key}=${value}")
        }
        
        if (params.size > 0) {
            connStr += "?"
            connStr += params.join("&")
        }
        
        return connStr
    }
    
    /**
     * Generate MySQL connection string
     */
    private func generateMySQLString() -> String {
        var connStr = "${username}:${password.toString()}@tcp(${host}:${port})/${database}"
        
        var params = Array<String>()
        
        if (charset != None) {
            params.push("charset=${charset}")
        }
        
        if (timezone != None) {
            params.push("loc=${timezone}")
        }
        
        if (securityConfig.useSSL) {
            params.push("tls=true")
        }
        
        for ((key, value)) in customParams {
            params.push("${key}=${value}")
        }
        
        if (params.size > 0) {
            connStr += "?"
            connStr += params.join("&")
        }
        
        return connStr
    }
    
    /**
     * Generate SQLite connection string
     */
    private func generateSQLiteString() -> String {
        var connStr = database
        
        if (!database.startsWith("file://")) {
            connStr = "file://${database}"
        }
        
        var params = Array<String>()
        
        if (cacheEnabled()) {
            params.push("cache=shared")
        }
        
        params.push("mode=rwc")
        
        for ((key, value)) in customParams {
            params.push("${key}=${value}")
        }
        
        if (params.size > 0) {
            connStr += "?"
            connStr += params.join("&")
        }
        
        return connStr
    }
    
    /**
     * Generate Oracle connection string
     */
    private func generateOracleString() -> String {
        var connStr = "oracle://"
        connStr += username
        connStr += ":"
        connStr += password.toString()
        connStr += "@"
        connStr += host
        connStr += ":"
        connStr += port.toString()
        connStr += "/"
        connStr += database
        
        if (schema != None) {
            connStr += "?schema=${schema}"
        }
        
        return connStr
    }
    
    /**
     * Generate MSSQL connection string
     */
    private func generateMSSQLString() -> String {
        var connStr = "sqlserver://"
        connStr += username
        connStr += ":"
        connStr += password.toString()
        connStr += "@"
        connStr += host
        connStr += ":"
        connStr += port.toString()
        connStr += ";database="
        connStr += database
        
        if (securityConfig.useSSL) {
            connStr += ";encrypt=true"
        }
        
        if (applicationName != None) {
            connStr += ";appname=${applicationName}"
        }
        
        return connStr
    }
    
    /**
     * Generate MongoDB connection string
     */
    private func generateMongoDBString() -> String {
        var connStr = "mongodb://"
        connStr += username
        connStr += ":"
        connStr += password.toString()
        connStr += "@"
        connStr += host
        connStr += ":"
        connStr += port.toString()
        connStr += "/"
        connStr += database
        
        var params = Array<String>()
        
        if (securityConfig.useSSL) {
            params.push("ssl=true")
        }
        
        if (applicationName != None) {
            params.push("appname=${applicationName}")
        }
        
        for ((key, value)) in customParams {
            params.push("${key}=${value}")
        }
        
        if (params.size > 0) {
            connStr += "?"
            connStr += params.join("&")
        }
        
        return connStr
    }
    
    /**
     * Check if caching is enabled
     */
    private func cacheEnabled() -> Bool {
        return performanceConfig.cacheEnabled
    }
    
    /**
     * Validate the configuration
     */
    public func validate() -> Result<Bool, String> {
        // Basic validation
        if (host.isEmpty()) {
            return Err<Bool, String>("Host cannot be empty")
        }
        
        if (port <= 0 || port > 65535) {
            return Err<Bool, String>("Port must be between 1 and 65535")
        }
        
        if (database.isEmpty()) {
            return Err<Bool, String>("Database name cannot be empty")
        }
        
        if (username.isEmpty()) {
            return Err<Bool, String>("Username cannot be empty")
        }
        
        if (password.isEmpty()) {
            return Err<Bool, String>("Password cannot be empty")
        }
        
        // SQLite specific validation
        if (dbType == DbType.SQLite) {
            if (database != ":memory:" && !database.startsWith("file://")) {
                // Check if file path is accessible
                let file = File(database)
                if (!file.exists() && !file.parent.exists()) {
                    return Err<Bool, String>("SQLite database directory does not exist")
                }
            }
        }
        
        // Pool configuration validation
        if (poolConfig.minSize < 0) {
            return Err<Bool, String>("Pool minimum size cannot be negative")
        }
        
        if (poolConfig.maxSize <= 0) {
            return Err<Bool, String>("Pool maximum size must be positive")
        }
        
        if (poolConfig.minSize > poolConfig.maxSize) {
            return Err<Bool, String>("Pool minimum size cannot be greater than maximum size")
        }
        
        // Security configuration validation
        if (securityConfig.useSSL) {
            if (securityConfig.sslCAPath != None) {
                let file = File(securityConfig.sslCAPath ?? "")
                if (!file.exists()) {
                    return Err<Bool, String>("SSL CA certificate file does not exist")
                }
            }
        }
        
        return Ok<Bool, String>(true)
    }
    
    /**
     * Create a copy of this configuration with modified parameters
     */
    public func copy(
        dbType: DbType? = None,
        host: String? = None, 
        port: Int32? = None,
        database: String? = None,
        username: String? = None,
        password: String? = None,
        poolConfig: ConnectionPoolConfig? = None,
        securityConfig: SecurityConfig? = None,
        retryConfig: RetryConfig? = None,
        performanceConfig: PerformanceConfig? = None
    ) -> DatabaseConfig {
        return DatabaseConfig(
            dbType: dbType ?? self.dbType,
            host: host ?? self.host,
            port: port ?? self.port,
            database: database ?? self.database,
            username: username ?? self.username,
            password: password != None ? password! : self.password.toString(),
            poolConfig: poolConfig ?? self.poolConfig,
            securityConfig: securityConfig ?? self.securityConfig,
            retryConfig: retryConfig ?? self.retryConfig,
            performanceConfig: performanceConfig ?? self.performanceConfig,
            schema: self.schema,
            charset: self.charset,
            timezone: self.timezone,
            applicationName: self.applicationName,
            customParams: self.customParams,
            connectionId: self.connectionId
        )
    }
    
    /**
     * Convert configuration to JSON representation
     */
    public func toJSON() -> JsonValue {
        var config = JsonObject()
        config["dbType"] = JsonValue(dbType.toString())
        config["host"] = JsonValue(host)
        config["port"] = JsonValue(port)
        config["database"] = JsonValue(database)
        config["username"] = JsonValue(username)
        config["connectionId"] = JsonValue(connectionId)
        
        if (schema != None) {
            config["schema"] = JsonValue(schema ?? "")
        }
        
        if (charset != None) {
            config["charset"] = JsonValue(charset ?? "")
        }
        
        if (timezone != None) {
            config["timezone"] = JsonValue(timezone ?? "")
        }
        
        if (applicationName != None) {
            config["applicationName"] = JsonValue(applicationName ?? "")
        }
        
        // Pool configuration
        var pool = JsonObject()
        pool["minSize"] = JsonValue(poolConfig.minSize)
        pool["maxSize"] = JsonValue(poolConfig.maxSize)
        pool["maxIdleTime"] = JsonValue(poolConfig.maxIdleTime.toMilliseconds())
        pool["connectionTimeout"] = JsonValue(poolConfig.connectionTimeout.toMilliseconds())
        pool["validationTimeout"] = JsonValue(poolConfig.validationTimeout.toMilliseconds())
        config["poolConfig"] = JsonValue(pool)
        
        // Security configuration (excluding password for security)
        var security = JsonObject()
        security["useSSL"] = JsonValue(securityConfig.useSSL)
        security["verifySSL"] = JsonValue(securityConfig.verifySSL)
        
        if (securityConfig.sslCertPath != None) {
            security["sslCertPath"] = JsonValue(securityConfig.sslCertPath ?? "")
        }
        
        if (securityConfig.sslKeyPath != None) {
            security["sslKeyPath"] = JsonValue(securityConfig.sslKeyPath ?? "")
        }
        
        if (securityConfig.sslCAPath != None) {
            security["sslCAPath"] = JsonValue(securityConfig.sslCAPath ?? "")
        }
        
        config["securityConfig"] = JsonValue(security)
        
        return JsonValue(config)
    }
    
    /**
     * Get database-specific default port
     */
    public static func getDefaultPort(dbType: DbType) -> Int32 {
        match (dbType) {
            case DbType.PostgreSQL:
                return 5432
            case DbType.MySQL:
                return 3306
            case DbType.SQLite:
                return 0 // SQLite doesn't use ports
            case DbType.Oracle:
                return 1521
            case DbType.MSSQL:
                return 1433
            case DbType.MongoDB:
                return 27017
        }
    }
    
    /**
     * Create configuration from connection string
     */
    public static func fromConnectionString(connStr: String) -> Result<DatabaseConfig, String> {
        // Parse connection string based on protocol
        if (connStr.startsWith("postgresql://")) {
            return parsePostgreSQLString(connStr)
        } else if (connStr.startsWith("mysql://") || connStr.contains("@tcp(")) {
            return parseMySQLString(connStr)
        } else if (connStr.startsWith("sqlite://") || connStr.startsWith("file://")) {
            return parseSQLiteString(connStr)
        } else if (connStr.startsWith("oracle://")) {
            return parseOracleString(connStr)
        } else if (connStr.startsWith("sqlserver://")) {
            return parseMSSQLString(connStr)
        } else if (connStr.startsWith("mongodb://")) {
            return parseMongoDBString(connStr)
        } else {
            return Err<DatabaseConfig, String>("Unsupported connection string format")
        }
    }
    
    /**
     * Parse PostgreSQL connection string
     */
    private static func parsePostgreSQLString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing PostgreSQL connection string
        // This would involve URL parsing and parameter extraction
        // For now, return a simple implementation
        return Err<DatabaseConfig, String>("PostgreSQL connection string parsing not yet implemented")
    }
    
    /**
     * Parse MySQL connection string  
     */
    private static func parseMySQLString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing MySQL connection string
        return Err<DatabaseConfig, String>("MySQL connection string parsing not yet implemented")
    }
    
    /**
     * Parse SQLite connection string
     */
    private static func parseSQLiteString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing SQLite connection string
        return Err<DatabaseConfig, String>("SQLite connection string parsing not yet implemented")
    }
    
    /**
     * Parse Oracle connection string
     */
    private static func parseOracleString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing Oracle connection string
        return Err<DatabaseConfig, String>("Oracle connection string parsing not yet implemented")
    }
    
    /**
     * Parse MSSQL connection string
     */
    private static func parseMSSQLString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing MSSQL connection string
        return Err<DatabaseConfig, String>("MSSQL connection string parsing not yet implemented")
    }
    
    /**
     * Parse MongoDB connection string
     */
    private static func parseMongoDBString(connStr: String) -> Result<DatabaseConfig, String> {
        // Implementation for parsing MongoDB connection string
        return Err<DatabaseConfig, String>("MongoDB connection string parsing not yet implemented")
    }
}

/**
 * DbType string conversion extensions
 */
extension DbType {
    public func toString() -> String {
        match (self) {
            case DbType.PostgreSQL:
                return "postgresql"
            case DbType.MySQL:
                return "mysql"
            case DbType.SQLite:
                return "sqlite"
            case DbType.Oracle:
                return "oracle"
            case DbType.MSSQL:
                return "mssql"
            case DbType.MongoDB:
                return "mongodb"
        }
    }
    
    public static func fromString(dbTypeStr: String) -> DbType? {
        match (dbTypeStr.toLowerCase()) {
            case "postgresql":
                return DbType.PostgreSQL
            case "mysql":
                return DbType.MySQL
            case "sqlite":
                return DbType.SQLite
            case "oracle":
                return DbType.Oracle
            case "mssql":
                return DbType.MSSQL
            case "mongodb":
                return DbType.MongoDB
            default:
                return None
        }
    }
}
