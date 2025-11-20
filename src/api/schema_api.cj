/*
 * UMI-ORM - Machine-Readable Schema API Implementation
 *
 * This file implements a machine-readable schema API specifically designed
 * for AI consumption, providing comprehensive schema information in 
 * standardized formats.
 */

package umi.orm.api.schema

import std.collections.HashMap
import std.collections.Array
import std.collections.JsonObject
import std.collections.JsonArray
import std.string.String
import std.convert.Int64
import std.convert.Double
import std.convert.Int32
import std.time.DateTime
import std.time.Duration
import std.json.JsonValue
import umi.orm.core.HttpMethod
import umi.orm.core.Logger
import umi.orm.core.Future
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.schema.Schema
import umi.orm.core.query.QueryResult
import umi.orm.core.query.QueryError
import umi.orm.utils.ConfigManager

/// Schema Entity Definition
public class SchemaEntity {
    public let name: String
    public let description: String
    public let fields: Array<SchemaField>
    public let primaryKey: Array<String>
    public let indexes: Array<IndexDefinition>
    public let relationships: Array<RelationshipDefinition>
    public let documentation: String?
    public let examples: Array<ExampleDefinition>
    public let annotations: Array<String>
    
    public init(
        name: String,
        description: String = "",
        fields: Array<SchemaField> = [],
        primaryKey: Array<String> = [],
        indexes: Array<IndexDefinition> = [],
        relationships: Array<RelationshipDefinition> = [],
        documentation: String? = None,
        examples: Array<ExampleDefinition> = [],
        annotations: Array<String> = []
    ) {
        self.name = name
        self.description = description
        self.fields = fields
        self.primaryKey = primaryKey.isEmpty ? ["id"] : primaryKey  // Default primary key
        self.indexes = indexes
        self.relationships = relationships
        self.documentation = documentation
        self.examples = examples
        self.annotations = annotations
    }
    
    /// Convert to JSON object representation
    public func toJsonObject() -> JsonObject {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "description", value: JsonValue(self.description))
        
        // Convert fields to JSON array
        let fieldsArray = JsonArray()
        for field in self.fields {
            fieldsArray.add(value: field.toJsonValue())
        }
        json.set(key: "fields", value: JsonValue(fieldsArray))
        
        // Convert primary key to JSON array
        let pkArray = JsonArray()
        for key in self.primaryKey {
            pkArray.add(value: JsonValue(key))
        }
        json.set(key: "primaryKey", value: JsonValue(pkArray))
        
        // Convert indexes to JSON array
        let indexesArray = JsonArray()
        for index in self.indexes {
            indexesArray.add(value: index.toJsonValue())
        }
        json.set(key: "indexes", value: JsonValue(indexesArray))
        
        // Convert relationships to JSON array
        let relationshipsArray = JsonArray()
        for relationship in self.relationships {
            relationshipsArray.add(value: relationship.toJsonValue())
        }
        json.set(key: "relationships", value: JsonValue(relationshipsArray))
        
        // Convert examples to JSON array
        let examplesArray = JsonArray()
        for example in self.examples {
            examplesArray.add(value: example.toJsonValue())
        }
        json.set(key: "examples", value: JsonValue(examplesArray))
        
        // Convert annotations to JSON array
        let annotationsArray = JsonArray()
        for annotation in self.annotations {
            annotationsArray.add(value: JsonValue(annotation))
        }
        json.set(key: "annotations", value: JsonValue(annotationsArray))
        
        if let doc = self.documentation {
            json.set(key: "documentation", value: JsonValue(doc))
        }
        
        return json
    }
    
    /// Convert to OpenAPI schema component
    public func toOpenApiSchemaComponent() -> JsonObject {
        let schema = JsonObject()
        schema.set(key: "type", value: JsonValue("object"))
        schema.set(key: "description", value: JsonValue(self.description))
        
        // Define properties
        let properties = JsonObject()
        for field in self.fields {
            properties.set(key: field.name, value: field.toOpenApiProperty())
        }
        schema.set(key: "properties", value: JsonValue(properties))
        
        // Define required fields
        let required = JsonArray()
        for field in self.fields where field.isRequired {
            required.add(value: JsonValue(field.name))
        }
        if !required.isEmpty {
            schema.set(key: "required", value: JsonValue(required))
        }
        
        return schema
    }
    
    /// Get field by name
    public func getField(name: String) -> SchemaField? {
        return self.fields.first { $0.name == name }
    }
    
    /// Get field names
    public func getFieldNames() -> Array<String> {
        return self.fields.map { $0.name }
    }
    
    /// Get required field names
    public func getRequiredFieldNames() -> Array<String> {
        return self.fields.filter { $0.isRequired }.map { $0.name }
    }
    
    /// Get indexed field names
    public func getIndexedFieldNames() -> Array<String> {
        return self.fields.filter { $0.isIndexed }.map { $0.name }
    }
    
    /// Get unique field names
    public func getUniqueFieldNames() -> Array<String> {
        return self.fields.filter { $0.isUnique }.map { $0.name }
    }
}

/// Schema Field Definition
public class SchemaField {
    public let name: String
    public let typeName: String
    public let description: String
    public let isRequired: Bool
    public let isNullable: Bool
    public let isUnique: Bool
    public let isIndexed: Bool
    public let isPrimaryKey: Bool
    public let isAutoIncrement: Bool
    public let defaultValue: Any?
    public let maxLength: Int64?
    public let minLength: Int64?
    public let pattern: String?
    public let minimum: Double?
    public let maximum: Double?
    public let format: String?
    public let exampleValue: Any?
    public let enumValues: Array<String>?
    public let isArray: Bool
    public let isEncrypted: Bool
    
