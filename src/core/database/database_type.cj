package umi.orm.core.database

import umi.orm.core.DatabaseType
import umi.orm.core.UMIError
import umi.orm.core.ValidationError
import umi.orm.utils.logWarn
import std.time.Duration
import std.collections.Dictionary
import std.convert.toString

/// Database Configuration Classes
/// Central configuration for database connections and settings

// MARK: - Database Configuration

/// Database Configuration
/// Represents database connection parameters
public class DatabaseConfig {
    public let type: DatabaseType
    public let host: String
    public let port: Int32
    public let database: String
    public let username: String
    public let password: String
    public let options: Dictionary<String, String>
    public let poolSize: Int32
    public let timeout: Duration
    public let sslMode: SslMode
    public let charset: String
    public let timezone: String
    
    public init(
        type: DatabaseType,
        host: String = "localhost",
        port: Int32? = None,
        database: String,
        username: String = "",
        password: String = "",
        options: Dictionary<String, String>? = None,
        poolSize: Int32 = 10,
        timeout: Duration = Duration.seconds(30),
        sslMode: SslMode = SslMode.Prefer,
        charset: String = "utf8",
        timezone: String = "UTC"
    ) {
        self.type = type
        self.host = host
        self.port = port ?? type.getDefaultPort()
        self.database = database
        self.username = username
        self.password = password
        self.options = options ?? Dictionary<String, String>()
        self.poolSize = poolSize
        self.timeout = timeout
        self.sslMode = sslMode
        self.charset = charset
        self.timezone = timezone
    }
    
    /// Get connection URL
    public func getConnectionUrl(): String {
        let maskedPassword = password.isEmpty ? "" : "***"
        return "${type.getName()}://${username}:${maskedPassword}@${host}:${port}/${database}"
    }
    
    /// Get connection URL for logging (masked password)
    public func getMaskedConnectionUrl(): String {
        return getConnectionUrl()
    }
    
    /// Validate configuration
    public func validate(): Unit throws UMIError {
        if (host.isEmpty) {
            throw ValidationError(
                field: "host",
                value: host,
                validationRule: "non-empty",
                message: "Database host cannot be empty"
            )
        }
        
        if (database.isEmpty) {
            throw ValidationError(
                field: "database",
                value: database,
                validationRule: "non-empty",
                message: "Database name cannot be empty"
            )
        }
        
        if (port < 0 || port > 65535) {
            throw ValidationError(
                field: "port",
                value: port,
                validationRule: "range",
                message: "Port must be between 0 and 65535"
            )
        }
        
        if (poolSize < 1 || poolSize > 1000) {
            throw ValidationError(
                field: "poolSize",
                value: poolSize,
                validationRule: "range",
                message: "Pool size must be between 1 and 1000"
            )
        }
        
        // Database-specific validation
        validateDatabaseSpecific()
    }
    
    private func validateDatabaseSpecific(): Unit throws UMIError {
        match (type) {
            case SQLite => {
                if (port != 0) {
                    throw ValidationError(
                        field: "port",
                        value: port,
                        validationRule: "sqlite-specific",
                        message: "SQLite doesn't use port (should be 0)"
                    )
                }
            }
            case MySQL => {
                if (!options.hasKey("collation")) {
                    // Warning, not error
                    logWarn("MySQL connection without collation specified, using default")
                }
            }
            case PostgreSQL => {
                if (port == 0) {
                    throw ValidationError(
                        field: "port",
                        value: port,
                        validationRule: "postgresql-specific",
                        message: "PostgreSQL requires a valid port number"
                    )
                }
            }
            case _ => {
                // Other database types have their own validation
            }
        }
    }
    
    /// Create copy of configuration with updated values
    public func copy(
        type: DatabaseType? = None,
        host: String? = None,
        port: Int32? = None,
        database: String? = None,
        username: String? = None,
        password: String? = None,
        options: Dictionary<String, String>? = None,
        poolSize: Int32? = None,
        timeout: Duration? = None,
        sslMode: SslMode? = None,
        charset: String? = None,
        timezone: String? = None
    ): DatabaseConfig {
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
            sslMode: sslMode ?? self.sslMode,
            charset: charset ?? self.charset,
            timezone: timezone ?? self.timezone
        )
    }
}

/// SSL Mode Enumeration
/// Defines SSL/TLS connection options
public enum SslMode {
    case Disable
    case Allow
    case Prefer
    case Require
    
