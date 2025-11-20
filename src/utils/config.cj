package umi.orm.utils

import std.`unsafe`.Pointer
import std.time.DateTime
import std.collections.Array
import std.collections.Dictionary
import std.io.File
import std.io.IOException
import std.fs
import std.convert.toString

/// Configuration Management System
/// Provides centralized configuration loading and management for UMI-ORM
public class ConfigManager {
    private let config: Dictionary<String, Any>
    private let configPath: String
    private let watchers: Array<ConfigWatcher>
    
    public init(configPath: String? = None) {
        let defaultPath = "umi-orm.config.json"
        self.configPath = configPath ?? defaultPath
        self.config = Dictionary<String, Any>()
        self.watchers = Array<ConfigWatcher>()
        
        loadConfig()
    }
    
    /// Load configuration from file
    public func loadConfig(): Unit {
        try {
            let file = File(self.configPath)
            if (file.exists()) {
                let content = file.readToString()
                self.config = parseJsonConfig(content: content)
            } else {
                // Create default config if file doesn't exist
                createDefaultConfig()
            }
        } catch (e: IOException) {
            throw ConfigError(
                path: self.configPath, 
                operation: "load", 
                message: "Failed to load configuration file: ${e.message}",
                innerError: e
            )
        }
    }
    
    /// Get configuration value by key with type checking
    public func get<T>(key: String, defaultValue: T): T {
        if (config.hasKey(key)) {
            let value = config[key]
            return convertValue<T>(value: value) ?? defaultValue
        }
        return defaultValue
    }
    
    /// Get nested configuration value using dot notation (e.g., "database.host")
    public func getNested<T>(key: String, defaultValue: T): T {
        let keys = key.split(".")
        var current: Any? = config
        
        for (k in keys) {
            if (current is Dictionary<String, Any>) {
                let dict = current as! Dictionary<String, Any>
                current = dict[k]
            } else {
                return defaultValue
            }
        }
        
        return convertValue<T>(value: current) ?? defaultValue
    }
    
    /// Set configuration value
    public func set(key: String, value: Any): Unit {
        config[key] = value
        notifyWatchers(key: key, value: value)
    }
    
    /// Set nested configuration value using dot notation
    public func setNested(key: String, value: Any): Unit {
        let keys = key.split(".")
        var current: Dictionary<String, Any> = config
        
        for (i in 0..(keys.size - 1)) {
            let k = keys[i]
            if (!current.hasKey(k)) {
                current[k] = Dictionary<String, Any>()
            }
            current = current[k] as! Dictionary<String, Any>
        }
        
        current[keys[keys.size - 1]] = value
        notifyWatchers(key: key, value: value)
    }
    
    /// Save configuration to file
    public func save(): Unit {
        try {
            let file = File(self.configPath)
            let jsonContent = toJsonString(config: config)
            file.writeFromString(jsonContent)
        } catch (e: IOException) {
            throw ConfigError(
                path: self.configPath,
                operation: "save",
                message: "Failed to save configuration file: ${e.message}",
                innerError: e
            )
        }
    }
    
    /// Add configuration change watcher
    public func addWatcher(watcher: ConfigWatcher): Unit {
        watchers.append(watcher)
    }
    
    /// Get all database configurations
    public func getDatabaseConfigs(): Array<DatabaseConfigWrapper> {
        var configs = Array<DatabaseConfigWrapper>()
        let dbConfigs = getNested(key: "databases", defaultValue: Dictionary<String, Any>())
        
        for ((name, dbConfig) in dbConfigs) {
            if (dbConfig is Dictionary<String, Any>) {
                let dict = dbConfig as! Dictionary<String, Any>
                configs.append(DatabaseConfigWrapper(name: name, config: dict))
            }
        }
        
        return configs
    }
    
    /// Get active database configuration
    public func getActiveDatabaseConfig(): DatabaseConfigWrapper? {
        let activeName = get(key: "database.active", defaultValue: "")
        let dbConfigs = getDatabaseConfigs()
        
        for (config in dbConfigs) {
            if (config.name == activeName) {
                return config
            }
        }
        
        return dbConfigs.first // Return first if no active config specified
    }
    
    /// Get sync configurations
    public func getSyncConfigs(): Array<SyncConfigWrapper> {
        var configs = Array<SyncConfigWrapper>()
        let syncConfigs = getNested(key: "sync", defaultValue: Dictionary<String, Any>())
        
        for ((name, syncConfig) in syncConfigs) {
            if (syncConfig is Dictionary<String, Any>) {
                let dict = syncConfig as! Dictionary<String, Any>
                configs.append(SyncConfigWrapper(name: name, config: dict))
            }
        }
        
        return configs
    }
    
    // Private methods
    
    private func parseJsonConfig(content: String): Dictionary<String, Any> {
        // Simple JSON parser for configuration
        // In production, use a proper JSON library
        try {
            return parseJson(content: content) as! Dictionary<String, Any>
        } catch {
            return Dictionary<String, Any>()
        }
    }
    
    private func toJsonString(config: Dictionary<String, Any>): String {
        // Simple JSON serializer for configuration
        // In production, use a proper JSON library
        var result = "{\n"
        let entries = Array<String>()
        
        for ((key, value) in config) {
            entries.append("  \"${key}\": ${stringRepresentation(value: value)}")
        }
        
        result += entries.join(",\n")
        result += "\n}"
        
        return result
    }
    