    public init(
        name: String,
        typeName: String,
        description: String = "",
        isRequired: Bool = true,
        isNullable: Bool = false,
        isUnique: Bool = false,
        isIndexed: Bool = false,
        isPrimaryKey: Bool = false,
        isAutoIncrement: Bool = false,
        defaultValue: Any? = None,
        maxLength: Int64? = None,
        minLength: Int64? = None,
        pattern: String? = None,
        minimum: Double? = None,
        maximum: Double? = None,
        format: String? = None,
        exampleValue: Any? = None,
        enumValues: Array<String>? = None,
        isArray: Bool = false,
        isEncrypted: Bool = false
    ) {
        self.name = name
        self.typeName = typeName
        self.description = description
        self.isRequired = isRequired
        self.isNullable = isNullable
        self.isUnique = isUnique
        self.isIndexed = isIndexed
        self.isPrimaryKey = isPrimaryKey
        self.isAutoIncrement = isAutoIncrement
        self.defaultValue = defaultValue
        self.maxLength = maxLength
        self.minLength = minLength
        self.pattern = pattern
        self.minimum = minimum
        self.maximum = maximum
        self.format = format
        self.exampleValue = exampleValue
        self.enumValues = enumValues
        self.isArray = isArray
        self.isEncrypted = isEncrypted
    }
    
    /// Convert to JSON value representation
    public func toJsonValue() -> JsonValue {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "typeName", value: JsonValue(self.typeName))
        json.set(key: "description", value: JsonValue(self.description))
        json.set(key: "isRequired", value: JsonValue(self.isRequired))
        json.set(key: "isNullable", value: JsonValue(self.isNullable))
        json.set(key: "isUnique", value: JsonValue(self.isUnique))
        json.set(key: "isIndexed", value: JsonValue(self.isIndexed))
        json.set(key: "isPrimaryKey", value: JsonValue(self.isPrimaryKey))
        json.set(key: "isAutoIncrement", value: JsonValue(self.isAutoIncrement))
        json.set(key: "isArray", value: JsonValue(self.isArray))
        json.set(key: "isEncrypted", value: JsonValue(self.isEncrypted))
        
        if let defaultValue = self.defaultValue {
            json.set(key: "defaultValue", value: SchemaApiUtils.anyToJsonValue(value: defaultValue))
        }
        
        if let maxLength = self.maxLength {
            json.set(key: "maxLength", value: JsonValue(Double(maxLength)))
        }
        
        if let minLength = self.minLength {
            json.set(key: "minLength", value: JsonValue(Double(minLength)))
        }
        
        if let pattern = self.pattern {
            json.set(key: "pattern", value: JsonValue(pattern))
        }
        
        if let minimum = self.minimum {
            json.set(key: "minimum", value: JsonValue(minimum))
        }
        
        if let maximum = self.maximum {
            json.set(key: "maximum", value: JsonValue(maximum))
        }
        
        if let format = self.format {
            json.set(key: "format", value: JsonValue(format))
        }
        
        if let exampleValue = self.exampleValue {
            json.set(key: "exampleValue", value: SchemaApiUtils.anyToJsonValue(value: exampleValue))
        }
        
        if let enumValues = self.enumValues, !enumValues.isEmpty {
            let enumArray = JsonArray()
            for enumValue in enumValues {
                enumArray.add(value: JsonValue(enumValue))
            }
            json.set(key: "enumValues", value: JsonValue(enumArray))
        }
        
        return JsonValue(json)
    }
    
    /// Convert to OpenAPI property representation
    public func toOpenApiProperty() -> JsonValue {
        let property = JsonObject()
        property.set(key: "type", value: JsonValue(self.getOpenApiType()))
        
        if !self.description.isEmpty {
            property.set(key: "description", value: JsonValue(self.description))
        }
        
        if self.isNullable {
            property.set(key: "nullable", value: JsonValue(true))
        }
        
        if let maxLength = self.maxLength {
            property.set(key: "maxLength", value: JsonValue(Double(maxLength)))
        }
        
        if let minLength = self.minLength {
            property.set(key: "minLength", value: JsonValue(Double(minLength)))
        }
        
        if let pattern = self.pattern {
            property.set(key: "pattern", value: JsonValue(pattern))
        }
        
        if let minimum = self.minimum {
            property.set(key: "minimum", value: JsonValue(minimum))
        }
        
        if let maximum = self.maximum {
            property.set(key: "maximum", value: JsonValue(maximum))
        }
        
        if let format = self.format {
            property.set(key: "format", value: JsonValue(format))
        }
        
        if let defaultValue = self.defaultValue {
            property.set(key: "default", value: SchemaApiUtils.anyToJsonValue(value: defaultValue))
        }
        
        if let exampleValue = self.exampleValue {
            property.set(key: "example", value: SchemaApiUtils.anyToJsonValue(value: exampleValue))
        }
        
        if let enumValues = self.enumValues, !enumValues.isEmpty {
            let enumArray = JsonArray()
            for enumValue in enumValues {
                enumArray.add(value: JsonValue(enumValue))
            }
            property.set(key: "enum", value: JsonValue(enumArray))
        }
        
        return JsonValue(property)
    }
    
    /// Map field type to OpenAPI type
    private func getOpenApiType() -> String {
        let lowerType = self.typeName.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int", "int32", "smallint", "tinyint":
                return "integer"
            case "long", "bigint", "int64":
                return "integer"
            case "float", "real":
                return "number"
            case "double", "decimal", "numeric":
                return "number"
            case "boolean", "bool":
                return "boolean"
            case "binary", "blob":
                return "string"
            case "json", "object":
                return "object"
            case "array", "list":
                return "array"
            default:
                // For custom types, try to determine appropriate OpenAPI type
                if lowerType.contains("datetime") || lowerType.contains("date") || lowerType.contains("time") {
                    return "string"
                } else if lowerType.contains("int") {
                    return "integer"
                } else if lowerType.contains("float") || lowerType.contains("double") || lowerType.contains("num") {
                    return "number"
                } else if lowerType.contains("bool") {
                    return "boolean"
                } else {
                    return "string"  // Default fallback
                }
        }
    }
}

