/*
 * UMI-ORM - Machine-Readable Schema API for AI Consumption
 *
 * This file implements a machine-readable schema API specifically designed
 * for AI systems to understand the ORM structure and generate appropriate code.
 */

package umi_orm.api.schema

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.json.*
import umi_orm.core.*
import umi_orm.core.database.*
import umi_orm.core.schema.*
import umi_orm.core.query.*
import umi_orm.utils.*

/// Field Definition for Schema API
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
    public let example: Any?
    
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
        example: Any? = None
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
        self.example = example
    }
    
    public func toJsonObject() -> JsonObject {
        let obj = JsonObject()
        obj.set(key: "name", value: JsonValue(self.name))
        obj.set(key: "typeName", value: JsonValue(self.typeName))
        obj.set(key: "description", value: JsonValue(self.description))
        obj.set(key: "isRequired", value: JsonValue(self.isRequired))
        obj.set(key: "isNullable", value: JsonValue(self.isNullable))
        obj.set(key: "isUnique", value: JsonValue(self.isUnique))
        obj.set(key: "isIndexed", value: JsonValue(self.isIndexed))
        obj.set(key: "isPrimaryKey", value: JsonValue(self.isPrimaryKey))
        obj.set(key: "isAutoIncrement", value: JsonValue(self.isAutoIncrement))
        
        if let defaultValue = self.defaultValue {
            obj.set(key: "defaultValue", value: SchemaApiUtils.anyToJson(value: defaultValue))
        }
        
        if let maxLength = self.maxLength {
            obj.set(key: "maxLength", value: JsonValue(Double(maxLength)))
        }
        
        if let minLength = self.minLength {
            obj.set(key: "minLength", value: JsonValue(Double(minLength)))
        }
        
        if let pattern = self.pattern {
            obj.set(key: "pattern", value: JsonValue(pattern))
        }
        
        if let minimum = self.minimum {
            obj.set(key: "minimum", value: JsonValue(minimum))
        }
        
        if let maximum = self.maximum {
            obj.set(key: "maximum", value: JsonValue(maximum))
        }
        
        if let example = self.example {
            obj.set(key: "example", value: SchemaApiUtils.anyToJson(value: example))
        }
        
        return obj
    }
}

/// Entity Definition for Schema API
public class SchemaEntity {
    public let name: String
    public let description: String
    public let fields: Array<SchemaField>
    public let primaryKey: Array<String>
    public let indexes: Array<IndexDefinition>
    public let relationships: Array<RelationshipDefinition>
    public let documentation: String?
    public let examples: Array<ExampleDefinition>
    
    public init(
        name: String,
        description: String = "",
        fields: Array<SchemaField> = [],
        primaryKey: Array<String> = [],
        indexes: Array<IndexDefinition> = [],
        relationships: Array<RelationshipDefinition> = [],
        documentation: String? = None,
        examples: Array<ExampleDefinition> = []
    ) {
        self.name = name
        self.description = description
        self.fields = fields
        self.primaryKey = primaryKey.isEmpty ? ["id"] : primaryKey  // Default primary key
        self.indexes = indexes
        self.relationships = relationships
        self.documentation = documentation
        self.examples = examples
    }
    
    public func toJsonObject() -> JsonObject {
        let obj = JsonObject()
        obj.set(key: "name", value: JsonValue(self.name))
        obj.set(key: "description", value: JsonValue(self.description))
        
        // Convert fields to JSON array
        let fieldsArray = JsonArray()
        for field in self.fields {
            fieldsArray.add(value: JsonValue(field.toJsonObject()))
        }
        obj.set(key: "fields", value: JsonValue(fieldsArray))
        
        // Set primary key
        let primaryKeyArray = JsonArray()
        for key in self.primaryKey {
            primaryKeyArray.add(value: JsonValue(key))
        }
        obj.set(key: "primaryKey", value: JsonValue(primaryKeyArray))
        
        // Convert indexes to JSON array
        let indexesArray = JsonArray()
        for index in self.indexes {
            indexesArray.add(value: JsonValue(index.toJsonObject()))
        }
        obj.set(key: "indexes", value: JsonValue(indexesArray))
        
        // Convert relationships to JSON array
        let relationshipsArray = JsonArray()
        for relationship in self.relationships {
            relationshipsArray.add(value: JsonValue(relationship.toJsonObject()))
        }
        obj.set(key: "relationships", value: JsonValue(relationshipsArray))
        
        // Convert examples to JSON array
        let examplesArray = JsonArray()
        for example in self.examples {
            examplesArray.add(value: JsonValue(example.toJsonObject()))
        }
        obj.set(key: "examples", value: JsonValue(examplesArray))
        
        if let docs = self.documentation {
            obj.set(key: "documentation", value: JsonValue(docs))
        }
        
        return obj
    }
}

/// Index Definition
public class IndexDefinition {
    public let name: String
    public let fields: Array<String>
    public let isUnique: Bool
    public let indexType: IndexType
    
    public init(
        name: String,
        fields: Array<String>,
        isUnique: Bool = false,
        indexType: IndexType = .BTree
    ) {
        self.name = name
        self.fields = fields
        self.isUnique = isUnique
        self.indexType = indexType
    }
    
