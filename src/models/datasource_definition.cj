package umi.models
// PrismaDatasourceDefinition model
// Represents the datasource configuration in Prisma schema format

class PrismaDatasourceDefinition {
    var name: String      // Name of the datasource (typically "db")
    var provider: String  // Database provider (postgresql, mysql, sqlite, sqlserver)
    var url: String       // Database connection URL (can be env var reference)
    var shadowDatabaseUrl: String?  // Shadow database URL for migrations

    new (name: String, provider: String, url: String) {
        this.name = name
        this.provider = provider
        this.url = url
        
        // Initialize with defaults
        this.shadowDatabaseUrl = null
    }

    // Validation method to check if datasource definition is valid
    func validate(): Bool {
        // name must be "db" (standard Prisma convention)
        // Note: While "db" is standard, we'll allow other names as Prisma supports them
        if (this.name.isEmpty()) {
            return false
        }
        
        // provider must be one of the supported Prisma database providers
        var supportedProviders = [
            "postgresql", "mysql", "sqlite", "sqlserver", "mongodb", "cockroachdb"
        ]
        var isSupported = false
        for (provider in supportedProviders) {
            if (this.provider.toLowerCase() == provider) {
                isSupported = true
                break
            }
        }
        
        if (!isSupported) {
            return false
        }
        
        // url must follow Prisma connection string format
        if (this.url.isEmpty()) {
            return false
        }
        
        // Check if URL is in proper format (starts with a protocol or env() reference)
        if (!this.url.toLowerCase().startsWith("env(") && 
            !this.url.contains("://")) {
            // If it's not an environment variable reference and doesn't have a protocol,
            // it's likely not a valid database URL
            return false
        }
        
        // If shadow database URL is provided, validate it too
        if (this.shadowDatabaseUrl != null) {
            if (this.shadowDatabaseUrl!.isEmpty()) {
                return false
            }
            
            if (!this.shadowDatabaseUrl!.toLowerCase().startsWith("env(") && 
                !this.shadowDatabaseUrl!.contains("://")) {
                return false
            }
        }
        
        return true
    }
    
    // Get the provider in lowercase for consistent comparison
    func getProviderLower(): String {
        return this.provider.toLowerCase()
    }
    
    // Check if this is a specific provider
    func isProvider(providerName: String): Bool {
        return this.provider.toLowerCase() == providerName.toLowerCase()
    }
    
    // Check if URL is an environment variable reference
    func isUrlFromEnv(): Bool {
        return this.url.toLowerCase().startsWith("env(") && this.url.endsWith(")")
    }
    
    // Get the environment variable name if URL is an env reference
    func getEnvVarName(): String? {
        if (this.isUrlFromEnv()) {
            return this.url.substring(4, this.url.length() - 1)  // Remove "env(" and ")"
        }
        return null
    }
    
    // Update shadow database URL
    func setShadowDatabaseUrl(url: String) {
        this.shadowDatabaseUrl = url
    }
    
    // Get a string representation of the datasource
    func toString(): String {
        var result = "datasource " + this.name + " {\n"
        result += "  provider = \"" + this.provider + "\"\n"
        result += "  url      = \"" + this.url + "\"\n"
        
        if (this.shadowDatabaseUrl != null) {
            result += "  shadowDatabaseUrl = \"" + this.shadowDatabaseUrl! + "\"\n"
        }
        
        result += "}"
        return result
    }
}