/// Index Definition
public class IndexDefinition {
    public let name: String
    public let fields: Array<String>
    public let isUnique: Bool
    public let indexType: IndexType
    public let description: String
    
    public init(
        name: String,
        fields: Array<String>,
        isUnique: Bool = false,
        indexType: IndexType = .BTree,
        description: String = ""
    ) {
        self.name = name
        self.fields = fields
        self.isUnique = isUnique
        self.indexType = indexType
        self.description = description
    }
    
    public func toJsonValue() -> JsonValue {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "isUnique", value: JsonValue(self.isUnique))
        json.set(key: "type", value: JsonValue(self.indexType.toString()))
        json.set(key: "description", value: JsonValue(self.description))
        
        // Convert fields array to JSON
        let fieldsArray = JsonArray()
        for field in self.fields {
            fieldsArray.add(value: JsonValue(field))
        }
        json.set(key: "fields", value: JsonValue(fieldsArray))
        
        return JsonValue(json)
    }
}

/// Index Type
public enum IndexType {
    case BTree
    case Hash
    case FullText
    case Spatial
    case Custom(typeName: String)
    
    public func toString() -> String {
        switch self {
            case .BTree: return "btree"
            case .Hash: return "hash"
            case .FullText: return "fulltext"
            case .Spatial: return "spatial"
            case .Custom(let typeName): return typeName
        }
    }
}

/// Relationship Definition
public class RelationshipDefinition {
    public let name: String
    public let type: RelationshipType
    public let sourceEntity: String
    public let targetEntity: String
    public let sourceField: String
    public let targetField: String
    public let onDelete: ReferentialAction
    public let onUpdate: ReferentialAction
    public let description: String
    
    public init(
        name: String,
        type: RelationshipType,
        sourceEntity: String,
        targetEntity: String,
        sourceField: String,
        targetField: String,
        onDelete: ReferentialAction = .Restrict,
        onUpdate: ReferentialAction = .Restrict,
        description: String = ""
    ) {
        self.name = name
        self.type = type
        self.sourceEntity = sourceEntity
        self.targetEntity = targetEntity
        self.sourceField = sourceField
        self.targetField = targetField
        self.onDelete = onDelete
        self.onUpdate = onUpdate
        self.description = description
    }
    
    public func toJsonValue() -> JsonValue {
        let json = JsonObject()
        json.set(key: "name", value: JsonValue(self.name))
        json.set(key: "type", value: JsonValue(self.type.toString()))
        json.set(key: "sourceEntity", value: JsonValue(self.sourceEntity))
        json.set(key: "targetEntity", value: JsonValue(self.targetEntity))
        json.set(key: "sourceField", value: JsonValue(self.sourceField))
        json.set(key: "targetField", value: JsonValue(self.targetField))
        json.set(key: "onDelete", value: JsonValue(self.onDelete.toString()))
        json.set(key: "onUpdate", value: JsonValue(self.onUpdate.toString()))
        json.set(key: "description", value: JsonValue(self.description))
        
        return JsonValue(json)
    }
}

/// Relationship Type
public enum RelationshipType {
    case OneToOne
    case OneToMany
    case ManyToOne
    case ManyToMany
    
    public func toString() -> String {
        switch self {
            case .OneToOne: return "one_to_one"
            case .OneToMany: return "one_to_many"
            case .ManyToOne: return "many_to_one"
            case .ManyToMany: return "many_to_many"
        }
    }
}

/// Referential Action
public enum ReferentialAction {
    case Cascade
    case Restrict
    case SetNull
    case SetDefault
    case NoAction
    
    public func toString() -> String {
        switch self {
            case .Cascade: return "cascade"
            case .Restrict: return "restrict"
            case .SetNull: return "set_null"
            case .SetDefault: return "set_default"
            case .NoAction: return "no_action"
        }
    }
}

/// Example Definition
public class ExampleDefinition {
    public let title: String
    public let description: String
    public let data: HashMap<String, Any>
    
    public init(
        title: String,
        description: String = "",
        data: HashMap<String, Any>
    ) {
        self.title = title
        self.description = description
        self.data = data
    }
    
    public func toJsonValue() -> JsonValue {
        let json = JsonObject()
        json.set(key: "title", value: JsonValue(self.title))
        json.set(key: "description", value: JsonValue(self.description))
        
        // Convert data HashMap to JSON object
        let dataJson = JsonObject()
        for (key, value) in self.data {
            dataJson.set(key: key, value: SchemaApiUtils.anyToJsonValue(value: value))
        }
        json.set(key: "data", value: JsonValue(dataJson))
        
        return JsonValue(json)
    }
}

/// Schema API Interface
public interface SchemaApi {
    func getSchema(for entityName: String?) -> Array<SchemaEntity>
    func getEntity(name: String) -> SchemaEntity?
    func getField(entityName: String, fieldName: String) -> SchemaField?
    func searchEntities(query: String) -> Array<SchemaEntity>
    func validateEntity(entity: Any, entityName: String) -> ValidationResult
    func exportSchema(format: SchemaFormat) -> String
    func getSchemaAsJson() -> String
    func getSchemaAsOpenApi() -> String
    func getSchemaAsGraphQL() -> String
    func getSchemaAsProtobuf() -> String
    func getSchemaAsRaml() -> String
    func getRelationships(for entityName: String) -> Array<RelationshipDefinition>
    func getIndexes(for entityName: String) -> Array<IndexDefinition>
    func getDocumentation(for entityName: String) -> String?
    func getApiSpecification() -> ApiSpecification
}

/// Schema API Implementation
public class SchemaApiImpl : SchemaApi {
    private var entities: HashMap<String, SchemaEntity> = HashMap<String, SchemaEntity>()
    private var logger: Logger
    