    public func toJsonObject() -> JsonObject {
        let obj = JsonObject()
        obj.set(key: "name", value: JsonValue(self.name))
        obj.set(key: "isUnique", value: JsonValue(self.isUnique))
        obj.set(key: "indexType", value: JsonValue(self.indexType.toString()))
        
        // Convert fields array to JSON
        let fieldsArray = JsonArray()
        for field in self.fields {
            fieldsArray.add(value: JsonValue(field))
        }
        obj.set(key: "fields", value: JsonValue(fieldsArray))
        
        return obj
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
    public let sourceField: String
    public let targetEntity: String
    public let targetField: String
    public let onDelete: ReferentialAction
    public let onUpdate: ReferentialAction
    public let description: String
    
    public init(
        name: String,
        type: RelationshipType,
        sourceField: String,
        targetEntity: String,
        targetField: String,
        onDelete: ReferentialAction = .Restrict,
        onUpdate: ReferentialAction = .Restrict,
        description: String = ""
    ) {
        self.name = name
        self.type = type
        self.sourceField = sourceField
        self.targetEntity = targetEntity
        self.targetField = targetField
        self.onDelete = onDelete
        self.onUpdate = onUpdate
        self.description = description
    }
    
    public func toJsonObject() -> JsonObject {
        let obj = JsonObject()
        obj.set(key: "name", value: JsonValue(self.name))
        obj.set(key: "type", value: JsonValue(self.type.toString()))
        obj.set(key: "sourceField", value: JsonValue(self.sourceField))
        obj.set(key: "targetEntity", value: JsonValue(self.targetEntity))
        obj.set(key: "targetField", value: JsonValue(self.targetField))
        obj.set(key: "onDelete", value: JsonValue(self.onDelete.toString()))
        obj.set(key: "onUpdate", value: JsonValue(self.onUpdate.toString()))
        obj.set(key: "description", value: JsonValue(self.description))
        return obj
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
    public let name: String
    public let description: String
    public let data: HashMap<String, Any>
    public let queryExample: String?
    
    public init(
        name: String,
        description: String = "",
        data: HashMap<String, Any>,
        queryExample: String? = None
    ) {
        self.name = name
        self.description = description
        self.data = data
        self.queryExample = queryExample
    }
    
    public func toJsonObject() -> JsonObject {
        let obj = JsonObject()
        obj.set(key: "name", value: JsonValue(self.name))
        obj.set(key: "description", value: JsonValue(self.description))
        
        // Convert data HashMap to JSON object
        let dataObj = JsonObject()
        for (key, value) in self.data {
            dataObj.set(key: key, value: SchemaApiUtils.anyToJson(value: value))
        }
        obj.set(key: "data", value: JsonValue(dataObj))
        
        if let queryEx = self.queryExample {
            obj.set(key: "queryExample", value: JsonValue(queryEx))
        }
        
        return obj
    }
}

/// Schema API Configuration
public class SchemaApiConfig {
    public var includeDocumentation: Bool
    public var includeExamples: Bool
    public var includeIndexes: Bool
    public var includeRelationships: Bool
    public var includeConstraints: Bool
    public var format: SchemaFormat
    public var enableValidation: Bool
    public var exposeInternalFields: Bool
    public var includePerformanceHints: Bool
    public var aiOptimized: Bool
    
    public init(
        includeDocumentation: Bool = true,
        includeExamples: Bool = true,
        includeIndexes: Bool = true,
        includeRelationships: Bool = true,
        includeConstraints: Bool = true,
        format: SchemaFormat = .JSONSchema,
        enableValidation: Bool = true,
        exposeInternalFields: Bool = false,
        includePerformanceHints: Bool = true,
        aiOptimized: Bool = true
    ) {
        self.includeDocumentation = includeDocumentation
        self.includeExamples = includeExamples
        self.includeIndexes = includeIndexes
        self.includeRelationships = includeRelationships
        self.includeConstraints = includeConstraints
        self.format = format
        self.enableValidation = enableValidation
        self.exposeInternalFields = exposeInternalFields
        self.includePerformanceHints = includePerformanceHints
        self.aiOptimized = aiOptimized
    }
}

/// Schema Format
public enum SchemaFormat {
    case OpenApi3
    case JSONSchema
    case GraphQLSchema
    case RAML
    case ProtoBuf
    case Custom(formatName: String)
    
    public func getFileExtension() -> String {
        switch self {
            case .OpenApi3: return "json"
            case .JSONSchema: return "json"
            case .GraphQLSchema: return "graphql"
            case .RAML: return "raml"
            case .ProtoBuf: return "proto"
            case .Custom(_): return "json"
        }
    }
}

/// Schema API Interface
public interface SchemaApiProtocol {
    func getSchema(entityName: String?) -> Array<SchemaEntity>
    func getEntity(name: String) -> SchemaEntity?
    func getField(entity: String, field: String) -> SchemaField?
    func searchEntities(query: String) -> Array<SchemaEntity>
    func validateEntity(entity: Any, name: String) -> ValidationResult
    func exportSchema(format: SchemaFormat) -> String
    func getSchemaAsJson() -> String
    func getSchemaAsOpenApi() -> String
    func getSchemaAsGraphQL() -> String
    func getSchemaAsProtobuf() -> String
    func getRelationships(entity: String) -> Array<RelationshipDefinition>
    func getIndexes(entity: String) -> Array<IndexDefinition>
    func getDocumentation(entity: String) -> String?
}

/// Schema API Implementation
public class SchemaApi : SchemaApiProtocol {
    private var schemaRegistry: SchemaRegistry
    private var config: SchemaApiConfig
    private var logger: Logger
    
    public init(schemaRegistry: SchemaRegistry, config: SchemaApiConfig = SchemaApiConfig()) {
        self.schemaRegistry = schemaRegistry
        self.config = config
        self.logger = Logger.getLogger(for: "SchemaApi")
    }
    
    /// Get the complete schema or a specific entity
    public func getSchema(entityName: String? = None) -> Array<SchemaEntity> {
        if let name = entityName {
            if let entity = self.getEntity(name: name) {
                return [entity]
            } else {
                return []
            }
        } else {
            // Return all entities
            return self.getAllEntities()
        }
    }
    
    /// Get a specific entity
    public func getEntity(name: String) -> SchemaEntity? {
        // Get the internal entity from the registry
        if let internalEntity = self.schemaRegistry.getEntity(name: name) {
            return self.convertToSchemaEntity(internalEntity: internalEntity)
        }
        return nil
    }
    
    /// Get a specific field from an entity
    public func getField(entity: String, field: String) -> SchemaField? {
        if let entitySchema = self.getEntity(name: entity) {
            for schemaField in entitySchema.fields {
                if schemaField.name == field {
                    return schemaField
                }
            }
        }
        return nil
    }
    
    /// Search for entities by name or description
    public func searchEntities(query: String) -> Array<SchemaEntity> {
        let allEntities = self.getAllEntities()
        let lowerQuery = query.lowercased()
        
        return allEntities.filter { entity in
            entity.name.lowercased().contains(lowerQuery) || 
            entity.description.lowercased().contains(lowerQuery) ||
            entity.fields.contains { field in
                field.name.lowercased().contains(lowerQuery) ||
                field.description.lowercased().contains(lowerQuery)
            }
        }
    }
    
    /// Validate an entity against its schema
    public func validateEntity(entity: Any, name: String) -> ValidationResult {
        guard let schemaEntity = self.getEntity(name: name) else {
            return ValidationResult(
                isValid: false,
                errors: ["No schema definition found for entity: \(name)"],
                warnings: [],
                suggestions: []
            )
        }
        
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var suggestions: Array<String> = []
        
        // In a real implementation, we would use reflection to validate the entity
        // against the schema definition. For now, we'll return a basic validation.
        
        // Check that required fields are present (conceptual - would need reflection in real implementation)
        for field in schemaEntity.fields where field.isRequired {
            // In real implementation: check if field exists on entity and is not null
        }
        
        let isValid = errors.isEmpty
        
        return ValidationResult(
            isValid: isValid,
            errors: errors,
            warnings: warnings,
            suggestions: suggestions
        )
    }
    
    /// Export schema in the specified format
    public func exportSchema(format: SchemaFormat) -> String {
        switch format {
            case .JSONSchema:
                return self.getSchemaAsJson()
            case .OpenApi3:
                return self.getSchemaAsOpenApi()
            case .GraphQLSchema:
                return self.getSchemaAsGraphQL()
            case .ProtoBuf:
                return self.getSchemaAsProtobuf()
            case .RAML:
                return self.getSchemaAsRAML()
            case .Custom(let formatName):
                self.logger.warn("Exporting to custom format: \(formatName) - not implemented, falling back to JSON")
                return self.getSchemaAsJson()
        }
    }
    
    /// Get schema as JSON
    public func getSchemaAsJson() -> String {
        let allEntities = self.getAllEntities()
        var schemaObj = JsonObject()
        
        schemaObj.set(key: "version", value: JsonValue("1.0.0"))
        schemaObj.set(key: "description", value: JsonValue("UMI-ORM Schema Definition for AI Consumption"))
        schemaObj.set(key: "generatedAt", value: JsonValue(DateTime.now().toString()))
        
        let entitiesArray = JsonArray()
        for entity in allEntities {
            entitiesArray.add(value: JsonValue(entity.toJsonObject()))
        }
        schemaObj.set(key: "entities", value: JsonValue(entitiesArray))
        
        return schemaObj.toString(prettyPrint: true)
    }
    
    /// Get schema as OpenAPI 3.0
    public func getSchemaAsOpenApi() -> String {
        let openApi = JsonObject()
        openApi.set(key: "openapi", value: JsonValue("3.0.0"))
        
        let info = JsonObject()
        info.set(key: "title", value: JsonValue("UMI-ORM Schema API"))
        info.set(key: "version", value: JsonValue("1.0.0"))
        info.set(key: "description", value: JsonValue("Machine-readable schema for AI consumption"))
        openApi.set(key: "info", value: JsonValue(info))
        
        let servers = JsonArray()
        let server = JsonObject()
        server.set(key: "url", value: JsonValue("https://api.example.com"))
        servers.add(value: JsonValue(server))
        openApi.set(key: "servers", value: JsonValue(servers))
        
        // Define components (schemas)
        let components = JsonObject()
        let schemas = JsonObject()
        
        for entity in self.getAllEntities() {
            let entitySchema = JsonObject()
            entitySchema.set(key: "type", value: JsonValue("object"))
            entitySchema.set(key: "description", value: JsonValue(entity.description))
            
            // Define properties
            let properties = JsonObject()
            for field in entity.fields {
                let fieldProps = JsonObject()
                fieldProps.set(key: "type", value: JsonValue(self.mapTypeToOpenApiType(field.typeName)))
                
                if !field.description.isEmpty {
                    fieldProps.set(key: "description", value: JsonValue(field.description))
                }
                
                if field.isRequired {
                    fieldProps.set(key: "nullable", value: JsonValue(!field.isRequired))
                }
                
                if let example = field.example {
                    fieldProps.set(key: "example", value: SchemaApiUtils.anyToJson(value: example))
                }
                
                properties.set(key: field.name, value: JsonValue(fieldProps))
            }
            entitySchema.set(key: "properties", value: JsonValue(properties))
            
            // Required fields
            let required = JsonArray()
            for field in entity.fields where field.isRequired {
                required.add(value: JsonValue(field.name))
            }
            if !required.isEmpty {
                entitySchema.set(key: "required", value: JsonValue(required))
            }
            
            schemas.set(key: entity.name.camelCaseToPascalCase(), value: JsonValue(entitySchema))
        }
        
        components.set(key: "schemas", value: JsonValue(schemas))
        openApi.set(key: "components", value: JsonValue(components))
        
        // Define paths for API operations
        let paths = JsonObject()
        let entities = self.getAllEntities()
        
        for entity in entities {
            let entityPath = "/\(entity.name.lowerCamelCase())"
            
            // GET all
            let getOp = JsonObject()
            getOp.set(key: "summary", value: JsonValue("Get all \(entity.name)"))
            getOp.set(key: "description", value: JsonValue("Get a list of all \(entity.name) entities"))
            
            let getResp = JsonObject()
            let getContent = JsonObject()
            let getSchema = JsonObject()
            getSchema.set(key: "type", value: JsonValue("array"))
            let itemsRef = JsonObject()
            itemsRef.set(key: "$ref", value: JsonValue("#/components/schemas/\(entity.name.camelCaseToPascalCase())"))
            getSchema.set(key: "items", value: JsonValue(itemsRef))
            getContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(getSchema)))
            getResp.set(key: "200", value: JsonObject().set(key: "description", value: JsonValue("Successful response"))
                                              .set(key: "content", value: JsonValue(getContent)))
            getOp.set(key: "responses", value: JsonValue(getResp))
            
            var entityPathObj = JsonObject()
            entityPathObj.set(key: "get", value: JsonValue(getOp))
            
            // POST (create)
            let postOp = JsonObject()
            postOp.set(key: "summary", value: JsonValue("Create \(entity.name)"))
            postOp.set(key: "description", value: JsonValue("Create a new \(entity.name) entity"))
            
            let postReqBody = JsonObject()
            let postReqContent = JsonObject()
            let postReqSchemaRef = JsonObject()
            postReqSchemaRef.set(key: "$ref", value: JsonValue("#/components/schemas/\(entity.name.camelCaseToPascalCase())"))
            postReqContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(postReqSchemaRef)))
            postReqBody.set(key: "content", value: JsonValue(postReqContent))
            postOp.set(key: "requestBody", value: JsonValue(postReqBody))
            