    /// Get SSL mode name
    public func getName(): String {
        match (self) {
            case Disable => "disable"
            case Allow => "allow"
            case Prefer => "prefer"
            case Require => "require"
        }
    }
    
    /// Get SSL mode as connection parameter value
    public func getConnectionValue(): String {
        match (self) {
            case Disable => "false"
            case Allow => "true"
            case Prefer => "true"
            case Require => "true"
        }
    }
}

// MARK: - Connection Pool Configuration

/// Connection Pool Configuration
/// Settings for database connection pooling
public class ConnectionPoolConfig {
    public let maxSize: Int32
    public let minSize: Int32
    public let timeout: Duration
    public let idleTimeout: Duration
    public let maxLifetime: Duration
    public let validationQuery: String?
    public let testOnBorrow: Bool
    public let testWhileIdle: Bool
    public let evictionPolicy: EvictionPolicy
    
    public init(
        maxSize: Int32 = 10,
        minSize: Int32 = 1,
        timeout: Duration = Duration.seconds(30),
        idleTimeout: Duration = Duration.minutes(5),
        maxLifetime: Duration = Duration.hours(1),
        validationQuery: String? = None,
        testOnBorrow: Bool = true,
        testWhileIdle: Bool = true,
        evictionPolicy: EvictionPolicy = EvictionPolicy.LeastRecentlyUsed
    ) {
        self.maxSize = maxSize
        self.minSize = minSize
        self.timeout = timeout
        self.idleTimeout = idleTimeout
        self.maxLifetime = maxLifetime
        self.validationQuery = validationQuery
        self.testOnBorrow = testOnBorrow
        self.testWhileIdle = testWhileIdle
        self.evictionPolicy = evictionPolicy
    }
    
    /// Validate pool configuration
    public func validate(): Unit throws UMIError {
        if (minSize < 0) {
            throw ValidationError(
                field: "minSize",
                value: minSize,
                validationRule: "non-negative",
                message: "Minimum pool size cannot be negative"
            )
        }
        
        if (maxSize <= 0) {
            throw ValidationError(
                field: "maxSize",
                value: maxSize,
                validationRule: "positive",
                message: "Maximum pool size must be positive"
            )
        }
        
        if (minSize > maxSize) {
            throw ValidationError(
                field: "minSize",
                value: minSize,
                validationRule: "max-size-check",
                message: "Minimum pool size cannot exceed maximum pool size"
            )
        }
    }
}

/// Eviction Policy Enumeration
/// Defines how connections are evicted from pool
public enum EvictionPolicy {
    case LeastRecentlyUsed
    case LeastFrequentlyUsed
    case FirstInFirstOut
    case Random
    
    /// Get policy name
    public func getName(): String {
        match (self) {
            case LeastRecentlyUsed => "LRU"
            case LeastFrequentlyUsed => "LFU"
            case FirstInFirstOut => "FIFO"
            case Random => "Random"
        }
    }
}

// MARK: - Database-specific Configurations

/// MySQL Configuration
/// MySQL-specific configuration options
public class MySQLConfig : DatabaseConfig {
    public let collation: String
    public let engine: String
    public let localInfile: Bool
    public let allowMultiQueries: Bool
    public let reconnect: Bool
    public let useCursor: Bool
    
    public init(
        host: String = "localhost",
        port: Int32? = None,
        database: String,
        username: String = "root",
        password: String = "",
        collation: String = "utf8mb4_unicode_ci",
        engine: String = "InnoDB",
        localInfile: Bool = true,
        allowMultiQueries: Bool = false,
        reconnect: Bool = true,
        useCursor: Bool = false,
        poolSize: Int32 = 10,
        timeout: Duration = Duration.seconds(30)
    ) {
        let options = Dictionary<String, String>()
        options["collation"] = collation
        options["engine"] = engine
        options["localInfile"] = localInfile.toString()
        options["allowMultiQueries"] = allowMultiQueries.toString()
        options["reconnect"] = reconnect.toString()
        options["useCursor"] = useCursor.toString()
        
        super(
            type: DatabaseType.MySQL,
            host: host,
            port: port,
            database: database,
            username: username,
            password: password,
            options: options,
            poolSize: poolSize,
            timeout: timeout
        )
        
        self.collation = collation
        self.engine = engine
        self.localInfile = localInfile
        self.allowMultiQueries = allowMultiQueries
        self.reconnect = reconnect
        self.useCursor = useCursor
    }
}