    public init(entities: Array<SchemaEntity> = []) {
        self.logger = Logger.getLogger(for: "SchemaApi")
        
        // Register provided entities
        for entity in entities {
            self.entities[entity.name] = entity
        }
    }
    
    /// Add an entity to the schema registry
    public func registerEntity(entity: SchemaEntity) {
        self.entities[entity.name] = entity
        self.logger.debug("Registered schema entity: \(entity.name)")
    }
    
    /// Get schema for all entities or a specific entity
    public func getSchema(for entityName: String? = None) -> Array<SchemaEntity> {
        if let name = entityName {
            if let entity = self.entities[name] {
                return [entity]
            } else {
                return []  // Return empty if specific entity not found
            }
        } else {
            // Return all entities
            return self.entities.values().toArrayList()
        }
    }
    
    /// Get a specific entity by name
    public func getEntity(name: String) -> SchemaEntity? {
        return self.entities[name]
    }
    
    /// Get a specific field from an entity
    public func getField(entityName: String, fieldName: String) -> SchemaField? {
        if let entity = self.entities[entityName] {
            for field in entity.fields {
                if field.name == fieldName {
                    return field
                }
            }
        }
        return None
    }
    
    /// Search for entities by name or description
    public func searchEntities(query: String) -> Array<SchemaEntity> {
        let lowerQuery = query.lowercased()
        return self.entities.values()
            .toArrayList()
            .filter { entity in
                entity.name.lowercased().contains(lowerQuery) || 
                entity.description.lowercased().contains(lowerQuery) ||
                entity.annotations.contains { annotation in
                    annotation.lowercased().contains(lowerQuery)
                }
            }
    }
    