            let postResp = JsonObject()
            let postRespContent = JsonObject()
            postRespContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(postReqSchemaRef)))
            postResp.set(key: "201", value: JsonObject().set(key: "description", value: JsonValue("Entity created successfully"))
                                             .set(key: "content", value: JsonValue(postRespContent)))
            postOp.set(key: "responses", value: JsonValue(postResp))
            
            entityPathObj.set(key: "post", value: JsonValue(postOp))
            paths.set(key: entityPath, value: JsonValue(entityPathObj))
            
            // Specific entity operations
            let entityIdPath = "/\(entity.name.lowerCamelCase())/{id}"
            let entityIdPathObj = JsonObject()
            
            // GET by ID
            let getOneOp = JsonObject()
            getOneOp.set(key: "summary", value: JsonValue("Get \(entity.name) by ID"))
            getOneOp.set(key: "description", value: JsonValue("Get a specific \(entity.name) by its ID"))
            
            let getOneParams = JsonArray()
            let idParam = JsonObject()
            idParam.set(key: "name", value: JsonValue("id"))
            idParam.set(key: "in", value: JsonValue("path"))
            idParam.set(key: "required", value: JsonValue(true))
            idParam.set(key: "description", value: JsonValue("\(entity.name) identifier"))
            let idSchema = JsonObject()
            idSchema.set(key: "type", value: JsonValue("string"))
            idParam.set(key: "schema", value: JsonValue(idSchema))
            getOneParams.add(value: JsonValue(idParam))
            getOneOp.set(key: "parameters", value: JsonValue(getOneParams))
            
            let getOneResp = JsonObject()
            let getOneRespContent = JsonObject()
            getOneRespContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(postReqSchemaRef)))
            getOneResp.set(key: "200", value: JsonObject().set(key: "description", value: JsonValue("Entity retrieved successfully"))
                                              .set(key: "content", value: JsonValue(getOneRespContent)))
            getOneResp.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            getOneOp.set(key: "responses", value: JsonValue(getOneResp))
            
            entityIdPathObj.set(key: "get", value: JsonValue(getOneOp))
            
            // PUT (update)
            let putOp = JsonObject()
            putOp.set(key: "summary", value: JsonValue("Update \(entity.name)"))
            putOp.set(key: "description", value: JsonValue("Update an existing \(entity.name) entity"))
            
            putOp.set(key: "parameters", value: JsonValue(getOneParams))
            
            let putReqBody = JsonObject()
            putReqBody.set(key: "content", value: JsonValue(postReqContent))
            putOp.set(key: "requestBody", value: JsonValue(putReqBody))
            
            let putResp = JsonObject()
            putRespContent.set(key: "application/json", value: JsonObject().set(key: "schema", value: JsonValue(postReqSchemaRef)))
            putResp.set(key: "200", value: JsonObject().set(key: "description", value: JsonValue("Entity updated successfully"))
                                           .set(key: "content", value: JsonValue(putRespContent)))
            putResp.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            putOp.set(key: "responses", value: JsonValue(putResp))
            
            entityIdPathObj.set(key: "put", value: JsonValue(putOp))
            
            // DELETE
            let delOp = JsonObject()
            delOp.set(key: "summary", value: JsonValue("Delete \(entity.name)"))
            delOp.set(key: "description", value: JsonValue("Delete an existing \(entity.name) entity"))
            delOp.set(key: "parameters", value: JsonValue(getOneParams))
            
            let delResp = JsonObject()
            delResp.set(key: "204", value: JsonObject().set(key: "description", value: JsonValue("Entity deleted successfully")))
            delResp.set(key: "404", value: JsonObject().set(key: "description", value: JsonValue("Entity not found")))
            delOp.set(key: "responses", value: JsonValue(delResp))
            
            entityIdPathObj.set(key: "delete", value: JsonValue(delOp))
            paths.set(key: entityIdPath, value: JsonValue(entityIdPathObj))
        }
        
        openApi.set(key: "paths", value: JsonValue(paths))
        
        return openApi.toString(prettyPrint: true)
    }
    
    /// Get schema as GraphQL SDL
    public func getSchemaAsGraphQL() -> String {
        var graphQLSchema = "# Auto-generated GraphQL Schema for UMI-ORM\n\n"
        graphQLSchema += "# This schema is designed for AI consumption\n\n"
        
        for entity in self.getAllEntities() {
            graphQLSchema += "# \(entity.description)\n"
            graphQLSchema += "type \(entity.name.camelCaseToPascalCase()) {\n"
            
            for field in entity.fields {
                let type = self.mapTypeToGraphQLType(field.typeName)
                let nullable = field.isNullable ? "" : "!"
                graphQLSchema += "  \(field.name): \(type)\(nullable)\n"
            }
            
            graphQLSchema += "}\n\n"
        }
        
        // Add Query type
        graphQLSchema += "type Query {\n"
        for entity in self.getAllEntities() {
            graphQLSchema += "  \(entity.name.lowerCamelCase())(id: ID!): \(entity.name.camelCaseToPascalCase())\n"
            graphQLSchema += "  \(entity.name.lowerCamelCasePlural()): [\(entity.name.camelCaseToPascalCase())]\n"
        }
        graphQLSchema += "}\n\n"
        
        // Add Mutation type
        graphQLSchema += "type Mutation {\n"
        for entity in self.getAllEntities() {
            graphQLSchema += "  create\(entity.name.camelCaseToPascalCase())(input: \(entity.name.camelCaseToPascalCase())Input!): \(entity.name.camelCaseToPascalCase())\n"
            graphQLSchema += "  update\(entity.name.camelCaseToPascalCase())(id: ID!, input: \(entity.name.camelCaseToPascalCase())Input!): \(entity.name.camelCaseToPascalCase())\n"
            graphQLSchema += "  delete\(entity.name.camelCaseToPascalCase())(id: ID!): Boolean\n"
        }
        graphQLSchema += "}\n\n"
        
        // Add Input types
        for entity in self.getAllEntities() {
            graphQLSchema += "input \(entity.name.camelCaseToPascalCase())Input {\n"
            for field in entity.fields {
                if field.name.lowercased() != "id" {  // Usually don't include ID in input
                    let type = self.mapTypeToGraphQLType(field.typeName)
                    let nullable = field.isNullable ? "" : "!"
                    graphQLSchema += "  \(field.name): \(type)\(nullable)\n"
                }
            }
            graphQLSchema += "}\n\n"
        }
        
        return graphQLSchema
    }
    
    /// Get schema as Protocol Buffers
    public func getSchemaAsProtobuf() -> String {
        var protoSchema = "// Auto-generated Protocol Buffers Schema for UMI-ORM\n"
        protoSchema += "// This schema is optimized for AI consumption\n\n"
        protoSchema += "syntax = \"proto3\";\n\n"
        protoSchema += "package umi_orm;\n\n"
        
        for entity in self.getAllEntities() {
            protoSchema += "// \(entity.description)\n"
            protoSchema += "message \(entity.name.camelCaseToPascalCase()) {\n"
            
            for (index, field) in entity.fields.enumerated() {
                let fieldNumber = Int32(index + 1)  // Field numbers start at 1
                let pbType = self.mapTypeToProtobufType(field.typeName)
                let repeatedPrefix = field.isArray ? "repeated " : ""
                
                protoSchema += "  \(repeatedPrefix)\(pbType) \(field.name) = \(fieldNumber);\n"
            }
            
            protoSchema += "}\n\n"
        }
        
        // Add service definitions
        protoSchema += "// Service definitions\n"
        protoSchema += "service OrmService {\n"
        
        for entity in self.getAllEntities() {
            protoSchema += "  rpc Get\(entity.name.camelCaseToPascalCase()) (Get\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            protoSchema += "  rpc List\(entity.name.camelCaseToPascalCase() + "s") (List\(entity.name.camelCaseToPascalCase() + "s")Request) returns (List\(entity.name.camelCaseToPascalCase() + "s")Response);\n"
            protoSchema += "  rpc Create\(entity.name.camelCaseToPascalCase()) (Create\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            protoSchema += "  rpc Update\(entity.name.camelCaseToPascalCase()) (Update\(entity.name.camelCaseToPascalCase())Request) returns (\(entity.name.camelCaseToPascalCase()));\n"
            protoSchema += "  rpc Delete\(entity.name.camelCaseToPascalCase()) (Delete\(entity.name.camelCaseToPascalCase())Request) returns (Delete\(entity.name.camelCaseToPascalCase())Response);\n"
        }
        
        protoSchema += "}\n\n"
        
        // Add request/response messages
        for entity in self.getAllEntities() {
            protoSchema += "// \(entity.name.camelCaseToPascalCase()) Service Messages\n"
            
            // Get request
            protoSchema += "message Get\(entity.name.camelCaseToPascalCase())Request {\n"
            protoSchema += "  string id = 1;\n"
            protoSchema += "}\n\n"
            
            // List request
            protoSchema += "message List\(entity.name.camelCaseToPascalCase() + "s")Request {\n"
            protoSchema += "  int32 limit = 1;\n"
            protoSchema += "  int32 offset = 2;\n"
            protoSchema += "}\n\n"
            
            // List response
            protoSchema += "message List\(entity.name.camelCaseToPascalCase() + "s")Response {\n"
            protoSchema += "  repeated \(entity.name.camelCaseToPascalCase()) items = 1;\n"
            protoSchema += "  int32 total_count = 2;\n"
            protoSchema += "}\n\n"
            
            // Create request
            protoSchema += "message Create\(entity.name.camelCaseToPascalCase())Request {\n"
            protoSchema += "  \(entity.name.camelCaseToPascalCase()) data = 1;\n"
            protoSchema += "}\n\n"
            
            // Update request
            protoSchema += "message Update\(entity.name.camelCaseToPascalCase())Request {\n"
            protoSchema += "  string id = 1;\n"
            protoSchema += "  \(entity.name.camelCaseToPascalCase()) data = 2;\n"
            protoSchema += "}\n\n"
            
            // Delete request
            protoSchema += "message Delete\(entity.name.camelCaseToPascalCase())Request {\n"
            protoSchema += "  string id = 1;\n"
            protoSchema += "}\n\n"
            
            // Delete response
            protoSchema += "message Delete\(entity.name.camelCaseToPascalCase())Response {\n"
            protoSchema += "  bool success = 1;\n"
            protoSchema += "}\n\n"
        }
        
        return protoSchema
    }
    
    /// Get schema as RAML
    public func getSchemaAsRAML() -> String {
        var raml = "#%RAML 1.0\n"
        raml += "title: UMI-ORM API\n"
        raml += "version: 1.0.0\n"
        raml += "baseUri: https://api.example.com\n"
        raml += "mediaType: application/json\n\n"
        
        // Define types
        for entity in self.getAllEntities() {
            raml += "\(entity.name):\n"
            raml += "  type: object\n"
            raml += "  description: \(entity.description)\n"
            
            // Define properties
            raml += "  properties:\n"
            for field in entity.fields {
                raml += "    \(field.name)?:\n"
                raml += "      type: \(self.mapTypeToRamlType(field.typeName))\n"
                
                if !field.description.isEmpty {
                    raml += "      description: \(field.description)\n"
                }
                
                if !field.isNullable {
                    raml += "      required: true\n"
                }
                
                if let example = field.example {
                    raml += "      example: \(String(describing: example))\n"
                }
            }
            
            raml += "\n"
        }
        
        // Define resources
        for entity in self.getAllEntities() {
            raml += "/\(entity.name.lowerCamelCase()):\n"
            raml += "  displayName: \(entity.name.camelCaseToPascalCase()) Collection\n"
            raml += "  description: Operations on \(entity.name) entities\n"
            
            // Get all
            raml += "  get:\n"
            raml += "    displayName: Get All \(entity.name.camelCaseToPascalCase())\n"
            raml += "    description: Retrieve a list of all \(entity.name) entities\n"
            raml += "    responses:\n"
            raml += "      200:\n"
            raml += "        body:\n"
            raml += "          application/json:\n"
            raml += "            type: \(entity.name.camelCaseToPascalCase())[]\n"
            raml += "            description: List of \(entity.name) entities\n"
            
            // Create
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
            
            // Resource for individual entity
            raml += "/\(entity.name.lowerCamelCase())/{id}:  # Individual \(entity.name)\n"
            raml += "  displayName: \(entity.name.camelCaseToPascalCase()) by ID\n"
            raml += "  description: Operations on a specific \(entity.name) entity\n"
            raml += "  uriParameters:\n"
            raml += "    id:\n"
            raml += "      displayName: \(entity.name) identifier\n"
            raml += "      type: string\n"
            raml += "      required: true\n"
            raml += "      description: The unique identifier for the \(entity.name)\n"
            
            // Get one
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
            
            // Update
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
            
            // Delete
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
    
    /// Get all relationships for an entity
    public func getRelationships(entity: String) -> Array<RelationshipDefinition> {
        if let entitySchema = self.getEntity(name: entity) {
            return entitySchema.relationships
        }
        return []
    }
    
    /// Get all indexes for an entity
    public func getIndexes(entity: String) -> Array<IndexDefinition> {
        if let entitySchema = self.getEntity(name: entity) {
            return entitySchema.indexes
        }
        return []
    }
    
    /// Get documentation for an entity
    public func getDocumentation(entity: String) -> String? {
        if let entitySchema = self.getEntity(name: entity) {
            return entitySchema.documentation
        }
        return None
    }
    
    // MARK: - Private Helper Methods
    
    /// Get all entities from the registry
    private func getAllEntities() -> Array<SchemaEntity> {
        let internalEntities = self.schemaRegistry.getAllEntities()
        return internalEntities.map { self.convertToSchemaEntity(internalEntity: $0) }
    }
    
    /// Convert internal entity to schema entity
    private func convertToSchemaEntity(internalEntity: InternalEntity) -> SchemaEntity {
        let fields = internalEntity.fields.map { self.convertToSchemaField(internalField: $0) }
        let indexes = internalEntity.indexes.map { self.convertToIndexDefinition(internalIndex: $0) }
        let relationships = internalEntity.relationships.map { self.convertToRelationshipDefinition(internalRel: $0) }
        
        return SchemaEntity(
            name: internalEntity.name,
            description: internalEntity.description,
            fields: fields,
            primaryKey: internalEntity.primaryKeyFields,
            indexes: indexes,
            relationships: relationships
        )
    }
    
    /// Convert internal field to schema field
    private func convertToSchemaField(internalField: InternalField) -> SchemaField {
        return SchemaField(
            name: internalField.name,
            typeName: internalField.type.toString(),
            description: internalField.description,
            isRequired: internalField.isRequired,
            isNullable: internalField.isNullable,
            isUnique: internalField.isUnique,
            isIndexed: internalField.isIndexed,
            isPrimaryKey: internalField.isPrimaryKey,
            isAutoIncrement: internalField.isAutoIncrement,
            defaultValue: internalField.defaultValue,
            maxLength: internalField.maxLength,
            minLength: internalField.minLength,
            pattern: internalField.pattern,
            minimum: internalField.minimum,
            maximum: internalField.maximum,
            example: internalField.exampleValue
        )
    }
    
    /// Convert internal index to index definition
    private func convertToIndexDefinition(internalIndex: InternalIndex) -> IndexDefinition {
        return IndexDefinition(
            name: internalIndex.name,
            fields: internalIndex.fields,
            isUnique: internalIndex.isUnique,
            indexType: self.convertInternalIndexType(internalType: internalIndex.type)
        )
    }
    
    /// Convert internal relationship to relationship definition
    private func convertToRelationshipDefinition(internalRel: InternalRelationship) -> RelationshipDefinition {
        return RelationshipDefinition(
            name: internalRel.name,
            type: self.convertInternalRelationshipType(internalType: internalRel.type),
            sourceField: internalRel.sourceField,
            targetEntity: internalRel.targetEntity,
            targetField: internalRel.targetField,
            onDelete: self.convertInternalReferentialAction(internalAction: internalRel.onDelete),
            onUpdate: self.convertInternalReferentialAction(internalAction: internalRel.onUpdate),
            description: internalRel.description
        )
    }
    
    /// Convert internal index type to public index type
    private func convertInternalIndexType(internalType: InternalIndexType) -> IndexType {
        switch internalType {
            case .BTree: return .BTree
            case .Hash: return .Hash
            case .FullText: return .FullText
            case .Spatial: return .Spatial
            case .Custom(let typeName): return .Custom(typeName: typeName)
        }
    }
    
    /// Convert internal relationship type to public relationship type
    private func convertInternalRelationshipType(internalType: InternalRelationshipType) -> RelationshipType {
        switch internalType {
            case .OneToOne: return .OneToOne
            case .OneToMany: return .OneToMany
            case .ManyToOne: return .ManyToOne
            case .ManyToMany: return .ManyToMany
            case .Custom(let typeName): return .Custom(typeName: typeName)
        }
    }
    
    /// Convert internal referential action to public referential action
    private func convertInternalReferentialAction(internalAction: InternalReferentialAction) -> ReferentialAction {
        switch internalAction {
            case .Cascade: return .Cascade
            case .Restrict: return .Restrict
            case .SetNull: return .SetNull
            case .SetDefault: return .SetDefault
            case .NoAction: return .NoAction
        }
    }
    
    /// Map a field type name to an OpenAPI type
    private func mapTypeToOpenApiType(_ typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int32", "int64", "smallint", "bigint", "tinyint":
                return "integer"
            case "long":
                return "integer"
            case "float", "real":
                return "number"
            case "double", "decimal", "numeric":
                return "number"
            case "boolean", "bool":
                return "boolean"
            case "binary", "blob":
                return "string"
            default:
                // For custom types, return as is or default to string
                return lowerType
        }
    }
    
    /// Map a field type name to a GraphQL type
    private func mapTypeToGraphQLType(_ typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "String"
            case "integer", "int32", "smallint", "tinyint":
                return "Int"
            case "long", "bigint", "int64":
                return "Int"  // GraphQL only has Int, not Int64
            case "float", "real":
                return "Float"
            case "double", "decimal", "numeric":
                return "Float"
            case "boolean", "bool":
                return "Boolean"
            case "json":
                return "JSONObject"  // Would need scalar definition
            case "array", "list":
                // This would need to be handled specially in the schema
                return "[String]"  // Default to String array
            default:
                // For custom types, return capitalized version
                return typeName.camelCaseToPascalCase()
        }
    }
    
    /// Map a field type name to a Protocol Buffers type
    private func mapTypeToProtobufType(_ typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int32", "smallint", "tinyint":
                return "int32"
            case "long", "bigint", "int64":
                return "int64"
            case "float":
                return "float"
            case "double", "real":
                return "double"
            case "decimal", "numeric":
                return "string"  // Protobuf doesn't have decimal, so represent as string
            case "boolean", "bool":
                return "bool"
            case "binary", "blob":
                return "bytes"
            case "json":
                return "google.protobuf.Value"  // Requires importing well-known types
            default:
                // For custom types, return as is (assuming it's a custom message type)
                return typeName.camelCaseToPascalCase()
        }
    }
    
    /// Map a field type name to a RAML type
    private func mapTypeToRamlType(_ typeName: String) -> String {
        let lowerType = typeName.lowercased()
        
        switch lowerType {
            case "string", "text", "varchar", "char", "uuid", "datetime", "date", "time":
                return "string"
            case "integer", "int32", "int64", "smallint", "bigint", "tinyint":
                return "integer"
            case "float", "double", "real", "decimal", "numeric":
                return "number"
            case "boolean", "bool":
                return "boolean"
            case "binary", "blob":
                return "string"  // RAML represents binary as string with format
            default:
                return lowerType
        }
    }
    
    /// Update statistics for a new alert
    private func updateStatsForNewAlert(alert: SyncAlert) {
        self.stats.totalAlerts += 1
        
        switch alert.level {
            case .Info: self.stats.infoAlerts += 1
            case .Warning: self.stats.warningAlerts += 1
            case .Alert: self.stats.alertAlerts += 1
            case .Critical: self.stats.criticalAlerts += 1
            case .Emergency: self.stats.emergencyAlerts += 1
        }
        
        switch alert.alertType {
            case .LatencyExceeded: self.stats.latencyAlerts += 1
            case .SyncFailed, .ConnectionLost: self.stats.syncFailureAlerts += 1
            case .HighErrorRate: self.stats.errorRateAlerts += 1
            case .LowThroughput: self.stats.throughputAlerts += 1
            default: break
        }
        
        if alert.isActive() {
            self.stats.activeAlerts += 1
        }
    }
    
    /// Check if an alert should be subject to cooldown
    private func shouldApplyCooldown(alert: SyncAlert) -> Bool {
        if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
            if let lastAlertTime = self.lastLatencyAlertTime[operationId] {
                return DateTime.now().timeIntervalSince(lastAlertTime) < self.config.alertCooldown
            }
            
            // Update the time for this operation
            self.lastLatencyAlertTime[operationId] = DateTime.now()
        }
        
        return false
    }
    
    /// Convert alert level to logger level
    private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
        switch level {
            case .Info: return .INFO
            case .Warning: return .WARN
            case .Alert: return .ERROR
            case .Critical: return .ERROR
            case .Emergency: return .FATAL
        }
    }
}

