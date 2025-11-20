/*
 * UMI-ORM - CRUD Operations Implementation
 *
 * This file implements unified Create, Read, Update, Delete operations
 * with a consistent API across all supported database types.
 */

package umi.orm.core.orm

import std.collections.HashMap
import std.string.toString
import std.convert.toInt
import std.time.DateTime
import umi.orm.core.DatabaseAdapter
import umi.orm.core.Result
import umi.orm.core.database.DatabaseError
import umi.orm.core.query.QueryTranslator
import umi.orm.core.schema.SchemaManager

/// Unified CRUD Operations Interface
/// Provides consistent Create, Read, Update, Delete operations across all databases
public interface CrudOperations {
    /// Create a new record
    func create<T>(entity: T) -> Result<T, DatabaseError>
    
    /// Read records based on criteria
    func read<T>(entityType: T.Type, criteria: QueryCriteria) -> Result<Array<T>, DatabaseError>
    
    /// Update existing record(s)
    func update<T>(entity: T, criteria: QueryCriteria) -> Result<Int64, DatabaseError>  // Returns number of affected records
    
    /// Delete records based on criteria
    func delete<T>(entityType: T.Type, criteria: QueryCriteria) -> Result<Int64, DatabaseError>  // Returns number of affected records
    
    /// Find a record by ID
    func findById<T>(entityType: T.Type, id: Any) -> Result<T?, DatabaseError>
    
    /// Find records by field values
    func findBy<T>(entityType: T.Type, field: String, value: Any) -> Result<Array<T>, DatabaseError>
    
    /// Check if a record exists by ID
    func existsById<T>(entityType: T.Type, id: Any) -> Result<Bool, DatabaseError>
}

/// Query Criteria for filtering operations
public class QueryCriteria {
    public var filters: Array<FilterCondition> = []
    public var sortFields: Array<SortField> = []
    public var limit: Int64?
    public var offset: Int64?
    
    public init() {}
    
    /// Add a filter condition
    public func addFilter(field: String, operator: ComparisonOperator, value: Any) -> QueryCriteria {
        self.filters.append(FilterCondition(field: field, operator: operator, value: value))
        return self
    }
    
    /// Add a sort field
    public func addSort(field: String, direction: SortDirection = SortDirection.Ascending) -> QueryCriteria {
        self.sortFields.append(SortField(field: field, direction: direction))
        return self
    }
    
    /// Set limit
    public func setLimit(_ limit: Int64) -> QueryCriteria {
        self.limit = limit
        return self
    }
    
    /// Set offset
    public func setOffset(_ offset: Int64) -> QueryCriteria {
        self.offset = offset
        return self
    }
}

/// Filter condition
public class FilterCondition {
    public let field: String
    public let operator: ComparisonOperator
    public let value: Any
    
    public init(field: String, operator: ComparisonOperator, value: Any) {
        self.field = field
        self.operator = operator
        self.value = value
    }
}

/// Sort field
public class SortField {
    public let field: String
    public let direction: SortDirection
    
    public init(field: String, direction: SortDirection = SortDirection.Ascending) {
        self.field = field
        self.direction = direction
    }
}

/// Implementation of CRUD operations
public class CrudOperationsImpl : CrudOperations {
    private var adapter: DatabaseAdapter
    private var schemaManager: SchemaManager
    private var translator: QueryTranslator
    
    public init(adapter: DatabaseAdapter, schemaManager: SchemaManager, translator: QueryTranslator) {
        self.adapter = adapter
        self.schemaManager = schemaManager
        self.translator = translator
    }
    
    /// Create a new record
    public func create<T>(entity: T) -> Result<T, DatabaseError> {
        // Determine the entity type and get schema information
        let entityName = self.getEntityName(entity: entity)
        
        // Translate the entity to database-specific format based on the database type
        let query = self.translator.translateCreate(entity: entity, schema: self.schemaManager.getSchema(for: entityName))
        
        // Execute the query using the appropriate database adapter
        let result = self.adapter.executeQuery(sql: query.sql, parameters: query.parameters)
        
        if result.error != null {
            return Result.err(result.error!)
        }
        
        // Return the created entity (with potentially updated ID)
        return Result.ok(entity)
    }
    
    /// Read records based on criteria
    public func read<T>(entityType: T.Type, criteria: QueryCriteria) -> Result<Array<T>, DatabaseError> {
        let entityName = self.getEntityName(entity: entityType)
        
        // Build query from criteria
        let query = self.translator.translateRead(entityName: entityName, criteria: criteria, 
                                                 schema: self.schemaManager.getSchema(for: entityName))
        
        // Execute query
        let result = self.adapter.executeQuery(sql: query.sql, parameters: query.parameters)
        
        if result.error != null {
            return Result.err(result.error!)
        }
        
        // Convert results back to entity objects
        let entities = self.convertToEntities(data: result.data, entityType: entityType)
        return Result.ok(entities)
    }
    
    /// Update existing record(s)
    public func update<T>(entity: T, criteria: QueryCriteria) -> Result<Int64, DatabaseError> {
        let entityName = self.getEntityName(entity: entity)
        
        // Translate update operation
        let query = self.translator.translateUpdate(entity: entity, criteria: criteria, 
                                                   schema: self.schemaManager.getSchema(for: entityName))
        
        // Execute update
        let result = self.adapter.executeQuery(sql: query.sql, parameters: query.parameters)
        
        if result.error != null {
            return Result.err(result.error!)
        }
        
        return Result.ok(result.affectedRows)
    }
    
