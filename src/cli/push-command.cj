// Push Command Implementation
// Implements the umi-orm push command with Prisma-compatible parameters

import io.File
import os.Args

class PushCommand {
    
    // Execute the push command with provided arguments
    func execute(args: [String]): CommandResult {
        console.log("Pushing changes...")
        
        try {
            // Parse command line arguments
            var options = this.parseArguments(args)
            if (options == null) {
                return new CommandResult(2, "Failed to parse arguments")  // Invalid arguments
            }
            
            // If help was requested, show help and exit
            if (options.help) {
                this.showHelp()
                return new CommandResult(0, "Help displayed")
            }
            
            // Determine the database connection
            var connection = this.getDatabaseConnection(options)
            if (connection == null) {
                return new CommandResult(3, "Failed to establish database connection")
            }
            
            // Validate connection
            var introspector = new DatabaseIntrospector()
            if (!introspector.canIntrospect(connection)) {
                return new CommandResult(3, "Cannot introspect: the database is not accessible.")
            }
            
            // Load the schema from file
            var schemaPath = options.schemaFile ?: "schema.prisma"
            var schemaContent = File.readText(schemaPath)
            var parser = new SchemaParser()
            var schemaDef = parser.parseSchemaContent(schemaContent, schemaPath)
            
            if (schemaDef == null) {
                return new CommandResult(4, "Schema parsing failed: Could not parse schema file")
            }
            
            // Validate the schema
            var validator = new SchemaValidator()
            var validationResult = validator.validateSchema(schemaDef)
            if (!validationResult.isValid) {
                if (options.force) {
                    console.warn("Schema validation issues found, but proceeding due to --force flag:")
                    validationResult.printResult()
                } else {
                    console.error("Schema validation failed:")
                    validationResult.printResult()
                    return new CommandResult(4, "Schema validation failed")
                }
            }
            
            // Validate Prisma compatibility
            var prismaValidationResult = validator.validatePrismaCompatibility(schemaDef)
            if (!prismaValidationResult.isValid && !options.force) {
                console.error("Prisma compatibility validation failed:")
                for (error in prismaValidationResult.errors) {
                    console.error("  - " + error)
                }
                return new CommandResult(6, "Prisma compatibility validation failed")
            }
            
            // Apply the schema changes
            var applicationService = new SchemaApplicationService()

            // Check for destructive changes before applying
            var wouldBeDestructive = applicationService.wouldBeDestructive(connection, schemaDef, options)
            if (wouldBeDestructive && !options.acceptDataLoss && !options.force) {
                return new CommandResult(5, "Error: Migration cancelled: Potentially destructive change. Use --accept-data-loss to ignore these errors.")
            }

            // If dry run is enabled, just report what would change
            if (options.isDryRun) {
                var changes = applicationService.applySchemaDryRun(connection, schemaDef, options)
                if (changes != null) {
                    console.log("Dry run mode - would apply the following changes:")
                    for (change in changes!) {
                        console.log("  - " + change)
                    }
                    return new CommandResult(0, "Dry run completed, no changes applied")
                } else {
                    console.log("No changes would be applied")
                    return new CommandResult(0, "Dry run completed, no changes needed")
                }
            }

            // Apply the schema
            var success = applicationService.applySchema(connection, schemaDef, options)
            if (!success) {
                return new CommandResult(5, "Schema application error: Failed to apply schema changes to database")
            }
            
            // If skipGenerate is not set, trigger generate (this would be implementation specific)
            if (!options.skipGenerate) {
                // In a full implementation, this would trigger code generation
                // For now, we'll just log that generation would happen
                if (options.verbose) {
                    console.log("Generation step would be triggered (skipped in this implementation)")
                }
            }
            
            console.log("Schema has been pushed to the database.")
            return new CommandResult(0, "Schema successfully pushed to database")
        } catch (e) {
            if (e.message().contains("P1001")) {
                // Handle specific Prisma-like error codes
                return new CommandResult(3, "Error: P1001: Migration engine error: " + e.message())
            } else if (e.message().contains("P1000")) {
                return new CommandResult(3, "Error: P1000: Authentication failed against database server: " + e.message())
            } else {
                console.error("Error during push operation: " + e.message())
                return new CommandResult(1, "General error: " + e.message())
            }
        }
    }
    