/// Schema API Utilities
public class SchemaApiUtils {
    /// Convert any value to JSON value representation
    public static func anyToJson(value: Any) -> JsonValue {
        switch value {
            case let str as String:
                return JsonValue(str)
            case let int as Int64:
                return JsonValue(Double(int))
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
            case let jsonArray as JsonArray:
                return JsonValue(jsonArray)
            default:
                return JsonValue(String(describing: value))
        }
    }
    
    /// Convert camelCase string to PascalCase
    public static func camelCaseToPascalCase(_ str: String) -> String {
        if str.isEmpty { return str }
        return str[0].uppercased() + str.substring(from: 1)
    }
    
    /// Convert camelCase string to lowerCamelCase
    public static func camelCaseToLowerCamelCase(_ str: String) -> String {
        if str.isEmpty { return str }
        return str[0].lowercased() + str.substring(from: 1)
    }
    
    /// Convert string to plural form
    public static func toPlural(_ str: String) -> String {
        if str.endsWith("s") || str.endsWith("x") || str.endsWith("z") || str.endsWith("ch") || str.endsWith("sh") {
            return str + "es"
        } else if str.endsWith("y") && !str.endsWith("ay") && !str.endsWith("ey") {
            return str.substring(to: str.length - 1) + "ies"
        } else {
            return str + "s"
        }
    }
    
