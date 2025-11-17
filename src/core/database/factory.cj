/*
 * UMI-ORM - Database Connection Factory Implementation
 *
 * This file implements the factory pattern for creating database adapters
 * based on database type configuration.
 */

package umi_orm.core.database

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import umi_orm.core.*
import umi_orm.core.schema.*
import umi_orm.utils.*

/// Database Adapter Factory
/// Creates appropriate database adapters based on database type configuration
public class DatabaseAdapterFactory {
    private var adapterCache: HashMap<DatabaseType, DatabaseAdapter> = HashMap<DatabaseType, DatabaseAdapter>()
    private var lock: Mutex = Mutex()
    
    /// Create a new database adapter for the specified database type
    public func createAdapter(dbType: DatabaseType) -> DatabaseAdapter {
        // Check cache first
        if let cached = getCachedAdapter(dbType: dbType) {
            return cached
        }
        
        // Create new adapter based on database type
        let adapter = createNewAdapter(dbType: dbType)
        
        // Cache the adapter
        cacheAdapter(dbType: dbType, adapter: adapter)
        
        return adapter
    }
    
    /// Create a database adapter from configuration
    public func createAdapter(config: DatabaseConfig) -> DatabaseAdapter {
        return createAdapter(dbType: config.type)
    }
    
    /// Get supported database types
    public func getSupportedTypes() -> Array<DatabaseType> {
        return [
            DatabaseType.MySQL,
            DatabaseType.PostgreSQL, 
            DatabaseType.SQLite,
            DatabaseType.Oracle,
            DatabaseType.MSSQL,
            DatabaseType.MongoDB
        ]
    }
    
    /// Check if a database type is supported
    public func isSupported(dbType: DatabaseType) -> Bool {
        return getSupportedTypes().contains(dbType)
    }
    
    /// Create a new adapter instance for the specified database type
    private func createNewAdapter(dbType: DatabaseType) -> DatabaseAdapter {
        switch dbType {
            case DatabaseType.MySQL => {
                return MySQLDatabaseAdapter()
            }
            case DatabaseType.PostgreSQL => {
                return PostgreSQLDatabaseAdapter()
            }
            case DatabaseType.SQLite => {
                return SQLiteDatabaseAdapter()
            }
            case DatabaseType.Oracle => {
                return OracleDatabaseAdapter()
            }
            case DatabaseType.MSSQL => {
                return MSSQLDatabaseAdapter()
            }
            case DatabaseType.MongoDB => {
                return MongoDatabaseAdapter()
            }
        }
    }
    
    /// Get cached adapter for the specified database type
    private func getCachedAdapter(dbType: DatabaseType) -> DatabaseAdapter? {
        lock.lock()
        defer { lock.unlock() }
        
        return adapterCache[dbType]
    }
    
    /// Cache an adapter for the specified database type
    private func cacheAdapter(dbType: DatabaseType, adapter: DatabaseAdapter) {
        lock.lock()
        defer { lock.unlock() }
        
        adapterCache[dbType] = adapter
    }
    
    /// Clear the adapter cache
    public func clearCache() {
        lock.lock()
        defer { lock.unlock() }
        
        adapterCache.clear()
    }
    
    /// Get cache statistics
    public func getCacheStats() -> HashMap<String, String> {
        lock.lock()
        defer { lock.unlock() }
        
        var stats = HashMap<String, String>()
        stats["cached_adapters"] = String(adapterCache.size)
        stats["supported_types"] = String(getSupportedTypes().size)
        stats["cache_status"] = "active"
        
        return stats
    }
    
    /// Test adapter creation for all supported database types
    public func testAllAdapters() -> HashMap<DatabaseType, Bool> {
        var results = HashMap<DatabaseType, Bool>()
        let supportedTypes = getSupportedTypes()
        
        for dbType in supportedTypes {
            do {
                let adapter = createAdapter(dbType: dbType)
                results[dbType] = true
            } catch {
                results[dbType] = false
            }
        }
        
        return results
    }
}

/// Global factory instance
public let databaseAdapterFactory = DatabaseAdapterFactory()

/// Convenience functions for creating adapters
public func createMySQLAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.MySQL)
}

public func createPostgreSQLAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.PostgreSQL)
}

public func createSQLiteAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.SQLite)
}

public func createOracleAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.Oracle)
}

public func createMSSQLAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.MSSQL)
}

public func createMongoDBAdapter() -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(dbType: DatabaseType.MongoDB)
}

public func createAdapterFromConfig(config: DatabaseConfig) -> DatabaseAdapter {
    return databaseAdapterFactory.createAdapter(config: config)
}