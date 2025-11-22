/*
 * UMI CLI Schema Commands
 *
 * Command-line interface for schema operations: init, validate, generate.
 * Provides comprehensive schema management with validation and code generation.
 */

package umi.cli

import std.unsafe.*
import std.unsafe.*
import std.types.*
import umi.*
import umi.core.*
import umi.core.schema.*
import umi.codegen.*
import umi.utils.*
import std.string.*
import std.io.*
import std.fs.*

// CLI命令处理器
public class SchemaCommands {
    // ORM客户端
    private var ormClient: ORMClient?
    
    // 配置管理器
    private let configManager: ConfigManager
    
    // 构造函数
    public init() {
        self.configManager = ConfigManager()
    }
    
    // 主入口
    public func execute(args: Array<String>) async throws {
        if args.isEmpty {
            showUsage()
            return
        }
        
        let command = args[0]
        let commandArgs = Array<String>(args.dropFirst())
        
        try await self.loadConfiguration()
        
        match command {
            case "init" => try await handleInit(args: commandArgs)
            case "validate" => try await handleValidate(args: commandArgs)
            case "generate" => try await handleGenerate(args: commandArgs)
            case "list" => try await handleList(args: commandArgs)
            case "show" => try await handleShow(args: commandArgs)
            case "import" => try await handleImport(args: commandArgs)
            case "export" => try await handleExport(args: commandArgs)
            case "diff" => try await handleDiff(args: commandArgs)
            case "migrate" => try await handleMigrate(args: commandArgs)
            case "help" => showHelp()
            case "--help" => showHelp()
            case "-h" => showHelp()
            case _ => throw CLIError.unknownCommand(command: command)
        }
    }
    
    // 加载配置
    private func loadConfiguration() async throws {
        let config = try self.configManager.loadConfig()
        self.ormClient = ORMClient(config: config.database)
        try await self.ormClient!.initialize()
    }
    
