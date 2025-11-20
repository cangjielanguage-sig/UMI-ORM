// Schema Extraction Service
// Unified service for extracting database schema information across different database types

class SchemaExtractionService {
    
    // Extract schema from a database connection and return Prisma-compatible models
    func extractSchema(connection: DatabaseConnection, options: PullOptions? = null): [PrismaModelDefinition]? {
        // Determine database type and use appropriate reader
        var dbType = connection.databaseType.toLowerCase()
        
        switch (dbType) {
            case "postgresql":
            case "postgres":
                return this.extractPostgreSQLSchema(connection, options)
            case "mysql":
                return this.extractMySQLSchema(connection, options)
            case "sqlite":
                return this.extractSQLiteSchema(connection, options)
            case "sqlserver":
            case "mssql":
                return this.extractSQLServerSchema(connection, options)
            case "oracle":
                return this.extractOracleSchema(connection, options)
            default:
                console.error("Unsupported database type: " + dbType)
                return null
        }
    }
    
    // Extract schema from PostgreSQL database
    private func extractPostgreSQLSchema(connection: DatabaseConnection, options: PullOptions?): [PrismaModelDefinition]? {
        var reader = new PostgreSQLSchemaReader(connection)
        var introspector = new DatabaseIntrospector()
        
        // Use the introspector to get the schema
        var models = introspector.introspectDatabase(connection, options)
        if (models == null) {
            console.error("Failed to extract schema from PostgreSQL database")
            return null
        }
        
        // Enhance models with PostgreSQL-specific information
        for (model in models) {
            this.enhanceModelWithPostgreSQLInfo(model, reader)
        }
        
        return models
    }
    
    // Extract schema from MySQL database
    private func extractMySQLSchema(connection: DatabaseConnection, options: PullOptions?): [PrismaModelDefinition]? {
        var reader = new MySQLSchemaReader(connection)
        var introspector = new DatabaseIntrospector()
        
        // Use the introspector to get the schema
        var models = introspector.introspectDatabase(connection, options)
        if (models == null) {
            console.error("Failed to extract schema from MySQL database")
            return null
        }
        
        // Enhance models with MySQL-specific information
        for (model in models) {
            this.enhanceModelWithMySQLInfo(model, reader)
        }
        
        return models
    }
    
    // Extract schema from SQLite database
    private func extractSQLiteSchema(connection: DatabaseConnection, options: PullOptions?): [PrismaModelDefinition]? {
        var reader = new SQLiteSchemaReader(connection)
        var introspector = new DatabaseIntrospector()
        
        // Use the introspector to get the schema
        var models = introspector.introspectDatabase(connection, options)
        if (models == null) {
            console.error("Failed to extract schema from SQLite database")
            return null
        }
        
        // Enhance models with SQLite-specific information
        for (model in models) {
            this.enhanceModelWithSQLiteInfo(model, reader)
        }
        
        return models
    }
    
    // Extract schema from SQL Server database
    private func extractSQLServerSchema(connection: DatabaseConnection, options: PullOptions?): [PrismaModelDefinition]? {
        var reader = new SQLServerSchemaReader(connection)
        var introspector = new DatabaseIntrospector()
        
        // Use the introspector to get the schema
        var models = introspector.introspectDatabase(connection, options)
        if (models == null) {
            console.error("Failed to extract schema from SQL Server database")
            return null
        }
        
        // Enhance models with SQL Server-specific information
        for (model in models) {
            this.enhanceModelWithSQLServerInfo(model, reader)
        }
        
        return models
    }
    
    // Extract schema from Oracle database
    private func extractOracleSchema(connection: DatabaseConnection, options: PullOptions?): [PrismaModelDefinition]? {
        var reader = new OracleSchemaReader(connection)
        var introspector = new DatabaseIntrospector()
        
        // Use the introspector to get the schema
        var models = introspector.introspectDatabase(connection, options)
        if (models == null) {
            console.error("Failed to extract schema from Oracle database")
            return null
        }
        
        // Enhance models with Oracle-specific information
        for (model in models) {
            this.enhanceModelWithOracleInfo(model, reader)
        }
        
        return models
    }
    
    // Enhance a model with PostgreSQL-specific information
    private func enhanceModelWithPostgreSQLInfo(model: PrismaModelDefinition, reader: PostgreSQLSchemaReader) {
        // Get table comment
        var tableComment = reader.getTableComment(model.name)
        if (tableComment != null) {
            model.documentation = "/// " + tableComment
        }
        
        // Enhance fields with column comments
        for (field in model.fields) {
            var columnComment = reader.getColumnComment(model.name, field.name)
            if (columnComment != null) {
                if (field.documentation == null) {
                    field.documentation = "/// " + columnComment
                } else {
                    field.documentation = field.documentation! + " | " + columnComment
                }
            }
        }
    }
    
    // Enhance a model with MySQL-specific information
    private func enhanceModelWithMySQLInfo(model: PrismaModelDefinition, reader: MySQLSchemaReader) {
        // Get table comment
        var tableComment = reader.getTableComment(model.name)
        if (tableComment != null) {
            model.documentation = "/// " + tableComment
        }
        
        // Enhance fields with column comments
        for (field in model.fields) {
            var columnComment = reader.getColumnComment(model.name, field.name)
            if (columnComment != null) {
                if (field.documentation == null) {
                    field.documentation = "/// " + columnComment
                } else {
                    field.documentation = field.documentation! + " | " + columnComment
                }
            }
        }
    }
    
