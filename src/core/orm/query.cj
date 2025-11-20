/*
 * UMI-ORM - Unified ORM Query Interface
 *
 * This file defines the unified query interface that abstracts database differences
 * and provides a consistent API for all supported database types.
 */

package umi.orm.core.orm

import std.collections.HashMap
import std.string.toString
import std.convert.toInt
import std.time.DateTime
import umi.orm.core.DatabaseAdapter
import umi.orm.core.QueryResult
import umi.orm.core.database.DatabaseType
import umi.orm.core.query.QueryBuilder
import umi.orm.core.query.NoSqlQueryBuilder
import umi.orm.core.query.SqlQueryBuilder
import umi.orm.core.schema.SchemaManager

/// Unified ORM Query Interface
/// Abstracts database differences and provides a consistent API across all supported databases
public interface OrmQuery {
    /// Execute a query against the database
    func execute(dbAdapter: DatabaseAdapter) -> QueryResult
    
    /// Execute a query and return first result
    func first(dbAdapter: DatabaseAdapter) -> JsonObject?
    
    /// Execute a count query
    func count(dbAdapter: DatabaseAdapter) -> Int64
    
    /// Check if any records match the query
    func exists(dbAdapter: DatabaseAdapter) -> Bool
    
    /// Limit the number of results
    func limit(count: Int64) -> OrmQuery
    
    /// Skip the specified number of results
    func offset(count: Int64) -> OrmQuery
    
    /// Add ordering to the query
    func orderBy(field: String, direction: SortDirection) -> OrmQuery
    
    /// Add grouping to the query
    func groupBy(field: String) -> OrmQuery
}

/// Implementation of the unified ORM query
public class OrmQueryImpl : OrmQuery {
    private var queryBuilder: QueryBuilder
    private var entityClass: String
    private var dbAdapter: DatabaseAdapter?
    
    /// Initialize a new ORM query for the specified entity
    public init(entityClass: String, queryBuilder: QueryBuilder) {
        self.entityClass = entityClass
        self.queryBuilder = queryBuilder
    }
    
    /// Execute a query against the database
    public func execute(dbAdapter: DatabaseAdapter) -> QueryResult {
        self.dbAdapter = dbAdapter
        return self.queryBuilder.execute(dbAdapter: dbAdapter)
    }
    
    /// Execute a query and return first result
    public func first(dbAdapter: DatabaseAdapter) -> JsonObject? {
        return self.queryBuilder.limit(1).first(dbAdapter: dbAdapter)
    }
    
    /// Execute a count query
    public func count(dbAdapter: DatabaseAdapter) -> Int64 {
        return self.queryBuilder.count(dbAdapter: dbAdapter)
    }
    
    /// Check if any records match the query
    public func exists(dbAdapter: DatabaseAdapter) -> Bool {
        return self.queryBuilder.exists(dbAdapter: dbAdapter)
    }
    
    /// Limit the number of results
    public func limit(count: Int64) -> OrmQuery {
        self.queryBuilder = self.queryBuilder.limit(count)
        return self
    }
    
    /// Skip the specified number of results
    public func offset(count: Int64) -> OrmQuery {
        self.queryBuilder = self.queryBuilder.offset(count)
        return self
    }
    
    /// Add ordering to the query
    public func orderBy(field: String, direction: SortDirection) -> OrmQuery {
        self.queryBuilder = self.queryBuilder.orderBy(field, direction)
        return self
    }
    
    /// Add grouping to the query
    public func groupBy(field: String) -> OrmQuery {
        // GroupBy might not be directly available on all query builders
        // This would need to be implemented based on the specific query builder type
        return self
    }
}

/// Unified ORM Query Builder
/// Provides a fluent interface for building queries against any supported database
public class UnifiedQueryBuilder {
    private var queryBuilder: QueryBuilder
    private var entityClass: String
    
