/*
 * UMI-ORM - SQL Query Builder Implementation
 *
 * This file implements the SQL-specific query builder that uses the 
 * sql_builder dependency to construct SQL queries for relational databases.
 */

package umi.orm.core.query

import std.collections.HashMap
import std.string.toString
import std.convert.toInt
import std.time.DateTime
import umi.orm.core.DatabaseAdapter
import umi.orm.core.QueryResult
import umi.orm.core.database.DatabaseError
import umi.orm.core.schema.Schema
import sql_builder.SelectQueryBuilder
import sql_builder.InsertQueryBuilder
import sql_builder.UpdateQueryBuilder
import sql_builder.DeleteQueryBuilder

/// SQL Query Builder
/// Implements the QueryBuilder interface for SQL databases using the sql_builder dependency
public class SqlQueryBuilder : QueryBuilder {
    private var selectBuilder: SelectQueryBuilder?
    private var insertBuilder: InsertQueryBuilder? 
    private var updateBuilder: UpdateQueryBuilder?
    private var deleteBuilder: DeleteQueryBuilder?
    private var currentQueryType: QueryType = QueryType.Select
    private var parameters: Array<Any> = []
    
    /// Initialize a new SQL query builder
    public init() {
        // Initialize with a default select builder
        self.selectBuilder = SelectQueryBuilder()
    }
    