    // Enhance a model with SQLite-specific information
    private func enhanceModelWithSQLiteInfo(model: PrismaModelDefinition, reader: SQLiteSchemaReader) {
        // SQLite has limited comment support, but we can add basic information
        var tableExists = reader.getTableInfo(model.name) != null
        if (tableExists) {
            // Add basic documentation that table exists
            model.documentation = "/// Table: " + model.name
        }
        
        // Enhance fields with any available information
        for (field in model.fields) {
            // For SQLite, we can add basic type information as documentation
            field.documentation = "/// SQLite column: " + field.name + " (" + field.dataType + ")"
        }
    }
    
    // Enhance a model with SQL Server-specific information
    private func enhanceModelWithSQLServerInfo(model: PrismaModelDefinition, reader: SQLServerSchemaReader) {
        // Get table comment
        var tableComment = reader.getTableComment(model.name)
        if (tableComment != null) {
            model.documentation = "/// " + tableComment
        }
        
        // Enhance fields with column comments
        for (field in model.fields) {
            var columnComment = reader.getColumnComment(model.name, field.name)
            if (columnComment != null) {
                if (field.documentation == null) {
                    field.documentation = "/// " + columnComment
                } else {
                    field.documentation = field.documentation! + " | " + columnComment
                }
            }
        }
    }
    
    // Enhance a model with Oracle-specific information
    private func enhanceModelWithOracleInfo(model: PrismaModelDefinition, reader: OracleSchemaReader) {
        // Get table comment
        var tableComment = reader.getTableComment(model.name)
        if (tableComment != null) {
            model.documentation = "/// " + tableComment
        }
        
        // Enhance fields with column comments
        for (field in model.fields) {
            var columnComment = reader.getColumnComment(model.name, field.name)
            if (columnComment != null) {
                if (field.documentation == null) {
                    field.documentation = "/// " + columnComment
                } else {
                    field.documentation = field.documentation! + " | " + columnComment
                }
            }
        }
    }
    
    // Validate if a database connection is supported
    func isDatabaseTypeSupported(connection: DatabaseConnection): Bool {
        var dbType = connection.databaseType.toLowerCase()
        var supportedTypes = ["postgresql", "postgres", "mysql", "sqlite", "sqlserver", "mssql", "oracle"]
        return supportedTypes.contains(dbType)
    }
    
    // Get database statistics for the connection
    func getDatabaseStats(connection: DatabaseConnection): DatabaseStats? {
        // Create introspector and get stats
        var introspector = new DatabaseIntrospector()
        return introspector.getDatabaseStats(connection)
    }
    
    // Extract a subset of tables from the database
    func extractSchemaForTables(connection: DatabaseConnection, tableNames: [String], 
                               options: PullOptions? = null): [PrismaModelDefinition]? {
        // Determine database type and use appropriate reader
        var dbType = connection.databaseType.toLowerCase()
        
        // For now, we'll use the generic introspector approach for all databases
        var introspector = new DatabaseIntrospector()
        var models = introspector.introspectSpecificTables(connection, tableNames, options)
        
        if (models == null) {
            console.error("Failed to extract schema for specific tables from database: " + dbType)
            return null
        }
        
        // Apply database-specific enhancements based on type
        switch (dbType) {
            case "postgresql":
            case "postgres":
                var reader = new PostgreSQLSchemaReader(connection)
                for (model in models) {
                    this.enhanceModelWithPostgreSQLInfo(model, reader)
                }
            case "mysql":
                var reader = new MySQLSchemaReader(connection)
                for (model in models) {
                    this.enhanceModelWithMySQLInfo(model, reader)
                }
            case "sqlite":
                var reader = new SQLiteSchemaReader(connection)
                for (model in models) {
                    this.enhanceModelWithSQLiteInfo(model, reader)
                }
            case "sqlserver":
            case "mssql":
                var reader = new SQLServerSchemaReader(connection)
                for (model in models) {
                    this.enhanceModelWithSQLServerInfo(model, reader)
                }
            case "oracle":
                var reader = new OracleSchemaReader(connection)
                for (model in models) {
                    this.enhanceModelWithOracleInfo(model, reader)
                }
        }
        
        return models
    }
    
    // Extract schema with progress reporting
    func extractSchemaWithProgress(connection: DatabaseConnection, 
                                  onProgress: (String, Int, Int) -> Void, 
                                  options: PullOptions? = null): [PrismaModelDefinition]? {
        var introspector = new DatabaseIntrospector()
        return introspector.introspectWithProgress(connection, onProgress, options)
    }
    
    // Test the database connection
    func testConnection(connection: DatabaseConnection): Bool {
        var dbType = connection.databaseType.toLowerCase()
        
        // Use introspector's canIntrospect method to test connection
        var introspector = new DatabaseIntrospector()
        return introspector.canIntrospect(connection)
    }
    
    // Get all table names from a database
    func getAllTableNames(connection: DatabaseConnection): [String]? {
        var introspector = new DatabaseIntrospector()
        var adapter = introspector.createAdapterForConnection(connection)
        if (adapter == null) {
            console.error("Unsupported database type: " + connection.databaseType)
            return null
        }
        
        if (!adapter.connect()) {
            console.error("Failed to connect to database: " + connection.getSafeConnectionUrl())
            return null
        }
        
        try {
            var tableNames = adapter.getAllTableNames()
            adapter.disconnect()
            return tableNames
        } catch (e) {
            console.error("Error getting table names: " + e.message())
            adapter.disconnect()
            return null
        }
    }
}