    // 处理init命令
    private func handleInit(args: Array<String>) async throws {
        var projectName = ""
        var databaseType = "postgresql"
        var outputPath = "./schemas"
        var overwrite = false
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--name", "-n" => {
                    if i + 1 < args.length {
                        projectName = args[i + 1]
                    }
                }
                case "--db", "--database" => {
                    if i + 1 < args.length {
                        databaseType = args[i + 1]
                    }
                }
                case "--output", "-o" => {
                    if i + 1 < args.length {
                        outputPath = args[i + 1]
                    }
                }
                case "--overwrite", "-f" => {
                    overwrite = true
                }
            }
        }
        
        // 检查必要参数
        if projectName.isEmpty {
            throw CLIError.missingArgument(argument: "project name")
        }
        
        // 创建项目结构
        try await createSchemaProject(
            name: projectName,
            databaseType: databaseType,
            outputPath: outputPath,
            overwrite: overwrite
        )
        
        println("✓ Schema project '\(projectName)' initialized successfully")
        println("Database type: \(databaseType)")
        println("Output path: \(outputPath)")
    }
    
    // 处理validate命令
    private func handleValidate(args: Array<String>) async throws {
        var schemaFile = ""
        var strictMode = false
        var showWarnings = true
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--file", "-f" => {
                    if i + 1 < args.length {
                        schemaFile = args[i + 1]
                    }
                }
                case "--strict", "-s" => {
                    strictMode = true
                }
                case "--quiet", "-q" => {
                    showWarnings = false
                }
            }
        }
        
        // 检查必要参数
        if schemaFile.isEmpty {
            throw CLIError.missingArgument(argument: "schema file")
        }
        
        // 验证模式
        let validation = try await validateSchema(
            filePath: schemaFile,
            strictMode: strictMode,
            showWarnings: showWarnings
        )
        
        if validation.isValid {
            println("✓ Schema validation passed")
        } else {
            println("✗ Schema validation failed")
            for error in validation.errors {
                println("  Error: \(error)")
            }
            for warning in validation.warnings {
                println("  Warning: \(warning)")
            }
            throw CLIError.validationFailed(errors: validation.errors)
        }
    }
    
    // 处理generate命令
    private func handleGenerate(args: Array<String>) async throws {
        var schemaFile = ""
        var targetLanguage = "cangjie"
        var outputPath = "./generated"
        var templatesPath = ""
        var overwrite = false
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--schema", "-s" => {
                    if i + 1 < args.length {
                        schemaFile = args[i + 1]
                    }
                }
                case "--lang", "-l" => {
                    if i + 1 < args.length {
                        targetLanguage = args[i + 1]
                    }
                }
                case "--output", "-o" => {
                    if i + 1 < args.length {
                        outputPath = args[i + 1]
                    }
                }
                case "--templates", "-t" => {
                    if i + 1 < args.length {
                        templatesPath = args[i + 1]
                    }
                }
                case "--overwrite", "-f" => {
                    overwrite = true
                }
            }
        }
        
        // 检查必要参数
        if schemaFile.isEmpty {
            throw CLIError.missingArgument(argument: "schema file")
        }
        
        // 生成代码
        try await generateCode(
            schemaFile: schemaFile,
            targetLanguage: targetLanguage,
            outputPath: outputPath,
            templatesPath: templatesPath,
            overwrite: overwrite
        )
        
        println("✓ Code generation completed")
        println("Language: \(targetLanguage)")
        println("Output path: \(outputPath)")
    }
    
    // 处理list命令
    private func handleList(args: Array<String>) async throws {
        var listType = "schemas"
        var filter = ""
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--type", "-t" => {
                    if i + 1 < args.length {
                        listType = args[i + 1]
                    }
                }
                case "--filter", "-f" => {
                    if i + 1 < args.length {
                        filter = args[i + 1]
                    }
                }
            }
        }
        
        match listType {
            case "schemas" => try await listSchemas(filter: filter)
            case "tables" => try await listTables(filter: filter)
            case "fields" => try await listFields(filter: filter)
            case "indexes" => try await listIndexes(filter: filter)
            case "constraints" => try await listConstraints(filter: filter)
            case _ => throw CLIError.invalidListType(type: listType)
        }
    }
    
    // 处理show命令
    private func handleShow(args: Array<String>) async throws {
        var showType = "schema"
        var identifier = ""
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--type", "-t" => {
                    if i + 1 < args.length {
                        showType = args[i + 1]
                    }
                }
                case "--name", "-n" => {
                    if i + 1 < args.length {
                        identifier = args[i + 1]
                    }
                }
            }
        }
        
        // 检查必要参数
        if identifier.isEmpty {
            throw CLIError.missingArgument(argument: "identifier")
        }
        
        match showType {
            case "schema" => try await showSchema(name: identifier)
            case "table" => try await showTable(name: identifier)
            case "field" => try await showField(name: identifier)
            case _ => throw CLIError.invalidShowType(type: showType)
        }
    }
    
    // 处理import命令
    private func handleImport(args: Array<String>) async throws {
        var sourceFile = ""
        var format = "json"
        var targetSchema = ""
        var mergeMode = false
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--file", "-f" => {
                    if i + 1 < args.length {
                        sourceFile = args[i + 1]
                    }
                }
                case "--format" => {
                    if i + 1 < args.length {
                        format = args[i + 1]
                    }
                }
                case "--schema", "-s" => {
                    if i + 1 < args.length {
                        targetSchema = args[i + 1]
                    }
                }
                case "--merge", "-m" => {
                    mergeMode = true
                }
            }
        }
        
        // 检查必要参数
        if sourceFile.isEmpty {
            throw CLIError.missingArgument(argument: "source file")
        }
        
        // 导入模式
        try await importSchema(
            sourceFile: sourceFile,
            format: format,
            targetSchema: targetSchema,
            mergeMode: mergeMode
        )
        
        println("✓ Schema import completed")
    }
    
    // 处理export命令
    private func handleExport(args: Array<String>) async throws {
        var schemaName = ""
        var outputFile = ""
        var format = "json"
        var includeData = false
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--schema", "-s" => {
                    if i + 1 < args.length {
                        schemaName = args[i + 1]
                    }
                }
                case "--output", "-o" => {
                    if i + 1 < args.length {
                        outputFile = args[i + 1]
                    }
                }
                case "--format", "-f" => {
                    if i + 1 < args.length {
                        format = args[i + 1]
                    }
                }
                case "--include-data", "-d" => {
                    includeData = true
                }
            }
        }
        
        // 检查必要参数
        if schemaName.isEmpty {
            throw CLIError.missingArgument(argument: "schema name")
        }
        
        // 导出模式
        try await exportSchema(
            schemaName: schemaName,
            outputFile: outputFile,
            format: format,
            includeData: includeData
        )
        
        println("✓ Schema export completed")
    }
    
    // 处理diff命令
    private func handleDiff(args: Array<String>) async throws {
        var sourceSchema = ""
        var targetSchema = ""
        var outputFile = ""
        var outputFormat = "table"
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--source", "-s" => {
                    if i + 1 < args.length {
                        sourceSchema = args[i + 1]
                    }
                }
                case "--target", "-t" => {
                    if i + 1 < args.length {
                        targetSchema = args[i + 1]
                    }
                }
                case "--output", "-o" => {
                    if i + 1 < args.length {
                        outputFile = args[i + 1]
                    }
                }
                case "--format", "-f" => {
                    if i + 1 < args.length {
                        outputFormat = args[i + 1]
                    }
                }
            }
        }
        
        // 检查必要参数
        if sourceSchema.isEmpty || targetSchema.isEmpty {
            throw CLIError.missingArgument(argument: "source and target schemas")
        }
        
        // 比较模式
        let diff = try await compareSchemas(
            source: sourceSchema,
            target: targetSchema,
            outputFormat: outputFormat
        )
        
        // 输出比较结果
        if !outputFile.isEmpty {
            printDiffResult(diff: diff)
        } else {
            try await saveDiffResult(diff: diff, outputFile: outputFile)
        }
        
        println("✓ Schema comparison completed")
    }
    
    // 处理migrate命令
    private func handleMigrate(args: Array<String>) async throws {
        var sourceVersion = ""
        var targetVersion = ""
        var schemaFile = ""
        var dryRun = false
        var backup = true
        
        // 解析参数
        for (i, arg) in args.enumerate() {
            match arg {
                case "--from", "-f" => {
                    if i + 1 < args.length {
                        sourceVersion = args[i + 1]
                    }
                }
                case "--to", "-t" => {
                    if i + 1 < args.length {
                        targetVersion = args[i + 1]
                    }
                }
                case "--schema", "-s" => {
                    if i + 1 < args.length {
                        schemaFile = args[i + 1]
                    }
                }
                case "--dry-run", "-n" => {
                    dryRun = true
                }
                case "--no-backup" => {
                    backup = false
                }
            }
        }
        
        // 检查必要参数
        if sourceVersion.isEmpty || targetVersion.isEmpty {
            throw CLIError.missingArgument(argument: "source and target versions")
        }
        
        // 执行迁移
        let migration = try await executeMigration(
            from: sourceVersion,
            to: targetVersion,
            schemaFile: schemaFile,
            dryRun: dryRun,
            backup: backup
        )
        
        println("✓ Schema migration completed")
        println("Migration: \(sourceVersion) -> \(targetVersion)")
        if dryRun {
            println("(Dry run - no actual changes made)")
        }
    }
    
    // 辅助方法实现
    
    private func createSchemaProject(name: String, databaseType: String, outputPath: String, overwrite: Bool) async throws {
        let projectPath = "\(outputPath)/\(name)"
        
        // 检查目录是否存在
        if await fs.exists(path: projectPath) && !overwrite {
            throw CLIError.directoryExists(path: projectPath)
        }
        
        // 创建目录结构
        try await fs.createDirectory(path: projectPath, recursive: true)
        try await fs.createDirectory(path: "\(projectPath)/schemas")
        try await fs.createDirectory(path: "\(projectPath)/models")
        try await fs.createDirectory(path: "\(projectPath)/migrations")
        
        // 创建示例模式文件
        let exampleSchema = createExampleSchema(name: name, databaseType: databaseType)
        try await fs.writeFile(
            path: "\(projectPath)/schemas/\(name).json",
            content: exampleSchema
        )
        
        // 创建配置文件
        let configContent = createProjectConfig(name: name, databaseType: databaseType)
        try await fs.writeFile(
            path: "\(projectPath)/umi-config.json",
            content: configContent
        )
    }
    
    private func validateSchema(filePath: String, strictMode: Bool, showWarnings: Bool) async throws -> SchemaValidationResult {
        let parserManager = SchemaParserManager()
        let schema = try await parserManager.parseFile(filePath: filePath)
        
        let validator = SchemaValidator()
        let validation = validator.validateSchema(schema: schema)
        
        if showWarnings {
            for warning in validation.warnings {
                println("Warning: \(warning)")
            }
        }
        
        return validation
    }
    
    private func generateCode(schemaFile: String, targetLanguage: String, outputPath: String, templatesPath: String, overwrite: Bool) async throws {
        let parserManager = SchemaParserManager()
        let schema = try await parserManager.parseFile(filePath: schemaFile)
        
        let engine = CodeGenerationEngine()
        
        // 加载自定义模板
        if !templatesPath.isEmpty {
            try await loadCustomTemplates(engine: engine, templatesPath: templatesPath)
        }
        
        // 生成代码
        let result = engine.generateCode(schema: schema, language: targetLanguage)
        
        if !result.isSuccess {
            throw CLIError.codeGenerationFailed(errors: result.errors)
        }
        
        // 保存生成的文件
        for generatedFile in result.generatedFiles {
            let filePath = "\(outputPath)/\(generatedFile.path)"
            
            if await fs.exists(path: filePath) && !overwrite {
                println("Warning: File exists and will not be overwritten: \(filePath)")
                continue
            }
            
            try await fs.writeFile(path: filePath, content: generatedFile.content)
            println("Generated: \(filePath)")
        }
    }
    
    private func listSchemas(filter: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let schemas = try await client.listSchemas(filter: filter)
        
        println("Available schemas:")
        for schema in schemas {
            let indicator = schema.active ? "●" : "○"
            println("  \(indicator) \(schema.name) - \(schema.version)")
            if !schema.description.isEmpty {
                println("      \(schema.description)")
            }
        }
    }
    
    private func listTables(filter: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let tables = try await client.listTables(filter: filter)
        
        println("Available tables:")
        for table in tables {
            println("  ● \(table.name)")
            if !table.comment.isEmpty {
                println("      \(table.comment)")
            }
        }
    }
    
    private func listFields(filter: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let fields = try await client.listFields(filter: filter)
        
        println("Available fields:")
        for field in fields {
            println("  ● \(field.name): \(field.type)")
            if !field.comment.isEmpty {
                println("      \(field.comment)")
            }
        }
    }
    
    private func listIndexes(filter: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let indexes = try await client.listIndexes(filter: filter)
        
        println("Available indexes:")
        for index in indexes {
            let unique = index.unique ? "UNIQUE" : ""
            println("  ● \(index.name) (\(unique))")
            println("      Fields: \(index.fields.joined(separator: ", "))")
        }
    }
    
    private func listConstraints(filter: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let constraints = try await client.listConstraints(filter: filter)
        
        println("Available constraints:")
        for constraint in constraints {
            println("  ● \(constraint.name): \(constraint.type)")
            if !constraint.expression.isEmpty {
                println("      \(constraint.expression)")
            }
        }
    }
    
    private func showSchema(name: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let schema = try await client.getSchema(name: name)
        
        println("Schema: \(schema.name)")
        println("Version: \(schema.version)")
        println("Tables: \(schema.tables.length)")
        println("Description: \(schema.description)")
        
        if !schema.tables.isEmpty {
            println("\nTables:")
            for table in schema.tables {
                println("  ● \(table.name)")
                println("    Fields: \(table.fields.length)")
                println("    Indexes: \(table.indexes.length)")
                println("    Constraints: \(table.constraints.length)")
            }
        }
    }
    
    private func showTable(name: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let table = try await client.getTable(name: name)
        
        println("Table: \(table.name)")
        println("Comment: \(table.comment)")
        
        println("\nFields:")
        for field in table.fields {
            let nullable = field.nullable ? "NULL" : "NOT NULL"
            println("  ● \(field.name): \(field.type) (\(nullable))")
            if !field.defaultValue.isEmpty {
                println("    Default: \(field.defaultValue)")
            }
            if !field.comment.isEmpty {
                println("    \(field.comment)")
            }
        }
        
        if !table.indexes.isEmpty {
            println("\nIndexes:")
            for index in table.indexes {
                let unique = index.unique ? "UNIQUE" : ""
                println("  ● \(index.name) (\(unique))")
                println("    Fields: \(index.fields.joined(separator: ", "))")
            }
        }
        
        if !table.constraints.isEmpty {
            println("\nConstraints:")
            for constraint in table.constraints {
                println("  ● \(constraint.name): \(constraint.type)")
                println("    \(constraint.expression)")
            }
        }
    }
    
    private func showField(name: String) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let field = try await client.getField(name: name)
        
        println("Field: \(field.name)")
        println("Type: \(field.type)")
        println("Nullable: \(field.nullable)")
        println("Default: \(field.defaultValue)")
        println("Unique: \(field.unique)")
        println("Indexed: \(field.indexed)")
        println("Comment: \(field.comment)")
    }
    
    private func importSchema(sourceFile: String, format: String, targetSchema: String, mergeMode: Bool) async throws {
        let parserManager = SchemaParserManager()
        let importedSchema = try await parserManager.parseFile(filePath: sourceFile)
        
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        if mergeMode && !targetSchema.isEmpty {
            let existingSchema = try await client.getSchema(name: targetSchema)
            let mergedSchema = mergeSchemas(existing: existingSchema, imported: importedSchema)
            try await client.saveSchema(schema: mergedSchema)
        } else {
            try await client.saveSchema(schema: importedSchema)
        }
    }
    
    private func exportSchema(schemaName: String, outputFile: String, format: String, includeData: Bool) async throws {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let schema = try await client.getSchema(name: schemaName)
        let exporter = SchemaExporter()
        
        let exportedContent = try await exporter.export(
            schema: schema,
            format: format,
            includeData: includeData
        )
        
        if outputFile.isEmpty {
            println(exportedContent)
        } else {
            try await fs.writeFile(path: outputFile, content: exportedContent)
        }
    }
    
    private func compareSchemas(source: String, target: String, outputFormat: String) async throws -> SchemaDiff {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let sourceSchema = try await client.getSchema(name: source)
        let targetSchema = try await client.getSchema(name: target)
        
        let comparer = SchemaComparer()
        return comparer.compare(source: sourceSchema, target: targetSchema, outputFormat: outputFormat)
    }
    
    private func executeMigration(from: String, to: String, schemaFile: String, dryRun: Bool, backup: Bool) async throws -> MigrationResult {
        guard let client = self.ormClient else {
            throw CLIError.clientNotInitialized
        }
        
        let migrator = SchemaMigrator()
        return try await migrator.migrate(
            from: from,
            to: to,
            schemaFile: schemaFile,
            dryRun: dryRun,
            backup: backup,
            client: client
        )
    }
    
    // 工具方法
    
    private func createExampleSchema(name: String, databaseType: String) -> String {
        // 简化实现，返回示例模式JSON
        return """
{
  "name": "\(name)",
  "version": "1.0.0",
  "description": "Example schema for \(name)",
  "database": {
    "type": "\(databaseType)",
    "host": "localhost",
    "port": 5432,
    "database": "\(name)_db"
  },
  "tables": [
    {
      "name": "users",
      "comment": "User accounts",
      "fields": [
        {
          "name": "id",
          "type": "bigint",
          "nullable": false,
          "autoIncrement": true
        },
        {
          "name": "username",
          "type": "varchar",
          "length": 50,
          "nullable": false,
          "unique": true
        },
        {
          "name": "email",
          "type": "varchar",
          "length": 100,
          "nullable": false,
          "unique": true
        },
        {
          "name": "created_at",
          "type": "datetime",
          "nullable": false
        }
      ],
      "primaryKey": ["id"],
      "indexes": [
        {
          "name": "idx_users_username",
          "fields": ["username"],
          "unique": true
        },
        {
          "name": "idx_users_email",
          "fields": ["email"],
          "unique": true
        }
      ]
    }
  ]
}
"""
    }
    
    private func createProjectConfig(name: String, databaseType: String) -> String {
        return """
{
  "name": "\(name)",
  "database": {
    "type": "\(databaseType)",
    "host": "localhost",
    "port": 5432,
    "database": "\(name)_db"
  },
  "codeGeneration": {
    "languages": ["cangjie", "typescript"],
    "outputPath": "./generated",
    "templatesPath": "./templates"
  }
}
"""
    }
    
    private func loadCustomTemplates(engine: CodeGenerationEngine, templatesPath: String) async throws {
        let templateFiles = try await fs.readDirectory(path: templatesPath)
        
        for templateFile in templateFiles {
            if templateFile.endsWith(".template") {
                let content = try await fs.readFile(path: "\(templatesPath)/\(templateFile)")
                let templateName = templateFile.dropLast(length: 9) // 移除.template后缀
                engine.getTemplateEngine().loadTemplate(name: templateName, template: content)
            }
        }
    }
    
    private func printDiffResult(diff: SchemaDiff) {
        println("Schema Differences:")
        println("Added tables: \(diff.addedTables.joined(separator: ", "))")
        println("Removed tables: \(diff.removedTables.joined(separator: ", "))")
        println("Modified tables: \(diff.modifiedTables.joined(separator: ", "))")
        
        if !diff.fieldChanges.isEmpty {
            println("\nField Changes:")
            for change in diff.fieldChanges {
                println("  \(change.tableName).\(change.fieldName): \(change.changeType)")
                println("    From: \(change.oldValue ?? "NULL")")
                println("    To: \(change.newValue ?? "NULL")")
            }
        }
    }
    
    private func saveDiffResult(diff: SchemaDiff, outputFile: String) async throws {
        var result = "Schema Comparison Report\n"
        result += "Generated: \(Date.now())\n\n"
        
        result += "Summary:\n"
        result += "Added tables: \(diff.addedTables.length)\n"
        result += "Removed tables: \(diff.removedTables.length)\n"
        result += "Modified tables: \(diff.modifiedTables.length)\n\n"
        
        if !diff.fieldChanges.isEmpty {
            result += "Field Changes:\n"
            for change in diff.fieldChanges {
                result += "\(change.tableName).\(change.fieldName): \(change.changeType)\n"
                result += "  From: \(change.oldValue ?? "NULL")\n"
                result += "  To: \(change.newValue ?? "NULL")\n\n"
            }
        }
        
        try await fs.writeFile(path: outputFile, content: result)
    }
    
    private func mergeSchemas(existing: Schema, imported: Schema) -> Schema {
        // 简化实现，实际需要完整的合并逻辑
        var merged = existing
        merged.version = imported.version
        
        // 合并表（避免重复）
        let existingTableNames = existing.tables.map { $0.name }
        for table in imported.tables {
            if !existingTableNames.contains(table.name) {
                merged.tables.append(table)
            }
        }
        
        return merged
    }
    
    // 显示使用说明
    private func showUsage() {
        println("UMI Schema CLI v1.0.0")
        println("")
        println("Usage: umi schema <command> [options]")
        println("")
        println("Commands:")
        println("  init        Initialize a new schema project")
        println("  validate    Validate schema definitions")
        println("  generate    Generate code from schema")
        println("  list        List schemas, tables, fields, indexes, or constraints")
        println("  show        Show detailed schema information")
        println("  import      Import schema from file")
        println("  export      Export schema to file")
        println("  diff        Compare two schemas")
        println("  migrate     Execute schema migration")
        println("  help        Show this help message")
        println("")
        println("Use 'umi schema help <command>' for command-specific help")
    }
    
    private func showHelp() {
        println("UMI Schema CLI Help")
        println("")
        println("For detailed help on each command, use:")
        println("  umi schema help <command>")
        println("")
        println("Available commands: init, validate, generate, list, show, import, export, diff, migrate")
    }
}

