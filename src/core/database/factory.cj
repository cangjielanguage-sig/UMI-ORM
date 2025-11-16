/*
 * UMI-ORM - Database Connection Factory Implementation
 * 
 * This file implements the factory pattern for creating database adapters
 * based on database type configuration.
 */

package umi.orm.database

import std.unittest.*
import std.json.*
import std.time.*
import std.async.*
import std.concurrent.*

import umi.orm.database.adapters.*

/**
 * Database connection factory implementation
 * 
 * This factory creates appropriate database adapters based on the
 * database type specified in the configuration.
 */
public class DatabaseConnectionFactory : DatabaseAdapterFactory {
    
    // Cache for created adapters to reuse instances
    private let adapterCache: Map<DbType, DatabaseAdapter>
    private let lock: Mutex
    
    public init() {
        self.adapterCache = Map<DbType, DatabaseAdapter>()
        self.lock = Mutex()
    }
    
    /**
     * Create a new database adapter for the specified database type
     */
    public func createAdapter(dbType: DbType) -> DatabaseAdapter {
        // Check cache first
        let cached = getCachedAdapter(dbType: dbType)
        if (cached != None) {
            return cached!
        }
        
        // Create new adapter based on database type
        let adapter = createNewAdapter(dbType: dbType)
        
        // Cache the adapter
        cacheAdapter(dbType: dbType, adapter: adapter)
        
        return adapter
    }
    
    /**
     * Create a database adapter from configuration
     */
    public func createAdapterFromConfig(config: DatabaseConfig) -> DatabaseAdapter {
        let adapter = createAdapter(dbType: config.type)
        
        // Connect using the configuration
        let connectionFuture = adapter.connect(config: config)
        
        // Return the adapter (connection is async)
        return adapter
    }
    
    /**
     * Get supported database types
     */
    public func getSupportedTypes() -> Array<DbType> {
        return [
            DbType.MySQL,
            DbType.PostgreSQL,
            DbType.SQLite,
            DbType.Oracle,
            DbType.MSSQL,
            DbType.MongoDB
        ]
    }
    
    /**
     * Check if a database type is supported
     */
    public func isSupported(dbType: DbType) -> Bool {
        let supportedTypes = getSupportedTypes()
        return supportedTypes.contains(element: dbType)
    }
    
    /**
     * Get adapter information for a specific database type
     */
    public func getAdapterInfo(dbType: DbType) -> Map<String, String> {
        let info = Map<String, String>()
        
        switch (dbType) {
            case DbType.MySQL:
                info["name"] = "MySQL"
                info["version"] = "1.0.0"
                info["description"] = "MySQL database adapter"
                info["features"] = "transactions,prepared_statements,connection_pooling,batch_operations,ssl_support"
                info["url"] = "https://dev.mysql.com/doc/"
                
            case DbType.PostgreSQL:
                info["name"] = "PostgreSQL"
                info["version"] = "1.0.0"
                info["description"] = "PostgreSQL database adapter"
                info["features"] = "transactions,prepared_statements,connection_pooling,batch_operations,ssl_support,advanced_types"
                info["url"] = "https://www.postgresql.org/docs/"
                
            case DbType.SQLite:
                info["name"] = "SQLite"
                info["version"] = "1.0.0"
                info["description"] = "SQLite database adapter"
                info["features"] = "transactions,prepared_statements,file_based,embedded"
                info["url"] = "https://www.sqlite.org/docs.html"
                
            case DbType.Oracle:
                info["name"] = "Oracle"
                info["version"] = "1.0.0"
                info["description"] = "Oracle database adapter"
                info["features"] = "transactions,prepared_statements,connection_pooling,batch_operations,advanced_types,plsql"
                info["url"] = "https://docs.oracle.com/"
                
            case DbType.MSSQL:
                info["name"] = "Microsoft SQL Server"
                info["version"] = "1.0.0"
                info["description"] = "Microsoft SQL Server database adapter"
                info["features"] = "transactions,prepared_statements,connection_pooling,batch_operations,stored_procedures"
                info["url"] = "https://docs.microsoft.com/sql/"
                
            case DbType.MongoDB:
                info["name"] = "MongoDB"
                info["version"] = "1.0.0"
                info["description"] = "MongoDB NoSQL database adapter"
                info["features"] = "document_store,aggregation_pipeline,replica_sets,sharding"
                info["url"] = "https://docs.mongodb.com/"
                
            default:
                info["name"] = "Unknown"
                info["version"] = "0.0.0"
                info["description"] = "Unsupported database type"
                info["features"] = ""
                info["url"] = ""
        }
        
        info["created_at"] = Time.current().toString()
        info["factory_version"] = "1.0.0"
        
        return info
    }
    