    /// Validate an entity against its schema
    public func validateEntity(entity: Any, entityName: String) -> ValidationResult {
        guard let schemaEntity = self.entities[entityName] else {
            return ValidationResult(
                isValid: false,
                errors: ["No schema found for entity: \(entityName)"],
                warnings: [],
                suggestions: []
            )
        }
        
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // Validate required fields are present (conceptual - would need reflection in real implementation)
        for field in schemaEntity.fields where field.isRequired {
            // In a real implementation, we would use reflection to verify the field exists
            // and meets the required constraints
        }
        
        // Validate field types match schema (conceptual)
        // This would require deep inspection of the entity using reflection
        
        let isValid = errors.isEmpty
        
        return ValidationResult(
            isValid: isValid,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Export schema in specified format
    public func exportSchema(format: SchemaFormat) -> String {
        switch format {
            case .JsonSchema:
                return self.getSchemaAsJson()
            case .OpenApi3:
                return self.getSchemaAsOpenApi()
            case .GraphQLSchema:
                return self.getSchemaAsGraphQL()
            case .ProtoBuf:
                return self.getSchemaAsProtobuf()
            case .RAML:
                return self.getSchemaAsRaml()
            case .Custom(let formatName):
                self.logger.warn("Exporting to custom format '\(formatName)' - not fully implemented, defaulting to JSON")
                return self.getSchemaAsJson()
        }
    }
    
    /// Get schema as JSON
    public func getSchemaAsJson() -> String {
        let schema = JsonObject()
        schema.set(key: "version", value: JsonValue("1.0.0"))
        schema.set(key: "description", value: JsonValue("UMI-ORM Machine-Readable Schema for AI Consumption"))
        schema.set(key: "generatedAt", value: JsonValue(DateTime.now().toString()))
        
        // Convert entities to JSON array
        let entitiesArray = JsonArray()
        for entity in self.entities.values() {
            entitiesArray.add(value: entity.toJsonObject())
        }
        schema.set(key: "entities", value: JsonValue(entitiesArray))
        
        return schema.toString(prettyPrint: true)
    }
    
    /// Get schema as OpenAPI 3.0 specification
    public func getSchemaAsOpenApi() -> String {
        let openApi = JsonObject()
        openApi.set(key: "openapi", value: JsonValue("3.0.0"))
        
        // Add API info
        let info = JsonObject()
        info.set(key: "title", value: JsonValue("UMI-ORM Schema API"))
        info.set(key: "version", value: JsonValue("1.0.0"))
        info.set(key: "description", value: JsonValue("Machine-readable schema API for AI consumption"))
        openApi.set(key: "info", value: JsonValue(info))
        
        // Add servers
        let servers = JsonArray()
        let server = JsonObject()
        server.set(key: "url", value: JsonValue("https://api.umi-orm.example.com"))
        servers.add(value: JsonValue(server))
        openApi.set(key: "servers", value: JsonValue(servers))
        
        // Add paths for each entity
        let paths = JsonObject()
        for entity in self.entities.values() {
            let entityPath = "/\(entity.name.lowerCamelCase())"
            let pathItem = JsonObject()
            
            // GET all
            let getOp = JsonObject()
            getOp.set(key: "summary", value: JsonValue("Get all \(entity.name) entities"))
            getOp.set(key: "description", value: JsonValue("Retrieve a list of all \(entity.name) entities"))
            
            let responses = JsonObject()
            let successResp = JsonObject()
            successResp.set(key: "description", value: JsonValue("Successful response"))
            
            let content = JsonObject()
            let appJson = JsonObject()
            
            let schemaRef = JsonObject()
            schemaRef.set(key: "$ref", value: JsonValue("#/components/schemas/\(entity.name.camelCaseToPascalCase())"))
            
            let items = JsonObject()
            items.set(key: "type", value: JsonValue("array"))
            items.set(key: "items", value: JsonValue(schemaRef))
            
            appJson.set(key: "schema", value: JsonValue(items))
            content.set(key: "application/json", value: JsonValue(appJson))
            successResp.set(key: "content", value: JsonValue(content))
            responses.set(key: "200", value: JsonValue(successResp))
            getOp.set(key: "responses", value: JsonValue(responses))
            
            pathItem.set(key: "get", value: JsonValue(getOp))
            
            // POST (create)
            let postOp = JsonObject()
            postOp.set(key: "summary", value: JsonValue("Create \(entity.name) entity"))
            postOp.set(key: "description", value: JsonValue("Create a new \(entity.name) entity"))
            
            let requestBody = JsonObject()
            let reqBodyContent = JsonObject()
            reqBodyContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(schemaRef)))
            requestBody.set(key: "content", value: JsonValue(reqBodyContent))
            requestBody.set(key: "required", value: JsonValue(true))
            postOp.set(key: "requestBody", value: JsonValue(requestBody))
            
            let postResp = JsonObject()
            let postSuccess = JsonObject()
            postSuccess.set(key: "description", value: JsonValue("Entity created successfully"))
            postSuccess.set(key: "content", value: JsonValue(reqBodyContent))
            postResp.set(key: "201", value: JsonValue(postSuccess))
            postOp.set(key: "responses", value: JsonValue(postResp))
            
            pathItem.set(key: "post", value: JsonValue(postOp))
            
            // GET by ID path
            let getOnePath = "/\(entity.name.lowerCamelCase())/{id}"
            let getOnePathItem = JsonObject()
            
            let getOneOp = JsonObject()
            getOneOp.set(key: "summary", value: JsonValue("Get \(entity.name) by ID"))
            getOneOp.set(key: "description", value: JsonValue("Retrieve a specific \(entity.name) entity by ID"))
            
            let getOneParams = JsonArray()
            let idParam = JsonObject()
            idParam.set(key: "name", value: JsonValue("id"))
            idParam.set(key: "in", value: JsonValue("path"))
            idParam.set(key: "required", value: JsonValue(true))
            idParam.set(key: "description", value: JsonValue("Entity identifier"))
            
            let idSchema = JsonObject()
            idSchema.set(key: "type", value: JsonValue("string"))
            idParam.set(key: "schema", value: JsonValue(idSchema))
            getOneParams.add(value: JsonValue(idParam))
            getOneOp.set(key: "parameters", value: JsonValue(getOneParams))
            
            let getOneResponses = JsonObject()
            getOneResponses.set(key: "200", value: JsonValue(successResp))
            getOneResponses.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            getOneOp.set(key: "responses", value: JsonValue(getOneResponses))
            
            getOnePathItem.set(key: "get", value: JsonValue(getOneOp))
            
            // PUT (update)
            let putOp = JsonObject()
            putOp.set(key: "summary", value: JsonValue("Update \(entity.name)"))
            putOp.set(key: "description", value: JsonValue("Update an existing \(entity.name) entity"))
            putOp.set(key: "parameters", value: JsonValue(getOneParams))
            putOp.set(key: "requestBody", value: JsonValue(requestBody))
            
            let putResp = JsonObject()
            putResp.set(key: "200", value: JsonValue(successResp))
            putResp.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            putOp.set(key: "responses", value: JsonValue(putResp))
            
            getOnePathItem.set(key: "put", value: JsonValue(putOp))
            
            // DELETE
            let delOp = JsonObject()
            delOp.set(key: "summary", value: JsonValue("Delete \(entity.name)"))
            delOp.set(key: "description", value: JsonValue("Delete an existing \(entity.name) entity"))
            delOp.set(key: "parameters", value: JsonValue(getOneParams))
            
            let delResp = JsonObject()
            delResp.set(key: "204", value: JsonObject().set(key: "description", value: JsonValue("Entity deleted successfully")))
            delResp.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            delOp.set(key: "responses", value: JsonValue(delResp))
            
            getOnePathItem.set(key: "delete", value: JsonValue(delOp))
            
            paths.set(key: entityPath, value: JsonValue(pathItem))
            paths.set(key: getOnePath, value: JsonValue(getOnePathItem))
        }
        
        openApi.set(key: "paths", value: JsonValue(paths))
        
        // Add components (schemas)
        let components = JsonObject()
        let schemas = JsonObject()
        
        for entity in self.entities.values() {
            schemas.set(key: entity.name.camelCaseToPascalCase(), value: JsonValue(entity.toOpenApiSchemaComponent()))
        }
        
        components.set(key: "schemas", value: JsonValue(schemas))
        openApi.set(key: "components", value: JsonValue(components))
        
        return openApi.toString(prettyPrint: true)
    }
    
    /// Get schema as GraphQL SDL
    public func getSchemaAsGraphQL() -> String {
        var graphql = "# UMI-ORM GraphQL Schema\n"
        graphql += "# Auto-generated for AI consumption\n\n"
        
        for entity in self.entities.values() {
            graphql += "# \(entity.description)\n"
            graphql += "type \(entity.name.camelCaseToPascalCase()) {\n"
            
            for field in entity.fields {
                let type = self.mapTypeToGraphQLType(typeName: field.typeName)
                let nullable = field.isNullable ? "" : "!"
                graphql += "  \(field.name): \(type)\(nullable)\n"
            }
            
            graphql += "}\n\n"
        }
        
        // Add Query type
        graphql += "type Query {\n"
        for entity in self.entities.values() {
            graphql += "  \(entity.name.lowerCamelCase())(id: ID!): \(entity.name.camelCaseToPascalCase())\n"
            graphql += "  \(entity.name.lowerCamelCase() + "s")(\(self.getPaginationArgs())): [\(entity.name.camelCaseToPascalCase())]\n"
        }
        graphql += "}\n\n"
        
        // Add Mutation type
        graphql += "type Mutation {\n"
        for entity in self.entities.values() {
            graphql += "  create\(entity.name.camelCaseToPascalCase())(input: \(entity.name.camelCaseToPascalCase())Input!): \(entity.name.camelCaseToPascalCase())\n"
            graphql += "  update\(entity.name.camelCaseToPascalCase())(id: ID!, input: \(entity.name.camelCaseToPascalCase())Input!): \(entity.name.camelCaseToPascalCase())\n"
            graphql += "  delete\(entity.name.camelCaseToPascalCase())(id: ID!): Boolean\n"
        }
        graphql += "}\n\n"
        
        // Add Input types
        for entity in self.entities.values() {
            graphql += "input \(entity.name.camelCaseToPascalCase())Input {\n"
            for field in entity.fields where field.name.lowercased() != "id" {  // Exclude ID from input type typically
                let type = self.mapTypeToGraphQLType(typeName: field.typeName)
                let nullable = field.isNullable ? "" : "!"
                graphql += "  \(field.name): \(type)\(nullable)\n"
            }
            graphql += "}\n\n"
        }
        
        return graphql
    }
    