/// PostgreSQL Configuration
/// PostgreSQL-specific configuration options
public class PostgreSQLConfig : DatabaseConfig {
    public let schema: String
    public let applicationName: String
    public let sslMode: SslMode
    public let binaryMessages: Bool
    public let preparedStatementCacheQueries: Int32
    public let preparedStatementCacheSizeMiB: Int32
    
    public init(
        host: String = "localhost",
        port: Int32? = None,
        database: String,
        username: String = "postgres",
        password: String = "",
        schema: String = "public",
        applicationName: String = "umi.orm",
        sslMode: SslMode = SslMode.Prefer,
        binaryMessages: Bool = true,
        preparedStatementCacheQueries: Int32 = 256,
        preparedStatementCacheSizeMiB: Int32 = 5,
        poolSize: Int32 = 10,
        timeout: Duration = Duration.seconds(30)
    ) {
        let options = Dictionary<String, String>()
        options["schema"] = schema
        options["applicationName"] = applicationName
        options["sslMode"] = sslMode.getName()
        options["binaryMessages"] = binaryMessages.toString()
        options["preparedStatementCacheQueries"] = preparedStatementCacheQueries.toString()
        options["preparedStatementCacheSizeMiB"] = preparedStatementCacheSizeMiB.toString()
        
        super(
            type: DatabaseType.PostgreSQL,
            host: host,
            port: port,
            database: database,
            username: username,
            password: password,
            options: options,
            poolSize: poolSize,
            timeout: timeout,
            sslMode: sslMode
        )
        
        self.schema = schema
        self.applicationName = applicationName
        self.binaryMessages = binaryMessages
        self.preparedStatementCacheQueries = preparedStatementCacheQueries
        self.preparedStatementCacheSizeMiB = preparedStatementCacheSizeMiB
    }
}

/// SQLite Configuration
/// SQLite-specific configuration options
public class SQLiteConfig : DatabaseConfig {
    public let filePath: String
    public let journalMode: JournalMode
    public let synchronousMode: SynchronousMode
    public let tempStore: TempStore
    public let mmapSize: Int64
    public let walCheckpoint: WalCheckpoint
    
    public init(
        filePath: String,
        journalMode: JournalMode = JournalMode.Wal,
        synchronousMode: SynchronousMode.Normal,
        tempStore: TempStore.Memory,
        mmapSize: Int64 = 0,
        walCheckpoint: WalCheckpoint = WalCheckpoint.Passive,
        poolSize: Int32 = 1,
        timeout: Duration = Duration.seconds(30)
    ) {
        let options = Dictionary<String, String>()
        options["journalMode"] = journalMode.getName()
        options["synchronousMode"] = synchronousMode.getName()
        options["tempStore"] = tempStore.getName()
        options["mmapSize"] = mmapSize.toString()
        options["walCheckpoint"] = walCheckpoint.getName()
        
        super(
            type: DatabaseType.SQLite,
            host: "", // SQLite doesn't use host
            port: 0,   // SQLite doesn't use port
            database: filePath,
            username: "", // SQLite doesn't use username
            password: "", // SQLite doesn't use password
            options: options,
            poolSize: poolSize,
            timeout: timeout
        )
        
        self.filePath = filePath
        self.journalMode = journalMode
        self.synchronousMode = synchronousMode
        self.tempStore = tempStore
        self.mmapSize = mmapSize
        self.walCheckpoint = walCheckpoint
    }
    
    /// Get SQLite file path
    public func getFilePath(): String {
        return database
    }
}

/// Journal Mode Enumeration (SQLite)
/// SQLite journal mode options
public enum JournalMode {
    case Delete
    case Truncate
    case Persist
    case Memory
    case Wal
    
    /// Get journal mode name
    public func getName(): String {
        match (self) {
            case Delete => "DELETE"
            case Truncate => "TRUNCATE"
            case Persist => "PERSIST"
            case Memory => "MEMORY"
            case Wal => "WAL"
        }
    }
}

/// Synchronous Mode Enumeration (SQLite)
/// SQLite synchronous mode options
public enum SynchronousMode {
    case Off
    case Normal
    case Full
    case Extra
    
    /// Get synchronous mode name
    public func getName(): String {
        match (self) {
            case Off => "OFF"
            case Normal => "NORMAL"
            case Full => "FULL"
            case Extra => "EXTRA"
        }
    }
}

/// Temp Store Enumeration (SQLite)
/// SQLite temporary storage options
public enum TempStore {
    case Default
    case File
    case Memory
    
