package umi.models
// PushOptions model
// Represents additional push operation options matching Prisma parameters

class PushOptions {
    var schemaFile: String?           // Path to schema file (default: schema.prisma)
    var url: String?                  // Database URL (overrides datasource in schema)
    var force: Bool                   // Force push without confirmation
    var skipGenerate: Bool            // Skip triggering generate
    var acceptDataLoss: Bool          // Accept potential data loss
    var verbose: Bool                 // Enable verbose logging
    var help: Bool                    // Show help message

    new () {
        // Initialize with default values
        this.force = false
        this.skipGenerate = false
        this.acceptDataLoss = false
        this.verbose = false
        this.help = false
    }

    // Validation method to check if push options are valid
    func validate(): Bool {
        // Parameters must match Prisma's db push command options
        // Check schema file extension if provided
        if (this.schemaFile != null) {
            if (!this.schemaFile!.endsWith(".prisma") && 
                !this.schemaFile!.endsWith(".umi")) {
                return false
            }
        }
        
        // If URL is provided, check if it's properly formatted
        if (this.url != null) {
            if (!this.isValidDatabaseUrl(this.url!)) {
                return false
            }
        }
        
        // Check for logical consistency between options
        // For example, if acceptDataLoss is true, that's valid
        // If force is true, that's valid for bypassing checks
        
        return true
    }
    
    // Check if a database URL is valid
    private func isValidDatabaseUrl(url: String): Bool {
        // Basic validation for common database URL formats
        return url.startsWith("postgresql://") || 
               url.startsWith("mysql://") || 
               url.startsWith("sqlite:") ||
               url.startsWith("file:") ||
               url.startsWith("sqlserver://") ||
               url.startsWith("jdbc:") ||
               url.startsWith("env(")  // For environment variable references
    }
    
    // Set schema file path
    func setSchemaFile(path: String): PushOptions {
        this.schemaFile = path
        return this
    }
    
    // Set database URL
    func setUrl(url: String): PushOptions {
        this.url = url
        return this
    }
    
    // Set force option
    func setForce(force: Bool): PushOptions {
        this.force = force
        return this
    }
    
    // Set skipGenerate option
    func setSkipGenerate(skipGenerate: Bool): PushOptions {
        this.skipGenerate = skipGenerate
        return this
    }
    
    // Set acceptDataLoss option
    func setAcceptDataLoss(acceptDataLoss: Bool): PushOptions {
        this.acceptDataLoss = acceptDataLoss
        return this
    }
    
    // Set verbose option
    func setVerbose(verbose: Bool): PushOptions {
        this.verbose = verbose
        return this
    }
    
    // Set help option
    func setHelp(help: Bool): PushOptions {
        this.help = help
        return this
    }
    
    // Get options as command line string format (for reference)
    func toCommandLineString(): String {
        var options = ""
        
        if (this.schemaFile != null) {
            options += " --schema " + this.schemaFile!
        }
        
        if (this.url != null) {
            options += " --url " + this.url!
        }
        
        if (this.force) {
            options += " --force"
        }
        
        if (this.skipGenerate) {
            options += " --skip-generate"
        }
        
        if (this.acceptDataLoss) {
            options += " --accept-data-loss"
        }
        
        if (this.verbose) {
            options += " --verbose"
        }
        
        if (this.help) {
            options += " --help"
        }
        
        return options.trim()
    }
    
    // Check if these options match Prisma's default behavior
    func isDefault(): Bool {
        return !this.force && !this.skipGenerate && !this.acceptDataLoss && 
               !this.verbose && !this.help && this.schemaFile == null && this.url == null
    }
    
    // Create a copy of these options
    func copy(): PushOptions {
        var copy = new PushOptions()
        copy.schemaFile = this.schemaFile
        copy.url = this.url
        copy.force = this.force
        copy.skipGenerate = this.skipGenerate
        copy.acceptDataLoss = this.acceptDataLoss
        copy.verbose = this.verbose
        copy.help = this.help
        return copy
    }
    
    // Check if the options indicate a potentially destructive operation
    func hasPotentiallyDestructiveOptions(): Bool {
        // Operations that might cause data loss or significant changes
        return this.force || this.acceptDataLoss
    }
    
    // Check if user will be prompted for confirmation (opposite of force)
    func requiresConfirmation(): Bool {
        return !this.force
    }
    
    // Merge with another PushOptions object (this one takes precedence)
    func merge(other: PushOptions): PushOptions {
        var result = this.copy()
        
        if (result.schemaFile == null && other.schemaFile != null) {
            result.schemaFile = other.schemaFile
        }
        
        if (result.url == null && other.url != null) {
            result.url = other.url
        }
        
        // For boolean flags, use OR operation (if either is true, result is true)
        result.force = result.force || other.force
        result.skipGenerate = result.skipGenerate || other.skipGenerate
        result.acceptDataLoss = result.acceptDataLoss || other.acceptDataLoss
        result.verbose = result.verbose || other.verbose
        result.help = result.help || other.help
        
        return result
    }
}