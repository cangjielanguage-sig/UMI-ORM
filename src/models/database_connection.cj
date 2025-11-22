package umi.models

import std.core.{String, `Int32`, `Bool`, Option}
import std.collection.{Array}

// DatabaseConnection model
// Represents the connection configuration needed to access a database

public class DatabaseConnection {
    public var connectionString: String      // The database connection string
    public var host: Option<String>          // Database host address
    public var port: Option<Int32>           // Database port number
    public var username: Option<String>      // Database username
    public var password: Option<SecurePassword>  // Database password (secure storage)
    public var databaseName: Option<String>  // Name of the specific database
    public var databaseType: String          // Type of database (PostgreSQL, MySQL, SQLite, SQL Server, Oracle)
    public var sslEnabled: Option<Bool>      // Whether SSL is enabled for connection

    public const init(connectionString: String, databaseType: String) {
        this.connectionString = connectionString
        this.databaseType = databaseType

        // Initialize with defaults
        this.host = Option<String>.None
        this.port = Option<Int32>.None
        this.username = Option<String>.None
        this.password = Option<SecurePassword>.None
        this.databaseName = Option<String>.None
        this.sslEnabled = Option<Bool>.Some(false)
    }

    // Validation method to check if database connection is valid
    public func validate(): Bool {
        // connectionString must follow standard database connection URI format
        if (this.connectionString.isEmpty()) {
            return false
        }

        // Basic validation for connection string format based on database type
        if (!this.isValidConnectionStringFormat()) {
            return false
        }

        // port must be between 1 and 65535 if specified
        match (this.port) {
            case Some(portVal) => {
                if (portVal < 1 || portVal > 65535) {
                    return false
                }
            }
            case None => ()  // No port specified, which is fine
        }

        // databaseType must be one of the supported types
        if (!this.isSupportedDatabaseType(this.databaseType)) {
            return false
        }

        return true
    }

    // Helper method to validate connection string format
    private func isValidConnectionStringFormat(): Bool {
        // Basic format check based on database type
        let dbTypeLower = this.databaseType.toAsciiLower()
        match (dbTypeLower) {
            case "postgresql" => return this.connectionString.startsWith("postgresql://") ||
                                    this.connectionString.startsWith("postgres://")
            case "mysql" => return this.connectionString.startsWith("mysql://")
            case "sqlite" => return this.connectionString.startsWith("file:") ||
                                   this.connectionString.endsWith(".db") ||
                                   this.connectionString.endsWith(".sqlite") ||
                                   this.connectionString.endsWith(".sqlite3")
            case "sqlserver" => return this.connectionString.startsWith("sqlserver://") ||
                                       this.connectionString.startsWith("jdbc:sqlserver:")
            case "oracle" => return this.connectionString.startsWith("oracle:") ||
                                   this.connectionString.startsWith("jdbc:oracle:")
            case _ => return false
        }
    }

    // Helper method to check if database type is supported
    private func isSupportedDatabaseType(dbType: String): Bool {
        let supportedTypes = [
            "postgresql", "mysql", "sqlite", "sqlserver", "oracle",
            "PostgreSQL", "MySQL", "SQLite", "SQLServer", "Oracle"
        ]
        // Check if the database type is in the supported types list
        for (supportedType in supportedTypes) {
            if (supportedType == dbType) {
                return true
            }
        }
        return false
    }

    // Parse the connection string to extract components
    public func parseConnectionString() {
        // For SQLite, extract database file path
        if (this.databaseType.toAsciiLower() == "sqlite") {
            this.parseSQLiteConnectionString()
            return
        }

        // For other database types, use standard URL parsing
        this.parseStandardConnectionString()
    }

    // Parse SQLite connection string
    private func parseSQLiteConnectionString() {
        if (this.connectionString.startsWith("file:")) {
            // Remove "file:" prefix and store as database name
            let dbName = this.connectionString[5..]
            this.databaseName = Option<String>.Some(dbName)
        } else {
            this.databaseName = Option<String>.Some(this.connectionString)
        }
    }

    // Parse standard connection string (PostgreSQL, MySQL, etc.)
    private func parseStandardConnectionString() {
        // This is a simplified version - in practice you'd want a more robust URL parser
        let connectionStringLower = this.connectionString.toAsciiLower()

        if (connectionStringLower.contains("://")) {
            let protocolEndIndex = this.connectionString.indexOf("://")
            match (protocolEndIndex) {
                case Some(index) => {
                    let afterProtocol = this.connectionString[(index + 3)..]
                    if (afterProtocol.contains("@")) {
                        // Format: protocol://user:pass@host:port/database
                        this.parseConnectionStringWithAuth(afterProtocol)
                    } else {
                        // Format: protocol://host:port/database
                        this.parseConnectionStringWithoutAuth(afterProtocol)
                    }
                }
                case None => () // No protocol found, can't parse
            }
        }
    }

