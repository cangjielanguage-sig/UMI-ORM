package umi.models
// DatabaseConnection model
// Represents the connection configuration needed to access a database

class DatabaseConnection {
    var connectionString: String     // The database connection string
    var host: String?               // Database host address
    var port: Int?                  // Database port number
    var username: String?           // Database username
    var password: SecurePassword?   // Database password (secure storage)
    var databaseName: String?       // Name of the specific database
    var databaseType: String        // Type of database (PostgreSQL, MySQL, SQLite, SQL Server, Oracle)
    var sslEnabled: Bool?           // Whether SSL is enabled for connection

    new (connectionString: String, databaseType: String) {
        this.connectionString = connectionString
        this.databaseType = databaseType
        
        // Initialize with defaults
        this.host = null
        this.port = null
        this.username = null
        this.password = null
        this.databaseName = null
        this.sslEnabled = false
    }

    // Validation method to check if database connection is valid
    func validate(): Bool {
        // connectionString must follow standard database connection URI format
        if (this.connectionString.isEmpty()) {
            return false
        }
        
        // Basic validation for connection string format based on database type
        if (!this.isValidConnectionStringFormat()) {
            return false
        }
        
        // port must be between 1 and 65535 if specified
        if (this.port != null && (this.port! < 1 || this.port! > 65535)) {
            return false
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
        switch (this.databaseType.toLowerCase()) {
            case "postgresql":
                return this.connectionString.startsWith("postgresql://") || 
                       this.connectionString.startsWith("postgres://")
            case "mysql":
                return this.connectionString.startsWith("mysql://")
            case "sqlite":
                return this.connectionString.startsWith("file:") || 
                       this.connectionString.endsWith(".db") ||
                       this.connectionString.endsWith(".sqlite") ||
                       this.connectionString.endsWith(".sqlite3")
            case "sqlserver":
                return this.connectionString.startsWith("sqlserver://") ||
                       this.connectionString.startsWith("jdbc:sqlserver:")
            case "oracle":
                return this.connectionString.startsWith("oracle:") ||
                       this.connectionString.startsWith("jdbc:oracle:")
            default:
                return false
        }
    }
    
    // Helper method to check if database type is supported
    private func isSupportedDatabaseType(dbType: String): Bool {
        var supportedTypes = ["postgresql", "mysql", "sqlite", "sqlserver", "oracle", 
                              "PostgreSQL", "MySQL", "SQLite", "SQLServer", "Oracle"]
        return supportedTypes.contains(dbType)
    }
    
    // Parse the connection string to extract components
    func parseConnectionString() {
        // For SQLite, extract database file path
        if (this.databaseType.toLowerCase() == "sqlite") {
            this.parseSQLiteConnectionString()
            return
        }
        
        // For other database types, use standard URL parsing
        this.parseStandardConnectionString()
    }
    
    // Parse SQLite connection string
    private func parseSQLiteConnectionString() {
        if (this.connectionString.startsWith("file:")) {
            this.databaseName = this.connectionString.substring(5)  // Remove "file:" prefix
        } else {
            this.databaseName = this.connectionString
        }
    }
    
    // Parse standard connection string (PostgreSQL, MySQL, etc.)
    private func parseStandardConnectionString() {
        // This is a simplified version - in practice you'd want a more robust URL parser
        var connectionStringLower = this.connectionString.toLowerCase()
        
        if (connectionStringLower.contains("://")) {
            var protocolEndIndex = this.connectionString.indexOf("://")
            var afterProtocol = this.connectionString.substring(protocolEndIndex + 3)
            
            if (afterProtocol.contains("@")) {
                // Format: protocol://user:pass@host:port/database
                this.parseConnectionStringWithAuth(afterProtocol)
            } else {
                // Format: protocol://host:port/database
                this.parseConnectionStringWithoutAuth(afterProtocol)
            }
        }
    }
    
    // Parse connection string with authentication
    private func parseConnectionStringWithAuth(afterProtocol: String) {
        var atIndex = afterProtocol.lastIndexOf("@")
        var authPart = afterProtocol.substring(0, atIndex)
        var hostPart = afterProtocol.substring(atIndex + 1)
        
        // Extract auth
        if (authPart.contains(":")) {
            var colonIndex = authPart.indexOf(":")
            this.username = authPart.substring(0, colonIndex)
            this.password = new SecurePassword(authPart.substring(colonIndex + 1))
        } else {
            this.username = authPart
        }
        
        // Extract host, port, database
        this.parseHostPart(hostPart)
    }
    
    // Parse connection string without authentication
    private func parseConnectionStringWithoutAuth(afterProtocol: String) {
        if (afterProtocol.contains("/")) {
            var slashIndex = afterProtocol.indexOf("/")
            var hostPortPart = afterProtocol.substring(0, slashIndex)
            this.databaseName = afterProtocol.substring(slashIndex + 1)
            
            this.parseHostPortPart(hostPortPart)
        } else {
            this.parseHostPortPart(afterProtocol)
        }
    }
    
    // Parse host part to extract host, port, and database name
    private func parseHostPart(hostPart: String) {
        if (hostPart.contains("/")) {
            var slashIndex = hostPart.indexOf("/")
            var hostPortPart = hostPart.substring(0, slashIndex)
            this.databaseName = hostPart.substring(slashIndex + 1)
            
            this.parseHostPortPart(hostPortPart)
        } else {
            this.parseHostPortPart(hostPart)
        }
    }
    
    // Parse host and port part
    private func parseHostPortPart(hostPortPart: String) {
        if (hostPortPart.contains(":")) {
            var colonIndex = hostPortPart.indexOf(":")
            this.host = hostPortPart.substring(0, colonIndex)
            this.port = Int.parseInt(hostPortPart.substring(colonIndex + 1))
        } else {
            this.host = hostPortPart
        }
    }
    
    // Get the connection URL without sensitive information for logging
    func getSafeConnectionUrl(): String {
        if (!(this.connectionString.contains(this.username!) && this.username != null)) {
            return this.connectionString
        }
        
        // Replace username:password with ***:*** in connection string
        var safeUrl = this.connectionString
        
        if (this.password != null) {
            safeUrl = this.maskAuthPart(safeUrl)
        } else if (this.username != null) {
            // Just mask username if no password
            safeUrl = this.connectionString.replace(this.username!, "***")
        }
        
        return safeUrl
    }
    
    // Mask the authentication part of the connection string
    private func maskAuthPart(safeUrl: String): String {
        var resultUrl = safeUrl
        
        // Find and mask the auth part
        var protocolEndIndex = this.connectionString.indexOf("://")
        if (protocolEndIndex == -1) {
            return resultUrl
        }
        
        var authStartIndex = protocolEndIndex + 3
        var atIndex = this.connectionString.indexOf("@", authStartIndex)
        if (atIndex == -1) {
            return resultUrl
        }
        
        var authPart = this.connectionString.substring(authStartIndex, atIndex)
        resultUrl = this.connectionString.replace(authPart, "***:***")
        
        return resultUrl
    }
}