    // Parse command line arguments into PushOptions
    private func parseArguments(args: [String]): PushOptions? {
        var options = new PushOptions()
        
        // If no arguments provided, use defaults (this allows for simple usage like 'umi-orm push')
        if (args.isEmpty()) {
            return options
        }
        
        var i = 0
        while (i < args.length()) {
            var arg = args[i]
            
            // Check for long-form options
            if (arg.startsWith("--")) {
                var option = arg.substring(2)  // Remove --
                
                switch (option) {
                    case "schema":
                        if (i + 1 < args.length()) {
                            options.setSchemaFile(args[i + 1])
                            i++  // Skip the next argument as it's the value
                        } else {
                            console.error("Error: --schema requires an argument")
                            return null
                        }
                        break
                    case "url":
                        if (i + 1 < args.length()) {
                            options.setUrl(args[i + 1])
                            i++  // Skip the next argument as it's the value
                        } else {
                            console.error("Error: --url requires an argument")
                            return null
                        }
                        break
                    case "force":
                        options.setForce(true)
                        break
                    case "skip-generate":
                        options.setSkipGenerate(true)
                        break
                    case "accept-data-loss":
                        options.setAcceptDataLoss(true)
                        break
                    case "verbose":
                        options.setVerbose(true)
                        break
                    case "help":
                        options.setHelp(true)
                        break
                    default:
                        // Handle options with = assignment (e.g., --schema=path/to/file.prisma)
                        if (option.contains("=")) {
                            var parts = option.split("=", 2)
                            var optionName = parts[0]
                            var optionValue = parts[1]
                            
                            switch (optionName) {
                                case "schema":
                                    options.setSchemaFile(optionValue)
                                    break
                                case "url":
                                    options.setUrl(optionValue)
                                    break
                                default:
                                    console.warn("Unknown option: --" + optionName)
                                    break
                            }
                        } else {
                            console.warn("Unknown option: --" + option)
                            return null  // Return null for unknown options
                        }
                }
            // Check for short-form options
            } else if (arg.startsWith("-")) {
                var shortOption = arg.substring(1)  // Remove -
                
                switch (shortOption) {
                    case "h":
                        options.setHelp(true)
                        break
                    default:
                        // Handle short options like -f for force, etc.
                        if (shortOption.length() == 1) {
                            switch (shortOption) {
                                case "f":  // -f for force
                                    options.setForce(true)
                                    break
                                case "v":  // -v for verbose
                                    options.setVerbose(true)
                                    break
                                default:
                                    console.warn("Unknown short option: -" + shortOption)
                                    return null
                            }
                        } else {
                            // Multiple combined flags like -fv (though not common for this tool)
                            for (ch in shortOption) {
                                switch (ch) {
                                    case "h":
                                        options.setHelp(true)
                                        break
                                    case "f":
                                        options.setForce(true)
                                        break
                                    case "v":
                                        options.setVerbose(true)
                                        break
                                    default:
                                        console.warn("Unknown short option: -" + ch)
                                        return null
                                }
                            }
                        }
                }
            } else {
                // Standalone arguments that aren't options
                console.warn("Unexpected argument (not an option): " + arg)
                return null
            }
            
            i++
        }
        
        return options
    }
    
    // Get database connection based on options
    private func getDatabaseConnection(options: PushOptions): DatabaseConnection? {
        // If URL is specified in options, use it
        if (options.url != null) {
            // Determine database type from URL
            var dbType = this.getDbTypeFromUrl(options.url!)
            return new DatabaseConnection(options.url!, dbType)
        }
        
        // If schema file is provided, try to extract connection from it
        if (options.schemaFile != null) {
            try {
                var schemaContent = File.readText(options.schemaFile!)
                var parser = new SchemaParser()
                var schemaDef = parser.parseSchemaContent(schemaContent, options.schemaFile!)
                
                if (schemaDef != null && schemaDef.datasource != null) {
                    // Extract the connection string from the datasource
                    var datasource = schemaDef.datasource
                    // For env() references, we'd need to resolve environment variables
                    // For now, using the raw URL string
                    var dbType = this.getDbTypeFromUrl(datasource.url)
                    return new DatabaseConnection(datasource.url, dbType)
                }
            } catch (e) {
                console.warn("Could not read schema file to extract connection info: " + e.message())
            }
        }
        
        // If no explicit connection is provided, check for a default schema file
        if (options.schemaFile == null) {
            var defaultSchemaFiles = ["schema.prisma", "schema.umi"]
            for (defaultFile in defaultSchemaFiles) {
                if (File.exists(defaultFile)) {
                    try {
                        var schemaContent = File.readText(defaultFile)
                        var parser = new SchemaParser()
                        var schemaDef = parser.parseSchemaContent(schemaContent, defaultFile)
                        
                        if (schemaDef != null && schemaDef.datasource != null) {
                            var datasource = schemaDef.datasource
                            var dbType = this.getDbTypeFromUrl(datasource.url)
                            return new DatabaseConnection(datasource.url, dbType)
                        }
                    } catch (e) {
                        // Continue to next default file if this one fails
                        continue
                    }
                }
            }
        }
        
        // If no connection could be determined from schema file, return null
        console.error("Could not determine database connection. Please provide a URL via --url or define it in a schema file.")
        return null
    }
    