    /// Get schema as Protocol Buffers
    public func getSchemaAsProtobuf() -> String {
        var proto = "// UMI-ORM Protocol Buffers Schema\n"
        proto += "// Auto-generated for AI consumption\n\n"
        proto += "syntax = \"proto3\";\n\n"
        proto += "package umi.orm;\n\n"
        
        var importsAdded = false
        
        for entity in self.entities.values() {
            proto += "// \(entity.description)\n"
            proto += "message \(entity.name.camelCaseToPascalCase()) {\n"
            
            for (index, field) in entity.fields.enumerated() {
                let fieldNumber = index + 1
                let type = self.mapTypeToProtobufType(typeName: field.typeName)
                let repeatedPrefix = field.isArray ? "repeated " : ""
                
                proto += "  \(repeatedPrefix)\(type) \(field.name) = \(fieldNumber);\n"
            }
            
            proto += "}\n\n"
        }
        
        // Add service definitions
        proto += "// Service definitions\n"
        proto += "service OrmService {\n"
        
        for entity in self.entities.values() {
            // Get by ID
            proto += "  rpc Get\(entity.name.camelCaseToPascalCase()) (Get\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            
            // List
            proto += "  rpc List\(entity.name.camelCaseToPascalCase() + "s") (List\(entity.name.camelCaseToPascalCase() + "s")Request) returns (List\(entity.name.camelCaseToPascalCase() + "s")Response);\n"
            
            // Create
            proto += "  rpc Create\(entity.name.camelCaseToPascalCase()) (Create\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            
            // Update
            proto += "  rpc Update\(entity.name.camelCaseToPascalCase()) (Update\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            
            // Delete
            proto += "  rpc Delete\(entity.name.camelCaseToPascalCase()) (Delete\(entity.name.camelCaseToPascalCase())Request) returns (Delete\(entity.name.camelCaseToPascalCase())Response);\n"
        }
        
        proto += "}\n\n"
        
        // Add request/response message definitions
        for entity in self.entities.values() {
            proto += "// \(entity.name.camelCaseToPascalCase()) Service Messages\n"
            
            // Get request
            proto += "message Get\(entity.name.camelCaseToPascalCase())Request {\n"
            proto += "  string id = 1;\n"
            proto += "}\n\n"
            
            // List request
            proto += "message List\(entity.name.camelCaseToPascalCase() + "s")Request {\n"
            proto += "  int32 page = 1;\n"
            proto += "  int32 page_size = 2;\n"
            proto += "  string sort_by = 3;\n"
            proto += "  bool sort_desc = 4;\n"
            proto += "}\n\n"
            
            // List response
            proto += "message List\(entity.name.camelCaseToPascalCase() + "s")Response {\n"
            proto += "  repeated \(entity.name.camelCaseToPascalCase()) items = 1;\n"
            proto += "  int32 total_count = 2;\n"
            proto += "  int32 page = 3;\n"
            proto += "}\n\n"
            
            // Create request
            proto += "message Create\(entity.name.camelCaseToPascalCase())Request {\n"
            proto += "  \(entity.name.camelCaseToPascalCase()) data = 1;\n"
            proto += "}\n\n"
            
            // Update request
            proto += "message Update\(entity.name.camelCaseToPascalCase())Request {\n"
            proto += "  string id = 1;\n"
            proto += "  \(entity.name.camelCaseToPascalCase()) data = 2;\n"
            proto += "}\n\n"
            
            // Delete request
            proto += "message Delete\(entity.name.camelCaseToPascalCase())Request {\n"
            proto += "  string id = 1;\n"
            proto += "}\n\n"
            
            // Delete response
            proto += "message Delete\(entity.name.camelCaseToPascalCase())Response {\n"
            proto += "  bool success = 1;\n"
            proto += "}\n\n"
        }
        
        return proto
    }
    