    /// Initialize a unified query builder for the specified entity
    public init(entityClass: String, dbType: DatabaseType) {
        self.entityClass = entityClass
        
        // Select appropriate query builder based on database type
        switch dbType {
            case DatabaseType.MongoDB => {
                self.queryBuilder = NoSqlQueryBuilder()
            }
            case _ => {
                // Default to SQL query builder for all other DB types
                self.queryBuilder = SqlQueryBuilder()
            }
        }
    }
    
    /// Set the target entity/collection for the query
    public func from(entity: String) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.from(collection: entity) // For MongoDB
        // or self.queryBuilder.from(table: entity) for SQL - this would need to be abstracted
        return self
    }
    
    /// Add fields to select
    public func select(_ fields: String...) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.select(fields)
        return self
    }
    
    /// Add WHERE condition
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.where(field, operator, value)
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.andWhere(field, operator, value)
        return self
    }
    
    /// Add OR WHERE condition
    public func orWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.orWhere(field, operator, value)
        return self
    }
    
    /// Add JOIN clause
    public func join(_ entity: String, _ on: String, _ type: JoinType = JoinType.Inner) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.join(entity, on, type)
        return self
    }
    
    /// Add LEFT JOIN clause
    public func leftJoin(_ entity: String, _ on: String) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.leftJoin(entity, on)
        return self
    }
    
    /// Add GROUP BY clause
    public func groupBy(_ fields: String...) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.groupBy(fields)
        return self
    }
    
    /// Add HAVING clause
    public func having(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.having(field, operator, value)
        return self
    }
    
    /// Add ORDER BY clause
    public func orderBy(_ field: String, _ direction: SortDirection = SortDirection.Ascending) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.orderBy(field, direction)
        return self
    }
    
    /// Set LIMIT clause
    public func limit(_ count: Int64) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.limit(count)
        return self
    }
    
    /// Set OFFSET clause
    public func offset(_ count: Int64) -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.offset(count)
        return self
    }
    
    /// Add DISTINCT modifier
    public func distinct() -> UnifiedQueryBuilder {
        self.queryBuilder = self.queryBuilder.distinct()
        return self
    }
    
    /// Build the ORM query
    public func build() -> OrmQuery {
        return OrmQueryImpl(entityClass: self.entityClass, queryBuilder: self.queryBuilder)
    }
    
    /// Execute the query
    public func execute(dbAdapter: DatabaseAdapter) -> QueryResult {
        return self.build().execute(dbAdapter: dbAdapter)
    }
    
    /// Get the first result
    public func first(dbAdapter: DatabaseAdapter) -> JsonObject? {
        return self.build().first(dbAdapter: dbAdapter)
    }
    
    /// Get the count of matching records
    public func count(dbAdapter: DatabaseAdapter) -> Int64 {
        return self.build().count(dbAdapter: dbAdapter)
    }
    
    /// Check if any records exist
    public func exists(dbAdapter: DatabaseAdapter) -> Bool {
        return self.build().exists(dbAdapter: dbAdapter)
    }
}

/// ORM Query Manager
/// Manages creation and execution of ORM queries
public class OrmQueryManager {
    private var adapter: DatabaseAdapter
    private var schemaManager: SchemaManager
    
    public init(adapter: DatabaseAdapter, schemaManager: SchemaManager) {
        self.adapter = adapter
        self.schemaManager = schemaManager
    }
    
    /// Create a unified query builder for the specified entity
    public func query<T>(entity: T.Type) -> UnifiedQueryBuilder {
        let entityName = self.getEntityName(entity: entity)
        let dbType = self.adapter.getDatabaseType()
        
        return UnifiedQueryBuilder(entityClass: entityName, dbType: dbType)
    }
    
    /// Execute a raw query using the underlying database adapter
    public func executeRaw(query: String, parameters: Array<Any> = []) -> QueryResult {
        return self.adapter.executeQuery(sql: query, parameters: parameters)
    }
    
    /// Get the entity name from the type
    private func getEntityName<T>(entity: T.Type) -> String {
        // Implementation would extract the entity name from the type
        // This is simplified for now
        return String(describing: entity)
    }
}