    /// Convert to lower camel case plural
    public static func lowerCamelCasePlural(_ str: String) -> String {
        let lowerCamel = self.camelCaseToLowerCamelCase(str)
        return self.toPlural(lowerCamel)
    }
    
    /// Check if latency exceeds threshold
    public static func isLatencyAboveThreshold(latency: Duration, threshold: Duration) -> Bool {
        return latency > threshold
    }
    
    /// Calculate latency overrun percentage
    public static func calculateLatencyOverrunPercentage(actual: Duration, target: Duration) -> Double {
        if target.nanoseconds == 0 {
            return 0.0
        }
        return Double(actual.nanoseconds) / Double(target.nanoseconds) * 100.0
    }
    
    /// Get performance level based on latency
    public static func getPerformanceLevelByLatency(latency: Duration, target: Duration) -> PerformanceLevel {
        let overrunPercentage = self.calculateLatencyOverrunPercentage(actual: latency, target: target)
        
        if overrunPercentage <= 100.0 {  // Within target
            return .Excellent
        } else if overrunPercentage <= 120.0 {  // 20% over target
            return .Good
        } else if overrunPercentage <= 150.0 {  // 50% over target
            return .Fair
        } else if overrunPercentage <= 200.0 {  // 100% over target (2x)
            return .Poor
        } else {
            return .Unacceptable
        }
    }
}