    // Parse connection string with authentication
    private func parseConnectionStringWithAuth(afterProtocol: String) {
        let atIndex = afterProtocol.lastIndexOf("@")
        match (atIndex) {
            case Some(index) => {
                let authPart = afterProtocol[..index]
                let hostPart = afterProtocol[(index + 1)..]

                // Extract auth
                if (authPart.contains(":")) {
                    let colonIndex = authPart.indexOf(":")
                    match (colonIndex) {
                        case Some(colon) => {
                            let username = authPart[..colon]
                            this.username = Option<String>.Some(username)
                            let passwordStr = authPart[(colon + 1)..]
                            this.password = Option<SecurePassword>.Some(SecurePassword(passwordStr))
                        }
                        case None => {
                            this.username = Option<String>.Some(authPart)
                        }
                    }
                } else {
                    this.username = Option<String>.Some(authPart)
                }

                // Extract host, port, database
                this.parseHostPart(hostPart)
            }
            case None => () // No @ symbol found, can't parse auth
        }
    }

    // Parse connection string without authentication
    private func parseConnectionStringWithoutAuth(afterProtocol: String) {
        let slashIndex = afterProtocol.indexOf("/")
        match (slashIndex) {
            case Some(index) => {
                let hostPortPart = afterProtocol[..index]
                let dbName = afterProtocol[(index + 1)..]
                this.databaseName = Option<String>.Some(dbName)
                this.parseHostPortPart(hostPortPart)
            }
            case None => {
                this.parseHostPortPart(afterProtocol)
            }
        }
    }

    // Parse host part to extract host, port, and database name
    private func parseHostPart(hostPart: String) {
        let slashIndex = hostPart.indexOf("/")
        match (slashIndex) {
            case Some(index) => {
                let hostPortPart = hostPart[..index]
                let dbName = hostPart[(index + 1)..]
                this.databaseName = Option<String>.Some(dbName)
                this.parseHostPortPart(hostPortPart)
            }
            case None => {
                this.parseHostPortPart(hostPart)
            }
        }
    }

    // Parse host and port part
    private func parseHostPortPart(hostPortPart: String) {
        let colonIndex = hostPortPart.indexOf(":")
        match (colonIndex) {
            case Some(index) => {
                let host = hostPortPart[..index]
                let portStr = hostPortPart[(index + 1)..]
                // Assuming there's a method to parse string to Int32
                // This would need to be implemented with proper error handling
                let port = parseInt32(portStr)  // Helper function assumed to exist
                match (port) {
                    case Some(portVal) => {
                        this.host = Option<String>.Some(host)
                        this.port = Option<Int32>.Some(portVal)
                    }
                    case None => {
                        this.host = Option<String>.Some(hostPortPart)
                        this.port = Option<Int32>.None
                    }
                }
            }
            case None => {
                this.host = Option<String>.Some(hostPortPart)
                this.port = Option<Int32>.None
            }
        }
    }

    // Get the connection URL without sensitive information for logging
    public func getSafeConnectionUrl(): String {
        match (this.username) {
            case Some(usernameVal) => {
                if (this.connectionString.contains(usernameVal)) {
                    // Replace username:password with ***:*** in connection string
                    var safeUrl = this.connectionString

                    match (this.password) {
                        case Some(_) => {
                            safeUrl = this.maskAuthPart(safeUrl)
                        }
                        case None => {
                            // Just mask username if no password
                            safeUrl = this.connectionString.replace(usernameVal, "***")
                        }
                    }
                    return safeUrl
                } else {
                    return this.connectionString
                }
            }
            case None => {
                return this.connectionString
            }
        }
    }

    // Mask the authentication part of the connection string
    private func maskAuthPart(safeUrl: String): String {
        let protocolEndIndex = this.connectionString.indexOf("://")
        match (protocolEndIndex) {
            case Some(index) => {
                let authStartIndex = index + 3
                let atIndex = this.connectionString.indexOf("@", authStartIndex)
                match (atIndex) {
                    case Some(atIdx) => {
                        let authPart = this.connectionString[authStartIndex..atIdx]
                        return this.connectionString.replace(authPart, "***:***")
                    }
                    case None => {
                        return safeUrl
                    }
                }
            }
            case None => {
                return safeUrl
            }
        }
    }

    // Helper function to parse Int32 from String (placeholder implementation)
    private func parseInt32(str: String): Option<Int32> {
        // This would be implemented properly using the Cangjie standard library
        // For now, returning None as a placeholder
        Option<Int32>.None
    }
}
