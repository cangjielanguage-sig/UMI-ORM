// PullOptions model
// Represents additional pull operation options matching Prisma parameters

class PullOptions {
    var schemaFile: String?           // Path to schema file (default: schema.prisma)
    var url: String?                  // Database URL (overrides datasource in schema)
    var force: Bool                   // Force pull even with warnings
    var print: Bool                   // Print the schema to stdout instead of writing to file
    var compositeTypeDepth: Int?      // Set the introspection depth for composite types (0 to disable) (default: unlimited)
    var verbose: Bool                 // Enable verbose logging
    var help: Bool                    // Show help message

    new () {
        // Initialize with default values
        this.force = false
        this.print = false
        this.verbose = false
        this.help = false
    }

    // Validation method to check if pull options are valid
    func validate(): Bool {
        // Parameters must match Prisma's db pull command options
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
        
        // Composite type depth should be >= 0 if specified
        if (this.compositeTypeDepth != null && this.compositeTypeDepth! < 0) {
            return false
        }
        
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
    func setSchemaFile(path: String): PullOptions {
        this.schemaFile = path
        return this
    }
    
    // Set database URL
    func setUrl(url: String): PullOptions {
        this.url = url
        return this
    }
    
    // Set force option
    func setForce(force: Bool): PullOptions {
        this.force = force
        return this
    }
    
    // Set print option
    func setPrint(print: Bool): PullOptions {
        this.print = print
        return this
    }
    
    // Set composite type depth
    func setCompositeTypeDepth(depth: Int): PullOptions {
        this.compositeTypeDepth = depth
        return this
    }
    
    // Set verbose option
    func setVerbose(verbose: Bool): PullOptions {
        this.verbose = verbose
        return this
    }
    
    // Set help option
    func setHelp(help: Bool): PullOptions {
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
        
        if (this.print) {
            options += " --print"
        }
        
        if (this.compositeTypeDepth != null) {
            options += " --composite-type-depth " + this.compositeTypeDepth!.toString()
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
        return !this.force && !this.print && !this.verbose && !this.help && 
               this.schemaFile == null && this.url == null && this.compositeTypeDepth == null
    }
    
    // Create a copy of these options
    func copy(): PullOptions {
        var copy = new PullOptions()
        copy.schemaFile = this.schemaFile
        copy.url = this.url
        copy.force = this.force
        copy.print = this.print
        copy.compositeTypeDepth = this.compositeTypeDepth
        copy.verbose = this.verbose
        copy.help = this.help
        return copy
    }
}