/// Performance Level
public enum PerformanceLevel {
    case Excellent     // <= 100% of target (meeting or exceeding)
    case Good         // 101-120% of target
    case Fair         // 121-150% of target
    case Poor         // 151-200% of target
    case Unacceptable // > 200% of target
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
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let elapsed = DateTime.now().timeIntervalSince(lastTime)
            if elapsed.seconds > 0 {
                return Double(self.totalAlerts) / (elapsed.seconds / 60.0)
            }
        }
        return 0.0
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

/// Schema Error
public enum SchemaError : Error {
    case unsupportedFormat(format: String)
    case invalidSchema(message: String)
    case entityNotFound(entityName: String)
    case translationFailed(message: String)
    case conversionError(message: String)
    
    public var message: String {
        switch self {
            case .unsupportedFormat(let format):
                return "Unsupported schema format: \(format)"
            case .invalidSchema(let message):
                return "Invalid schema: \(message)"
            case .entityNotFound(let entityName):
                return "Entity not found: \(entityName)"
            case .translationFailed(let message):
                return "Schema translation failed: \(message)"
            case .conversionError(let message):
                return "Schema conversion error: \(message)"
        }
    }
}

/// Alert Level
public enum AlertLevel {
    case Info      // Informational only
    case Warning   // Potential issue
    case Alert     // Action needed
    case Critical  // Critical issue
    case Emergency // System failure
    