    private func stringRepresentation(value: Any): String {
        match (value) {
            case String(s) => "\"${s}\""
            case Dictionary(d) => {
                var result = "{"
                let entries = Array<String>()
                for ((k, v) in d) {
                    entries.append("\"${k}\": ${stringRepresentation(value: v)}")
                }
                result += entries.join(",")
                result += "}"
                result
            }
            case Array(a) => {
                var result = "["
                let items = a.map { item -> stringRepresentation(value: item) }
                result += items.join(",")
                result += "]"
                result
            }
            case _ => toString(value)
        }
    }
    
    private func convertValue<T>(value: Any?): T? {
        if (value == None) {
            return None
        }
        
        match (T) {
            case String => value as? String
            case Int32 => value as? Int32
            case Int64 => value as? Int64
            case Float64 => value as? Float64
            case Bool => value as? Bool
            case Dictionary<String, Any> => value as? Dictionary<String, Any>
            case Array<Any> => value as? Array<Any>
            case _ => None
        }
    }
    
    private func createDefaultConfig(): Unit {
        config = Dictionary<String, Any>()
        
        // Default database configuration
        let defaultDb = Dictionary<String, Any>()
        defaultDb["type"] = "SQLite"
        defaultDb["host"] = "localhost"
        defaultDb["port"] = 0
        defaultDb["database"] = "umi_orm.db"
        defaultDb["username"] = ""
        defaultDb["password"] = ""
        defaultDb["poolSize"] = 10
        defaultDb["options"] = Dictionary<String, Any>()
        
        let databases = Dictionary<String, Any>()
        databases["default"] = defaultDb
        
        config["databases"] = databases
        config["database"] = Dictionary<String, Any>()
        config["database"]["active"] = "default"
        
        // Default logging configuration
        let logging = Dictionary<String, Any>()
        logging["level"] = "INFO"
        logging["file"] = "umi-orm.log"
        logging["console"] = true
        logging["rotation"] = "daily"
        
        config["logging"] = logging
        
        // Default sync configuration
        let sync = Dictionary<String, Any>()
        sync["defaultStrategy"] = "lastWriteWins"
        sync["batchSize"] = 1000
        sync["retryAttempts"] = 3
        sync["timeout"] = 30 // seconds
        
        config["sync"] = sync
        
        // Default security configuration
        let security = Dictionary<String, Any>()
        security["jwtSecret"] = "default-secret-change-in-production"
        security["jwtExpiration"] = 3600 // seconds
        security["bcryptRounds"] = 12
        
        config["security"] = security
        
        // Save default configuration
        save()
    }
    
    private func notifyWatchers(key: String, value: Any): Unit {
        for (watcher in watchers) {
            watcher.onConfigChanged(key: key, value: value)
        }
    }
}

/// Configuration Error
/// Thrown when configuration operations fail
public class ConfigError : UMIError {
    public let path: String
    public let operation: String
    
    public init(path: String, operation: String, message: String, innerError: Exception? = None) {
        let details = Dictionary<String, String>()
        details["path"] = path
        details["operation"] = operation
        
        super(code: "CONFIG_ERROR", message: message, details: details, innerError: innerError as? UMIError)
    }
}

/// Configuration Watcher Interface
/// Allows components to react to configuration changes
public interface ConfigWatcher {
    func onConfigChanged(key: String, value: Any): Unit
}

/// Database Configuration Wrapper
/// Helper class for database configurations
public class DatabaseConfigWrapper {
    public let name: String
    public let config: Dictionary<String, Any>
    
    public init(name: String, config: Dictionary<String, Any>) {
        self.name = name
        self.config = config
    }
    
    public func getType(): String {
        return config["type"] as? String ?? "SQLite"
    }
    
    public func getHost(): String {
        return config["host"] as? String ?? "localhost"
    }
    
    public func getPort(): Int32 {
        return config["port"] as? Int32 ?? 0
    }
    
    public func getDatabase(): String {
        return config["database"] as? String ?? "umi_orm.db"
    }
    
    public func getUsername(): String {
        return config["username"] as? String ?? ""
    }
    
    public func getPassword(): String {
        return config["password"] as? String ?? ""
    }
    
    public func getPoolSize(): Int32 {
        return config["poolSize"] as? Int32 ?? 10
    }
    
    public func getOptions(): Dictionary<String, Any> {
        return config["options"] as? Dictionary<String, Any> ?? Dictionary<String, Any>()
    }
}

/// Sync Configuration Wrapper
/// Helper class for sync configurations
public class SyncConfigWrapper {
    public let name: String
    public let config: Dictionary<String, Any>
    
    public init(name: String, config: Dictionary<String, Any>) {
        self.name = name
        self.config = config
    }
    
    public func getStrategy(): String {
        return config["strategy"] as? String ?? "lastWriteWins"
    }
    
    public func getBatchSize(): Int32 {
        return config["batchSize"] as? Int32 ?? 1000
    }
    
    public func getRetryAttempts(): Int32 {
        return config["retryAttempts"] as? Int32 ?? 3
    }
    
    public func getTimeout(): Int32 {
        return config["timeout"] as? Int32 ?? 30
    }
}

/// Global configuration instance
public var globalConfig: ConfigManager = ConfigManager()