    /// Set the target table for the query
    public func from(table: String) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                self.selectBuilder = self.selectBuilder?.from(table: table)
            }
            case QueryType.Insert => {
                self.insertBuilder = self.insertBuilder?.into(table: table)
            }
            case QueryType.Update => {
                self.updateBuilder = self.updateBuilder?.table(table: table)
            }
            case QueryType.Delete => {
                self.deleteBuilder = self.deleteBuilder?.from(table: table)
            }
            case _ => {
                // Default to select for other types
                self.selectBuilder = SelectQueryBuilder().from(table: table)
                self.currentQueryType = QueryType.Select
            }
        }
        return self
    }
    
    /// Add fields to select
    public func select(_ fields: String...) -> QueryBuilder {
        self.currentQueryType = QueryType.Select
        if self.selectBuilder == null {
            self.selectBuilder = SelectQueryBuilder()
        }
        
        for field in fields {
            self.selectBuilder = self.selectBuilder?.select(field)
        }
        return self
    }
    
    /// Add WHERE condition
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        let sqlOperator = self.convertOperator(operator)
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.where("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Update => {
                if self.updateBuilder != null {
                    self.updateBuilder = self.updateBuilder?.where("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Delete => {
                if self.deleteBuilder != null {
                    self.deleteBuilder = self.deleteBuilder?.where("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case _ => {
                // For other types, default to select
                if self.selectBuilder == null {
                    self.selectBuilder = SelectQueryBuilder()
                }
                self.selectBuilder = self.selectBuilder?.where("\(field) \(sqlOperator) ?")
                self.parameters.append(value)
            }
        }
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        let sqlOperator = self.convertOperator(operator)
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.and("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Update => {
                if self.updateBuilder != null {
                    self.updateBuilder = self.updateBuilder?.and("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Delete => {
                if self.deleteBuilder != null {
                    self.deleteBuilder = self.deleteBuilder?.and("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.and("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
        }
        return self
    }
    
    /// Add OR WHERE condition
    public func orWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        let sqlOperator = self.convertOperator(operator)
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.or("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Update => {
                if self.updateBuilder != null {
                    self.updateBuilder = self.updateBuilder?.or("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case QueryType.Delete => {
                if self.deleteBuilder != null {
                    self.deleteBuilder = self.deleteBuilder?.or("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.or("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
        }
        return self
    }
    
    /// Add JOIN clause
    public func join(_ table: String, _ on: String, _ type: JoinType = JoinType.Inner) -> QueryBuilder {
        let joinTypeStr = self.convertJoinType(type)
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("\(joinTypeStr) JOIN \(table) ON \(on)")
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("\(joinTypeStr) JOIN \(table) ON \(on)")
                }
            }
        }
        return self
    }
    
    /// Add LEFT JOIN clause
    public func leftJoin(_ table: String, _ on: String) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("LEFT JOIN \(table) ON \(on)")
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("LEFT JOIN \(table) ON \(on)")
                }
            }
        }
        return self
    }
    
    /// Add RIGHT JOIN clause
    public func rightJoin(_ table: String, _ on: String) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("RIGHT JOIN \(table) ON \(on)")
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("RIGHT JOIN \(table) ON \(on)")
                }
            }
        }
        return self
    }
    
    /// Add INNER JOIN clause
    public func innerJoin(_ table: String, _ on: String) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("INNER JOIN \(table) ON \(on)")
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.join("INNER JOIN \(table) ON \(on)")
                }
            }
        }
        return self
    }
    
    /// Add GROUP BY clause
    public func groupBy(_ fields: String...) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    for field in fields {
                        self.selectBuilder = self.selectBuilder?.groupBy(field)
                    }
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    for field in fields {
                        self.selectBuilder = self.selectBuilder?.groupBy(field)
                    }
                }
            }
        }
        return self
    }
    
    /// Add HAVING clause
    public func having(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        let sqlOperator = self.convertOperator(operator)
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.having("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.having("\(field) \(sqlOperator) ?")
                    self.parameters.append(value)
                }
            }
        }
        return self
    }
    
    /// Add ORDER BY clause
    public func orderByField(_ field: String, _ direction: SortDirection = SortDirection.Ascending) -> QueryBuilder {
        let directionStr = direction == SortDirection.Ascending ? "ASC" : "DESC"
        
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.orderBy("\(field) \(directionStr)")
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.orderBy("\(field) \(directionStr)")
                }
            }
        }
        return self
    }
    
    /// Add ORDER BY clause for multiple fields
    public func orderBy(_ sorts: OrderBy...) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    for sort in sorts {
                        let directionStr = sort.direction == SortDirection.Ascending ? "ASC" : "DESC"
                        self.selectBuilder = self.selectBuilder?.orderBy("\(sort.field) \(directionStr)")
                    }
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    for sort in sorts {
                        let directionStr = sort.direction == SortDirection.Ascending ? "ASC" : "DESC"
                        self.selectBuilder = self.selectBuilder?.orderBy("\(sort.field) \(directionStr)")
                    }
                }
            }
        }
        return self
    }
    
    /// Set LIMIT clause
    public func limit(_ count: Int64) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.limit(count)
                }
            }
            case QueryType.Update => {
                if self.updateBuilder != null {
                    // Note: LIMIT in UPDATE may not be supported by all databases
                    // Implementation may vary by database type
                }
            }
            case QueryType.Delete => {
                if self.deleteBuilder != null {
                    self.deleteBuilder = self.deleteBuilder?.limit(count)
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.limit(count)
                }
            }
        }
        return self
    }
    
    /// Set OFFSET clause
    public func offset(_ count: Int64) -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.offset(count)
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.offset(count)
                }
            }
        }
        return self
    }
    
    /// Add DISTINCT modifier
    public func distinct() -> QueryBuilder {
        switch self.currentQueryType {
            case QueryType.Select => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.distinct()
                }
            }
            case _ => {
                if self.selectBuilder != null {
                    self.selectBuilder = self.selectBuilder?.distinct()
                }
            }
        }
        return self
    }
    
    /// Add UNION with another query
    public func union(_ query: QueryBuilder) -> QueryBuilder {
        if self.currentQueryType == QueryType.Select, let currentSelect = self.selectBuilder, 
           let otherSqlBuilder = query as? SqlQueryBuilder, let otherSelect = otherSqlBuilder.selectBuilder {
            // Create a union by using SQL builder's union functionality
            // This is a simplified approach - in practice you'd need to properly merge the builders
        }
        return self
    }
    
    /// Add UNION ALL with another query
    public func unionAll(_ query: QueryBuilder) -> QueryBuilder {
        if self.currentQueryType == QueryType.Select, let currentSelect = self.selectBuilder, 
           let otherSqlBuilder = query as? SqlQueryBuilder, let otherSelect = otherSqlBuilder.selectBuilder {
            // Similar to union, implement UNION ALL
        }
        return self
    }
    
    /// Build the query into a Query object
    public func build() -> Query {
        let sql = self.toSQL()
        return Query(
            type: self.currentQueryType,
            sql: sql,
            parameters: self.parameters
        )
    }
    
    /// Get the SQL representation of the query
    public func toSQL() -> String {
        switch self.currentQueryType {
            case QueryType.Select => {
                return self.selectBuilder?.buildSql() ?? ""
            }
            case QueryType.Insert => {
                return self.insertBuilder?.buildSql() ?? ""
            }
            case QueryType.Update => {
                return self.updateBuilder?.buildSql() ?? ""
            }
            case QueryType.Delete => {
                return self.deleteBuilder?.buildSql() ?? ""
            }
            case _ => {
                return self.selectBuilder?.buildSql() ?? ""
            }
        }
    }
    
    /// Get the parameters for the query
    public func getParameters() -> Array<Any> {
        return self.parameters
    }
    
    /// Execute the query and return results
    public func execute(dbAdapter: DatabaseAdapter) -> QueryResult {
        let sql = self.toSQL()
        let params = self.getParameters()
        
        // Execute using the database adapter
        return dbAdapter.executeQuery(sql: sql, parameters: params)
    }
    
    /// Execute the query and return first result
    public func first(dbAdapter: DatabaseAdapter) -> JsonObject? {
        let limitedBuilder = self.limit(1)
        let result = limitedBuilder.execute(dbAdapter: dbAdapter)
        return result.data.first
    }
    
    /// Execute the query and return count
    public func count(dbAdapter: DatabaseAdapter) -> Int64 {
        // Create a count query
        let countBuilder = SqlQueryBuilder()
            .select("COUNT(*) as count")
            .from(self.getTableName() ?? "")
        
        // Copy WHERE conditions if they exist
        // This is simplified and would need more sophisticated implementation in practice
        
        let result = countBuilder.execute(dbAdapter: dbAdapter)
        if !result.data.isEmpty {
            return result.data[0]["count"] as? Int64 ?? 0
        }
        return 0
    }
    
    /// Execute the query and check if any results exist
    public func exists(dbAdapter: DatabaseAdapter) -> Bool {
        let count = self.limit(1).count(dbAdapter: dbAdapter)
        return count > 0
    }
    
    // Helper methods
    private func convertOperator(_ op: ComparisonOperator) -> String {
        switch op {
            case ComparisonOperator.Equals => return "="
            case ComparisonOperator.NotEquals => return "!="
            case ComparisonOperator.GreaterThan => return ">"
            case ComparisonOperator.GreaterThanOrEqual => return ">="
            case ComparisonOperator.LessThan => return "<"
            case ComparisonOperator.LessThanOrEqual => return "<="
            case ComparisonOperator.Like => return "LIKE"
            case ComparisonOperator.ILike => return "ILIKE"
            case ComparisonOperator.In => return "IN"
            case ComparisonOperator.NotIn => return "NOT IN"
            case ComparisonOperator.IsNull => return "IS NULL"
            case ComparisonOperator.IsNotNull => return "IS NOT NULL"
            case ComparisonOperator.Between => return "BETWEEN"
            case ComparisonOperator.Exists => return "EXISTS"
            case ComparisonOperator.NotExists => return "NOT EXISTS"
        }
    }
    
    private func convertJoinType(_ joinType: JoinType) -> String {
        switch joinType {
            case JoinType.Inner => return "INNER"
            case JoinType.Left => return "LEFT"
            case JoinType.Right => return "RIGHT"
            case JoinType.Full => return "FULL"
            case JoinType.Cross => return "CROSS"
        }
    }
    
    private func getTableName() -> String? {
        // This would need to extract the table name from the current builder
        // Implementation depends on the specific sql_builder API
        return null
    }
}

/// OrderBy helper class for multiple field sorting
public class OrderBy {
    public let field: String
    public let direction: SortDirection
    
    public init(field: String, direction: SortDirection = SortDirection.Ascending) {
        self.field = field
        self.direction = direction
    }
}