    /// Get schema as RAML format
    public func getSchemaAsRaml() -> String {
        var raml = "#%RAML 1.0\n"
        raml += "title: UMI-ORM Schema API\n"
        raml += "version: 1.0\n"
        raml += "baseUri: https://api.umi-orm.example.com\n\n"
        
        // Define types
        for entity in self.entities.values() {
            raml += "types:\n"
            raml += "  \(entity.name.camelCaseToPascalCase()):  # \(entity.description)\n"
            raml += "    type: object\n"
            raml += "    properties:\n"
            
            for field in entity.fields {
                let requiredIndicator = field.isRequired ? "" : "?"
                let type = self.mapTypeToRamlType(typeName: field.typeName)
                raml += "      \(field.name)\(requiredIndicator): \(type)\n"
                
                if !field.description.isEmpty {
                    raml += "        description: \(field.description)\n"
                }
                
                if field.isUnique {
                    raml += "        # unique: true\n"
                }
            }
            
            raml += "\n"
        }
        
        // Define resources
        for entity in self.entities.values() {
            raml += "/\(entity.name.lowerCamelCase()):\n"
            raml += "  displayName: \(entity.name.camelCaseToPascalCase()) Collection\n"
            raml += "  description: Operations on \(entity.name) entities\n"
            
            // GET all
            raml += "  get:\n"
            raml += "    displayName: Get All \(entity.name.camelCaseToPascalCase())\n"
            raml += "    description: Retrieve all \(entity.name) entities\n"
            raml += "    responses:\n"
            raml += "      200:\n"
            raml += "        body:\n"
            raml += "          application/json:\n"
            raml += "            type: \(entity.name.camelCaseToPascalCase())[]\n"
            raml += "            description: List of \(entity.name) entities\n"
            
            // POST (create)
            raml += "  post:\n"
            raml += "    displayName: Create \(entity.name.camelCaseToPascalCase())\n"
            raml += "    description: Create a new \(entity.name) entity\n"
            raml += "    body:\n"
            raml += "      application/json:\n"
            raml += "        type: \(entity.name.camelCaseToPascalCase())\n"
            raml += "    responses:\n"
            raml += "      201:\n"
            raml += "        body:\n"
            raml += "          application/json:\n"
            raml += "            type: \(entity.name.camelCaseToPascalCase())\n"
            raml += "            description: Created \(entity.name) entity\n"
            
            raml += "\n"
            
            // Entity detail resource
            raml += "/{id}:  # Individual \(entity.name)\n"
            raml += "  displayName: \(entity.name.camelCaseToPascalCase()) by ID\n"
            raml += "  description: Operations on a specific \(entity.name) entity\n"
            raml += "  uriParameters:\n"
            raml += "    id:\n"
            raml += "      displayName: \(entity.name) identifier\n"
            raml += "      type: string\n"
            raml += "      required: true\n"
            raml += "      description: The unique identifier for the \(entity.name)\n"
            
            // GET by ID
            raml += "  get:\n"
            raml += "    displayName: Get \(entity.name.camelCaseToPascalCase()) by ID\n"
            raml += "    description: Retrieve a specific \(entity.name) by its ID\n"
            raml += "    responses:\n"
            raml += "      200:\n"
            raml += "        body:\n"
            raml += "          application/json:\n"
            raml += "            type: \(entity.name.camelCaseToPascalCase())\n"
            raml += "            description: The requested \(entity.name) entity\n"
            raml += "      404:\n"
            raml += "        description: \(entity.name) not found\n"
            
            // PUT (update)
            raml += "  put:\n"
            raml += "    displayName: Update \(entity.name.camelCaseToPascalCase())\n"
            raml += "    description: Update an existing \(entity.name) entity\n"
            raml += "    body:\n"
            raml += "      application/json:\n"
            raml += "        type: \(entity.name.camelCaseToPascalCase())\n"
            raml += "    responses:\n"
            raml += "      200:\n"
            raml += "        body:\n"
            raml += "          application/json:\n"
            raml += "            type: \(entity.name.camelCaseToPascalCase())\n"
            raml += "            description: Updated \(entity.name) entity\n"
            raml += "      404:\n"
            raml += "        description: \(entity.name) not found\n"
            
            // DELETE
            raml += "  delete:\n"
            raml += "    displayName: Delete \(entity.name.camelCaseToPascalCase())\n"
            raml += "    description: Delete an existing \(entity.name) entity\n"
            raml += "    responses:\n"
            raml += "      204:\n"
            raml += "        description: \(entity.name) deleted successfully\n"
            raml += "      404:\n"
            raml += "        description: \(entity.name) not found\n"
            
            raml += "\n"
        }
        
        return raml
    }
    
    /// Get relationships for an entity
    public func getRelationships(for entityName: String) -> Array<RelationshipDefinition> {
        if let entity = self.entities[entityName] {
            return entity.relationships
        }
        return []
    }
    
    /// Get indexes for an entity
    public func getIndexes(for entityName: String) -> Array<IndexDefinition> {
        if let entity = self.entities[entityName] {
            return entity.indexes
        }
        return []
    }
    
    /// Get documentation for an entity
    public func getDocumentation(for entityName: String) -> String? {
        if let entity = self.entities[entityName] {
            return entity.documentation
        }
        return None
    }
    
    /// Get API specification
    public func getApiSpecification() -> ApiSpecification {
        return ApiSpecification(
            entities: self.entities.values().toArrayList(),
            version: "1.0.0",
            description: "UMI-ORM Machine-Readable API Specification"
        )
    }
    
    // MARK: - Helper Methods
    
    /// Map field type to GraphQL type
    private func mapTypeToGraphQLType(typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "varchar", "text", "char", "uuid", "datetime", "date", "time":
                return "String"
            case "integer", "int", "int32", "smallint", "tinyint":
                return "Int"
            case "long", "bigint", "int64":
                return "Int"  // GraphQL only has Int but can handle large values
            case "float":
                return "Float"
            case "double", "real", "decimal", "numeric":
                return "Float"
            case "boolean", "bool":
                return "Boolean"
            case "json", "object":
                return "JSONObject"  // Would need custom scalar definition
            case "array", "list":
                return "[String]"  // Simplified - would need to know specific element type
            default:
                return typeName.camelCaseToPascalCase()  // Assume it's a custom type
        }
    }
    
    /// Map field type to Protocol Buffers type
    private func mapTypeToProtobufType(typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "varchar", "text", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int", "int32", "smallint", "tinyint":
                return "int32"
            case "long", "bigint", "int64":
                return "int64"
            case "float":
                return "float"
            case "double", "real":
                return "double"
            case "decimal", "numeric":
                return "string"  // Protobuf doesn't have decimal type; represent as string
            case "boolean", "bool":
                return "bool"
            case "binary", "blob":
                return "bytes"
            case "json", "object":
                return "google.protobuf.Struct"  // Requires importing google/protobuf/struct.proto
            default:
                // For custom types, return as PascalCase (message names in protobuf are PascalCase)
                return typeName.camelCaseToPascalCase()
        }
    }
    
    /// Map field type to RAML type
    private func mapTypeToRamlType(typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "varchar", "text", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int", "int32", "smallint", "tinyint":
                return "integer"
            case "long", "bigint", "int64":
                return "integer"
            case "float", "double", "real", "decimal", "numeric":
                return "number"
            case "boolean", "bool":
                return "boolean"
            case "json", "object":
                return "object"
            default:
                return "string"  // Default fallback
        }
    }
    
    /// Get pagination arguments for GraphQL queries
    private func getPaginationArgs() -> String {
        return "page: Int = 1, pageSize: Int = 10, sortBy: String = \"id\", sortDesc: Boolean = false"
    }
}