    // Determine database type from URL
    private func getDbTypeFromUrl(url: String): String {
        if (url.startsWith("postgresql://") || url.startsWith("postgres://")) {
            return "postgresql"
        } else if (url.startsWith("mysql://")) {
            return "mysql"
        } else if (url.startsWith("sqlite:") || url.endsWith(".db") || 
                  url.endsWith(".sqlite") || url.endsWith(".sqlite3")) {
            return "sqlite"
        } else if (url.startsWith("sqlserver://") || url.startsWith("jdbc:sqlserver:")) {
            return "sqlserver"
        } else if (url.startsWith("oracle:") || url.startsWith("jdbc:oracle:")) {
            return "oracle"
        } else {
            // Default to postgresql if type cannot be determined
            return "postgresql"
        }
    }
    
    // Show help message
    private func showHelp() {
        var helpText = """
        Push the state of the Prisma schema to the database.
        This command is designed to work against a development database and is not meant to be run against a production database.

        Usage

          umi-orm push [flags] [options]

        Flags

          --force              Ignore data loss warnings
          --skip-generate      Skip triggering generators (e.g. Prisma Client)
          --accept-data-loss   Confirms non-destructive migration lost
          -h, --help            Display this help message

        Options

          --schema <path>        Path to schema file to push to database
          --url <database_url>   Connection string to use to connect to the database

        Examples

          Push the Prisma schema to the database
          $ umi-orm push

          Specify a schema
          $ umi-orm push --schema=./schema.prisma

          Specify a connection string
          $ umi-orm push --url "postgresql://user:password@localhost:5432/db"
        """

        console.log(helpText)
    }
    
    // Validate push options for Prisma compatibility
    private func validateOptions(options: PushOptions): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        // Validate schema file extension
        if (options.schemaFile != null) {
            if (!options.schemaFile!.endsWith(".prisma") && 
                !options.schemaFile!.endsWith(".umi")) {
                warnings.add("Schema file should typically have .prisma or .umi extension")
            }
        }
        
        // Validate URL format
        if (options.url != null) {
            if (!this.isValidDatabaseUrl(options.url!)) {
                errors.add("Invalid database URL format")
            }
        }
        
        // Validate Prisma compatibility of options
        var prismaArgs = PrismaCompatibilityUtils.getPrismaPushArguments()
        
        return new ValidationResult(errors, warnings)
    }
    
    // Validate Prisma compatibility of parameters
    private func validatePrismaCompatibility(options: PushOptions): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []
        
        var prismaArgs = PrismaCompatibilityUtils.getPrismaPushArguments()
        
        // Check if schema file exists when not using dry run (unless force is used)
        if (options.schemaFile != null && !File.exists(options.schemaFile!)) {
            // The file doesn't exist
            warnings.add("Schema file does not exist: " + options.schemaFile! + 
                        ". Operation may fail.")
        }
        
        // Check for consistency between options
        if (options.acceptDataLoss && !options.force) {
            // In Prisma, --accept-data-loss usually implies --force behavior
            // We'll add a warning about this potential inconsistency
            warnings.add("--accept-data-loss is set without --force, which may lead to unexpected behavior")
        }
        
        return new ValidationResult(errors, warnings)
    }
    
    // Check if a URL is a valid database URL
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
    
    // Execute push command with default arguments (for testing purposes)
    func executeDefault(): CommandResult {
        return this.execute([])
    }
}

// Result class for command execution
class CommandResult {
    var exitCode: Int
    var message: String
    
    new (exitCode: Int, message: String) {
        this.exitCode = exitCode
        this.message = message
    }
    
    func isSuccess(): Bool {
        return this.exitCode == 0
    }
    
    func getExitCode(): Int {
        return this.exitCode
    }
    
    func getMessage(): String {
        return this.message
    }
}