    /**
     * Create a new adapter instance for the specified database type
     */
    private func createNewAdapter(dbType: DbType) -> DatabaseAdapter {
        switch (dbType) {
            case DbType.MySQL:
                return MySQLAdapter()
                
            case DbType.PostgreSQL:
                return PostgreSQLAdapter()
                
            case DbType.SQLite:
                return SQLiteAdapter()
                
            case DbType.Oracle:
                return OracleAdapter()
                
            case DbType.MSSQL:
                return MSSQLAdapter()
                
            case DbType.MongoDB:
                return MongoDBAdapter()
                
            default:
                // Throw an exception for unsupported database types
                throw UnsupportedDatabaseException(
                    message: "Database type ${dbType} is not supported",
                    dbType: dbType
                )
        }
    }
    
    /**
     * Get cached adapter for the specified database type
     */
    private func getCachedAdapter(dbType: DbType) -> DatabaseAdapter? {
        lock.lock()
        defer { lock.unlock() }
        
        return adapterCache.get(key: dbType)
    }
    
    /**
     * Cache an adapter for the specified database type
     */
    private func cacheAdapter(dbType: DbType, adapter: DatabaseAdapter) {
        lock.lock()
        defer { lock.unlock() }
        
        adapterCache.set(key: dbType, value: adapter)
    }
    
    /**
     * Clear the adapter cache
     */
    public func clearCache() {
        lock.lock()
        defer { lock.unlock() }
        
        adapterCache.clear()
    }
    
    /**
     * Get cache statistics
     */
    public func getCacheStats() -> Map<String, String> {
        lock.lock()
        defer { lock.unlock() }
        
        let stats = Map<String, String>()
        stats["cached_adapters"] = "${adapterCache.size}"
        stats["supported_types"] = "${getSupportedTypes().size}"
        stats["cache_status"] = "active"
        
        return stats
    }
    
    /**
     * Test adapter creation for all supported database types
     */
    public func testAllAdapters() -> Map<DbType, Bool> {
        let results = Map<DbType, Bool>()
        let supportedTypes = getSupportedTypes()
        
        for (dbType in supportedTypes) {
            do {
                let adapter = createAdapter(dbType: dbType)
                results.set(key: dbType, value: true)
            } catch {
                results.set(key: dbType, value: false)
            }
        }
        
        return results
    }
}

/**
 * Exception for unsupported database types
 */
public class UnsupportedDatabaseException : Exception {
    public let dbType: DbType
    
    public init(message: String, dbType: DbType) {
        self.dbType = dbType
        super.init(message: message)
    }
}

/**
 * Global factory instance
 */
public let globalFactory = DatabaseConnectionFactory()

/**
 * Convenience functions for creating adapters
 */

/**
 * Create MySQL adapter
 */
public func createMySQLAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.MySQL)
}

/**
 * Create PostgreSQL adapter
 */
public func createPostgreSQLAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.PostgreSQL)
}

/**
 * Create SQLite adapter
 */
public func createSQLiteAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.SQLite)
}

/**
 * Create Oracle adapter
 */
public func createOracleAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.Oracle)
}

/**
 * Create MSSQL adapter
 */
public func createMSSQLAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.MSSQL)
}

/**
 * Create MongoDB adapter
 */
public func createMongoDBAdapter() -> DatabaseAdapter {
    return globalFactory.createAdapter(dbType: DbType.MongoDB)
}

/**
 * Create adapter from configuration
 */
public func createAdapterFromConfig(config: DatabaseConfig) -> DatabaseAdapter {
    return globalFactory.createAdapterFromConfig(config: config)
}