// CLI错误定义
public enum CLIError: Error {
    case unknownCommand(command: String)
    case missingArgument(argument: String)
    case directoryExists(path: String)
    case clientNotInitialized
    case validationFailed(errors: Array<String>)
    case codeGenerationFailed(errors: Array<String>)
    case invalidListType(type: String)
    case invalidShowType(type: String)
    
    public var message: String {
        match self {
            case unknownCommand(let command) => "Unknown command: \(command)"
            case missingArgument(let argument) => "Missing required argument: \(argument)"
            case directoryExists(let path) => "Directory already exists: \(path)"
            case clientNotInitialized => "ORM client not initialized"
            case validationFailed(let errors) => "Validation failed: \(errors.joined(separator: ", "))"
            case codeGenerationFailed(let errors) => "Code generation failed: \(errors.joined(separator: ", "))"
            case invalidListType(let type) => "Invalid list type: \(type)"
            case invalidShowType(let type) => "Invalid show type: \(type)"
        }
    }
}

// 辅助类型定义

// 模式验证结果
public class SchemaValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    
    public init(isValid: Bool, errors: Array<String>, warnings: Array<String>) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
    }
}

// 模式差异
public class SchemaDiff {
    public let addedTables: Array<String>
    public let removedTables: Array<String>
    public let modifiedTables: Array<String>
    public let fieldChanges: Array<FieldChange>
    
    public init(addedTables: Array<String>, removedTables: Array<String>, modifiedTables: Array<String>, fieldChanges: Array<FieldChange>) {
        self.addedTables = addedTables
        self.removedTables = removedTables
        self.modifiedTables = modifiedTables
        self.fieldChanges = fieldChanges
    }
}

// 字段变更
public class FieldChange {
    public let tableName: String
    public let fieldName: String
    public let changeType: String
    public let oldValue: String?
    public let newValue: String?
    
    public init(tableName: String, fieldName: String, changeType: String, oldValue: String?, newValue: String?) {
        self.tableName = tableName
        self.fieldName = fieldName
        self.changeType = changeType
        self.oldValue = oldValue
        self.newValue = newValue
    }
}

// 迁移结果
public class MigrationResult {
    public let success: Bool
    public let operations: Array<String>
    public let backupLocation: String?
    
    public init(success: Bool, operations: Array<String>, backupLocation: String? = nil) {
        self.success = success
        self.operations = operations
        self.backupLocation = backupLocation
    }
}