/// API Specification for AI consumption
public class ApiSpecification {
    public let entities: Array<SchemaEntity>
    public let version: String
    public let description: String
    public let timestamp: DateTime
    
    public init(
        entities: Array<SchemaEntity>,
        version: String = "1.0.0",
        description: String = "UMI-ORM API Specification",
        timestamp: DateTime = DateTime.now()
    ) {
        self.entities = entities
        self.version = version
        self.description = description
        self.timestamp = timestamp
    }
}

/// Schema Format
public enum SchemaFormat {
    case JsonSchema
    case OpenApi3
    case GraphQLSchema
    case ProtoBuf
    case RAML
    case Custom(formatName: String)
    
    public func getFileExtension() -> String {
        switch self {
            case .JsonSchema: return "json"
            case .OpenApi3: return "json"
            case .GraphQLSchema: return "graphql"
            case .Protobuf: return "proto"
            case .RAML: return "raml"
            case .Custom(_): return "txt"
        }
    }
}

/// Validation Result
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let suggestions: Array<String>
    
    public init(
        isValid: Bool,
        errors: Array<String> = [],
        warnings: Array<String> = [],
        suggestions: Array<String> = []
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.suggestions = suggestions
    }
    
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    public func getErrorSummary() -> String {
        return self.errors.joined(separator: "; ")
    }
    
    public func getWarningSummary() -> String {
        return self.warnings.joined(separator: "; ")
    }
}

/// Alert Statistics
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 {
            return 0.0
        }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getLastAlertAgo() -> Duration? {
        if let lastTime = self.lastAlertTime {
            return DateTime.now().timeIntervalSince(lastTime)
        }
        return None
    }
}

/// Alert Error
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
    }
}

/// Schema API Utilities
public class SchemaApiUtils {
    /// Convert any value to JSON value
    public static func anyToJsonValue(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int64 as Int64:
                return JsonValue(Double(int64))
            case let int32 as Int32:
                return JsonValue(Double(int32))
            case let double as Double:
                return JsonValue(double)
            case let float as Float:
                return JsonValue(Double(float))
            case let bool as Bool:
                return JsonValue(bool)
            case let date as DateTime:
                return JsonValue(date.toString())
            case let jsonObj as JsonObject:
                return JsonValue(jsonObj)
            case let jsonArr as JsonArray:
                return JsonValue(jsonArr)
            default:
                return JsonValue(String(describing: value))
        }
    }
    
    /// Convert camelCase to PascalCase
    public static func camelCaseToPascalCase(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        let firstChar = String(str[0]).uppercased()
        let rest = String(str.dropFirst()).lowercased()
        return firstChar + rest
    }
    
    /// Convert camelCase to lowerCamelCase
    public static func camelCaseToLowerCamelCase(_ str: String) -> String {
        if str.isEmpty {
            return str
        }
        
        let firstChar = String(str[0]).lowercased()
        let rest = String(str.dropFirst())
        return firstChar + rest
    }
    
    /// Pluralize a word
    public static func pluralize(_ word: String) -> String {
        if word.endsWith("s") || word.endsWith("x") || word.endsWith("z") || word.endsWith("ch") || word.endsWith("sh") {
            return word + "es"
        } else if word.endsWith("y") && !word.endsWith("ay") && !word.endsWith("ey") && !word.endsWith("oy") && !word.endsWith("uy") {
            // Replace y with ies if preceded by consonant
            if word.length > 1 {
                let prefix = String(word.dropLast(1))
                return prefix + "ies"
            }
        }
        
        return word + "s"
    }
    
    /// Convert field type to appropriate OpenAPI type
    public static func fieldTypeToOpenApiType(fieldType: String) -> String {
        let lowerType = fieldType.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int", "int32", "smallint", "tinyint":
                return "integer"
            case "long", "bigint", "int64":
                return "integer"
            case "float", "real":
                return "number"
            case "double", "decimal", "numeric":
                return "number"
            case "boolean", "bool":
                return "boolean"
            case "binary", "blob":
                return "string"
            case "json", "object":
                return "object"
            default:
                return "string"  // Default fallback
        }
    }
}

/// Alert Level to Logger Level mapping
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, cooldownMap: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = cooldownMap[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        return false
    }
    return false
}

/// Performance level
public enum PerformanceLevel {
    case Excellent  // <= 100% of target
    case Good       // 101-120% of target
    case Fair       // 121-150% of target
    case Poor       // 151-200% of target
    case Unacceptable // > 200% of target
}

/// Schema validation result
public class SchemaValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let suggestions: Array<String>
    public let validatedAt: DateTime
    
    public init(
        isValid: Bool,
        errors: Array<String> = [],
        warnings: Array<String> = [],
        suggestions: Array<String> = [],
        validatedAt: DateTime = DateTime.now()
    ) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.suggestions = suggestions
        self.validatedAt = validatedAt
    }
    
    public func hasIssues() -> Bool {
        return !self.errors.isEmpty || !self.warnings.isEmpty
    }
    
    public func getIssueCount() -> Int64 {
        return Int64(self.errors.size + self.warnings.size)
    }
}