    public func toString() -> String {
        switch self {
            case .Info: return "info"
            case .Warning: return "warning"
            case .Alert: return "alert"
            case .Critical: return "critical"
            case .Emergency: return "emergency"
        }
    }
}

/// Alert Type for sync operations
public enum SyncAlertType {
    case LatencyExceeded      // Sync operation took longer than threshold
    case SyncFailed          // Sync operation failed entirely
    case ConnectionLost      // Lost connection to source/target
    case HighErrorRate       // Error rate exceeded threshold
    case LowThroughput       // Throughput below threshold
    case DataIntegrityError  // Data integrity issue detected
    case ConflictDetected    // Data conflict detected
    case ResourceExhausted   // System resources exhausted
    case Custom(typeName: String) // Custom alert type
    
    public func toString() -> String {
        switch self {
            case .LatencyExceeded: return "latency_exceeded"
            case .SyncFailed: return "sync_failed"
            case .ConnectionLost: return "connection_lost"
            case .HighErrorRate: return "high_error_rate"
            case .LowThroughput: return "low_throughput"
            case .DataIntegrityError: return "data_integrity_error"
            case .ConflictDetected: return "conflict_detected"
            case .ResourceExhausted: return "resource_exhausted"
            case .Custom(let typeName): return typeName
        }
    }
}

/// Helper function to map alert level to logger level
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
private func shouldApplyCooldown(alert: SyncAlert, lastLatencyAlertTime: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastLatencyAlertTime[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        return false
    }
    return false
}

/// Update statistics for a new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    stats.lastAlertTime = DateTime.now()
    
    switch alert.level {
        case .Info: stats.infoAlerts += 1
        case .Warning: stats.warningAlerts += 1
        case .Alert: stats.alertAlerts += 1
        case .Critical: stats.criticalAlerts += 1
        case .Emergency: stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        default: break
    }
}