    /// Delete records based on criteria
    public func delete<T>(entityType: T.Type, criteria: QueryCriteria) -> Result<Int64, DatabaseError> {
        let entityName = self.getEntityName(entity: entityType)
        
        // Translate delete operation
        let query = self.translator.translateDelete(entityName: entityName, criteria: criteria,
                                                   schema: self.schemaManager.getSchema(for: entityName))
        
        // Execute delete
        let result = self.adapter.executeQuery(sql: query.sql, parameters: query.parameters)
        
        if result.error != null {
            return Result.err(result.error!)
        }
        
        return Result.ok(result.affectedRows)
    }
    
    /// Find a record by ID
    public func findById<T>(entityType: T.Type, id: Any) -> Result<T?, DatabaseError> {
        let criteria = QueryCriteria()
            .addFilter(field: "id", operator: ComparisonOperator.Equals, value: id)
        
        let results = self.read(entityType: entityType, criteria: criteria)
        
        switch results {
            case .ok(let entities):
                if !entities.isEmpty {
                    return Result.ok(entities[0])
                } else {
                    return Result.ok(null)
                }
            case .err(let error):
                return Result.err(error)
        }
    }
    
    /// Find records by field values
    public func findBy<T>(entityType: T.Type, field: String, value: Any) -> Result<Array<T>, DatabaseError> {
        let criteria = QueryCriteria()
            .addFilter(field: field, operator: ComparisonOperator.Equals, value: value)
        
        return self.read(entityType: entityType, criteria: criteria)
    }
    
    /// Check if a record exists by ID
    public func existsById<T>(entityType: T.Type, id: Any) -> Result<Bool, DatabaseError> {
        let criteria = QueryCriteria()
            .addFilter(field: "id", operator: ComparisonOperator.Equals, value: id)
            .setLimit(1)
        
        let results = self.read(entityType: entityType, criteria: criteria)
        
        switch results {
            case .ok(let entities):
                return Result.ok(!entities.isEmpty)
            case .err(let error):
                return Result.err(error)
        }
    }
    
    // Helper methods
    
    /// Get entity name from type
    private func getEntityName<T>(entity: T) -> String {
        return String(describing: type(of: entity))
    }
    
    /// Get entity name from type
    private func getEntityName<T>(entity: T.Type) -> String {
        return String(describing: entity)
    }
    
    /// Convert database results to entity objects
    private func convertToEntities<T>(data: Array<JsonObject>, entityType: T.Type) -> Array<T> {
        // This is a simplified implementation - in reality, this would involve 
        // complex mapping based on the entity structure
        var entities: Array<T> = []
        
        for row in data {
            // Convert each row to the appropriate entity type
            // This would require reflection or code generation to work properly
            // For now, we'll return an empty array as a placeholder
        }
        
        return entities
    }
}

/// Entity Manager - main entry point for CRUD operations
public class EntityManager {
    private var crudOperations: CrudOperations
    private var queryManager: OrmQueryManager
    
    public init(adapter: DatabaseAdapter, schemaManager: SchemaManager, translator: QueryTranslator) {
        self.crudOperations = CrudOperationsImpl(adapter: adapter, schemaManager: schemaManager, translator: translator)
        self.queryManager = OrmQueryManager(adapter: adapter, schemaManager: schemaManager)
    }
    
    /// Create a new entity
    public func create<T>(entity: T) -> Result<T, DatabaseError> {
        return self.crudOperations.create(entity: entity)
    }
    
    /// Find an entity by ID
    public func findById<T>(entityType: T.Type, id: Any) -> Result<T?, DatabaseError> {
        return self.crudOperations.findById(entityType: entityType, id: id)
    }
    
    /// Find entities by criteria
    public func findBy<T>(entityType: T.Type, field: String, value: Any) -> Result<Array<T>, DatabaseError> {
        return self.crudOperations.findBy(entityType: entityType, field: field, value: value)
    }
    
    /// Find all entities of a type
    public func findAll<T>(entityType: T.Type) -> Result<Array<T>, DatabaseError> {
        let criteria = QueryCriteria()
        return self.crudOperations.read(entityType: entityType, criteria: criteria)
    }
    
    /// Update an entity
    public func update<T>(entity: T, criteria: QueryCriteria) -> Result<Int64, DatabaseError> {
        return self.crudOperations.update(entity: entity, criteria: criteria)
    }
    
    /// Delete entities by criteria
    public func delete<T>(entityType: T.Type, criteria: QueryCriteria) -> Result<Int64, DatabaseError> {
        return self.crudOperations.delete(entityType: entityType, criteria: criteria)
    }
    
    /// Check if an entity exists
    public func exists<T>(entityType: T.Type, id: Any) -> Result<Bool, DatabaseError> {
        return self.crudOperations.existsById(entityType: entityType, id: id)
    }
    
    /// Get query manager for complex queries
    public func query<T>(entity: T.Type) -> UnifiedQueryBuilder {
        return self.queryManager.query(entity: entity)
    }
}

/// Base class for all entities
public interface Entity {
    func getId() -> Any?
    func setId(id: Any)
}

/// Result type for operations
public enum Result<T, E> {
    case ok(T)
    case err(E)
    
    public func isOk() -> Bool {
        switch self {
            case .ok(_): return true
            case .err(_): return false
        }
    }
    
    public func isErr() -> Bool {
        switch self {
            case .ok(_): return false
            case .err(_): return true
        }
    }
    
    public func unwrap() -> T? {
        switch self {
            case .ok(let value): return value
            case .err(_): return null
        }
    }
    
    public func unwrapErr() -> E? {
        switch self {
            case .ok(_): return null
            case .err(let error): return error
        }
    }
}