    /// Get temp store name
    public func getName(): String {
        match (self) {
            case Default => "DEFAULT"
            case File => "FILE"
            case Memory => "MEMORY"
        }
    }
}

/// WAL Checkpoint Enumeration (SQLite)
/// SQLite WAL checkpoint options
public enum WalCheckpoint {
    case Passive
    case Full
    case Restart
    
    /// Get checkpoint mode name
    public func getName(): String {
        match (self) {
            case Passive => "PASSIVE"
            case Full => "FULL"
            case Restart => "RESTART"
        }
    }
}

// MARK: - MongoDB Configuration

/// MongoDB Configuration
/// MongoDB-specific configuration options
public class MongoDBConfig : DatabaseConfig {
    public let replicaSet: String?
    public let readPreference: ReadPreference
    public let writeConcern: WriteConcern
    public let readConcern: ReadConcern
    public let maxPoolSize: Int32
    public let minPoolSize: Int32
    public let maxIdleTimeMS: Int64
    public let waitQueueMultiple: Int32
    public let waitQueueTimeoutMS: Int64
    
    public init(
        host: String = "localhost",
        port: Int32? = None,
        database: String,
        username: String = "",
        password: String = "",
        replicaSet: String? = None,
        readPreference: ReadPreference = ReadPreference.Primary,
        writeConcern: WriteConcern = WriteConcern.Acknowledged,
        readConcern: ReadConcern = ReadConcern.Local,
        maxPoolSize: Int32 = 100,
        minPoolSize: Int32 = 0,
        maxIdleTimeMS: Int64 = 10000,
        waitQueueMultiple: Int32 = 5,
        waitQueueTimeoutMS: Int64 = 30000,
        poolSize: Int32 = 10,
        timeout: Duration = Duration.seconds(30)
    ) {
        let options = Dictionary<String, String>()
        if (replicaSet != None) {
            options["replicaSet"] = replicaSet
        }
        options["readPreference"] = readPreference.getName()
        options["writeConcern"] = writeConcern.getName()
        options["readConcern"] = readConcern.getName()
        options["maxPoolSize"] = maxPoolSize.toString()
        options["minPoolSize"] = minPoolSize.toString()
        options["maxIdleTimeMS"] = maxIdleTimeMS.toString()
        options["waitQueueMultiple"] = waitQueueMultiple.toString()
        options["waitQueueTimeoutMS"] = waitQueueTimeoutMS.toString()
        
        super(
            type: DatabaseType.MongoDB,
            host: host,
            port: port,
            database: database,
            username: username,
            password: password,
            options: options,
            poolSize: poolSize,
            timeout: timeout
        )
        
        self.replicaSet = replicaSet
        self.readPreference = readPreference
        self.writeConcern = writeConcern
        self.readConcern = readConcern
        self.maxPoolSize = maxPoolSize
        self.minPoolSize = minPoolSize
        self.maxIdleTimeMS = maxIdleTimeMS
        self.waitQueueMultiple = waitQueueMultiple
        self.waitQueueTimeoutMS = waitQueueTimeoutMS
    }
}

/// Read Preference Enumeration (MongoDB)
/// MongoDB read preference options
public enum ReadPreference {
    case Primary
    case PrimaryPreferred
    case Secondary
    case SecondaryPreferred
    case Nearest
    
    /// Get preference name
    public func getName(): String {
        match (self) {
            case Primary => "primary"
            case PrimaryPreferred => "primaryPreferred"
            case Secondary => "secondary"
            case SecondaryPreferred => "secondaryPreferred"
            case Nearest => "nearest"
        }
    }
}

/// Write Concern Enumeration (MongoDB)
/// MongoDB write concern options
public enum WriteConcern {
    case Unacknowledged
    case Acknowledged
    case Journaled
    case ReplicaAcknowledged
    
    /// Get concern name
    public func getName(): String {
        match (self) {
            case Unacknowledged => "unacknowledged"
            case Acknowledged => "acknowledged"
            case Journaled => "journaled"
            case ReplicaAcknowledged => "replicaAcknowledged"
        }
    }
}

/// Read Concern Enumeration (MongoDB)
/// MongoDB read concern options
public enum ReadConcern {
    case Local
    case Available
    case Majority
    case Linearizable
    case Snapshot
    
    /// Get concern name
    public func getName(): String {
        match (self) {
            case Local => "local"
            case Available => "available"
            case Majority => "majority"
            case Linearizable => "linearizable"
            case Snapshot => "snapshot"
        }
    }
}
