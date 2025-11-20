// Pull Command Implementation
// Implements the umi-orm pull command with Prisma-compatible parameters

import io.File
import os.Args

class PullCommand {
    
    // Execute the pull command with provided arguments
    func execute(args: [String]): CommandResult {
        console.log("Introspecting...")
        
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
            
            // Validate options for Prisma compatibility
            var validation = this.validateOptions(options)
            var prismaValidation = this.validatePrismaCompatibility(options)

            // Combine validation results
            validation.addAll(prismaValidation)
            if (!validation.errors.isEmpty()) {
                for (error in validation.errors) {
                    console.error("Validation Error: " + error)
                }
                return new CommandResult(2, "Invalid arguments: " + validation.errors.join(", "))
            }

            // Log warnings if in verbose mode
            if (options.verbose && !validation.warnings.isEmpty()) {
                for (warning in validation.warnings) {
                    console.warn("Validation Warning: " + warning)
                }
            }

            // Perform the schema extraction
            var extractionService = new SchemaExtractionService()
            var models = extractionService.extractSchema(connection, options)
            if (models == null) {
                return new CommandResult(4, "Schema generation error: Failed to extract database schema")
            }

            // Create a datasource from connection
            var provider = this.getPrismaProviderForDbType(connection.databaseType)
            var datasource = new PrismaDatasourceDefinition("db", provider, connection.connectionString)

            // Generate the schema
            var generator = new SchemaGenerator()
            var schemaDef = new PrismaCompatibleSchemaDefinition(
                options.schemaFile ?: "schema.prisma",
                "",  // Will be filled by generator
                datetime.now(),
                models,
                datasource
            )

            var schemaContent = generator.generateSchema(models, datasource)
            schemaDef.content = schemaContent

            // Validate the generated schema for Prisma compatibility
            var schemaValidator = new SchemaValidator()
            var schemaValidationResult = schemaValidator.validatePrismaCompatibility(schemaDef)
            if (!schemaValidationResult.errors.isEmpty()) {
                if (options.force) {
                    console.warn("Schema validation issues found, but proceeding due to --force flag:")
                    for (error in schemaValidationResult.errors) {
                        console.warn("  - " + error)
                    }
                } else {
                    console.error("Schema validation failed for Prisma compatibility:")
                    for (error in schemaValidationResult.errors) {
                        console.error("  - " + error)
                    }
                    return new CommandResult(5, "Schema compatibility validation failed")
                }
            }
            
            // Handle output based on options
            if (options.print) {
                // Print schema to stdout instead of file
                console.log(schemaContent)
            } else {
                // Write schema to file
                var outputPath = options.schemaFile ?: "schema.prisma"
                try {
                    File.writeText(outputPath, schemaContent)
                } catch (e) {
                    return new CommandResult(4, "Cannot write to schema file - " + e.message())
                }
            }
            
            console.log("Introspection finished & prisma schema file was updated.")
            return new CommandResult(0, "Schema successfully pulled from database")
        } catch (e) {
            console.error("Error during pull operation: " + e.message())
            return new CommandResult(1, "General error: " + e.message())
        }
    }
    
    // Parse command line arguments into PullOptions
    private func parseArguments(args: [String]): PullOptions? {
        var options = new PullOptions()

        // If no arguments provided, use defaults (this allows for simple usage like 'umi-orm pull')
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
                    case "print":
                        options.setPrint(true)
                        break
                    case "composite-type-depth":
                        if (i + 1 < args.length()) {
                            try {
                                var depth = Int.parseInt(args[i + 1])
                                options.setCompositeTypeDepth(depth)
                                i++  // Skip the next argument as it's the value
                            } catch (e) {
                                console.error("Error: --composite-type-depth requires a numeric argument")
                                return null
                            }
                        } else {
                            console.error("Error: --composite-type-depth requires an argument")
                            return null
                        }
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
                                case "composite-type-depth":
                                    try {
                                        var depth = Int.parseInt(optionValue)
                                        options.setCompositeTypeDepth(depth)
                                    } catch (e) {
                                        console.error("Error: --composite-type-depth requires a numeric value")
                                        return null
                                    }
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
                        // Handle combined short options like -abc (though not common for this tool)
                        // Or short options with values like -s file.prisma
                        if (shortOption.length() == 1) {
                            // This is a single character option that might take an argument
                            switch (shortOption) {
                                case "s":  // -s for schema
                                    if (i + 1 < args.length()) {
                                        options.setSchemaFile(args[i + 1])
                                        i++  // Skip the next argument as it's the value
                                    } else {
                                        console.error("Error: -s requires an argument")
                                        return null
                                    }
                                    break
                                case "u":  // -u for url
                                    if (i + 1 < args.length()) {
                                        options.setUrl(args[i + 1])
                                        i++  // Skip the next argument as it's the value
                                    } else {
                                        console.error("Error: -u requires an argument")
                                        return null
                                    }
                                    break
                                default:
                                    console.warn("Unknown short option: -" + shortOption)
                                    return null
                            }
                        } else {
                            // Multiple combined flags like -abc
                            for (ch in shortOption) {
                                switch (ch) {
                                    case "h":
                                        options.setHelp(true)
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
    private func getDatabaseConnection(options: PullOptions): DatabaseConnection? {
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
    
    // Get Prisma provider for database type
    private func getPrismaProviderForDbType(dbType: String): String {
        var lowerType = dbType.toLowerCase()
        
        switch (lowerType) {
            case "postgresql":
            case "postgres":
                return "postgresql"
            case "mysql":
                return "mysql"
            case "sqlite":
                return "sqlite"
            case "sqlserver":
            case "mssql":
                return "sqlserver"
            case "oracle":
                return "oracle"
            default:
                // Default to postgresql for unknown types
                return "postgresql"
        }
    }
    
    // Show help message
    private func showHelp() {
        var helpText = """
        Introspect a database and save the model into the Prisma schema under the primary datasource.

        Usage

          umi-orm pull [flags] [options]

        Flags

          --force   Ignore the Prisma schema, pull the whole database
          --print   Print the introspected Prisma schema to the stdout
          -h, --help  Display this help message

        Options

          --schema <path>                           Path to schema file to introspect to
          --composite-type-depth <num>              Set the introspection depth for composite types (0 to disable) (default: unlimited)
          --schemas [items...]                      Specify which database schemas to introspect. For multiple schemas, pass the option multiple times: --schemas public --schemas internal
        """

        console.log(helpText)
    }
    
    // Validate pull options for Prisma compatibility
    private func validateOptions(options: PullOptions): ValidationResult {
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

        // Validate composite type depth
        if (options.compositeTypeDepth != null && options.compositeTypeDepth! < 0) {
            errors.add("Composite type depth cannot be negative")
        }

        // Validate Prisma compatibility of options
        var prismaArgs = PrismaCompatibilityUtils.getPrismaPullArguments()

        // This validation is more about ensuring options align with Prisma behavior
        if (options.print && options.schemaFile != null && !options.force) {
            // When printing to stdout, the schema file parameter is less relevant
            // unless force is used to override
            warnings.add("--print and --schema used together; schema file will be ignored when printing to stdout")
        }

        // If force is used, make sure it aligns with Prisma's behavior
        if (options.force) {
            // In Prisma, --force bypasses some safety checks
            // We'll just log this for now, as the actual implementation depends on the context
        }

        return new ValidationResult(errors, warnings)
    }

    // Validate Prisma compatibility of parameters
    private func validatePrismaCompatibility(options: PullOptions): ValidationResult {
        var errors: [String] = []
        var warnings: [String] = []

        var prismaArgs = PrismaCompatibilityUtils.getPrismaPullArguments()

        // In a full implementation, we would validate that all provided options
        // are compatible with Prisma's command-line interface
        // For now, we'll just check a few key compatibility points

        if (options.compositeTypeDepth != null && options.compositeTypeDepth! > 10) {
            // Prisma has practical limits for composite type depth
            warnings.add("Composite type depth greater than 10 may not be supported by all databases")
        }

        // Check if schema file exists when not using --print
        if (!options.print && options.schemaFile != null && !File.exists(options.schemaFile!)) {
            // If the schema file doesn't exist but is specified, it's likely a user error
            // However, Prisma allows creating new files, so we'll make this a warning
            warnings.add("Schema file does not exist: " + options.schemaFile! +
                        ". A new file will be created.")
        }

        // Check for potential data loss situations
        if (!options.force && options.schemaFile != null && File.exists(options.schemaFile!)) {
            // The file exists and force was not specified
            // This is normal behavior in Prisma, so no error needed here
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
    
    // Execute pull command with default arguments (for testing purposes)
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