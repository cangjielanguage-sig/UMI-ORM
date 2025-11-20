/*
 * UMI-ORM - Fluent Query Interface Implementation
 *
 * This file implements the fluent query interface with method chaining
 * to make the API more AI-friendly and predictable for code generation.
 */

package umi.orm.api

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
import umi.orm.core.HttpMethod
import umi.orm.core.Logger
import umi.orm.core.Future
import umi.orm.core.database.DatabaseAdapter
import umi.orm.core.schema.Schema
import umi.orm.core.query.QueryResult
import umi.orm.core.query.QueryError

/// Fluent Query Interface
/// Provides a fluent, chainable API for building database queries
public interface FluentQueryInterface {
    /// Set the source table for the query
    func from(table: String) -> FluentQueryBuilder
    
    /// Add fields to select
    func select(_ fields: String...) -> FluentQueryBuilder
    
    /// Add WHERE condition
    func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder
    
    /// Add AND WHERE condition
    func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder
    
    /// Add OR WHERE condition
    func orWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder
    
    /// Add JOIN clause
    func join(_ table: String, _ on: String, _ type: JoinType = .Inner) -> FluentQueryBuilder
    
    /// Add LEFT JOIN clause
    func leftJoin(_ table: String, _ on: String) -> FluentQueryBuilder
    
    /// Add RIGHT JOIN clause
    func rightJoin(_ table: String, _ on: String) -> FluentQueryBuilder
    
    /// Add GROUP BY clause
    func groupBy(_ fields: String...) -> FluentQueryBuilder
    
    /// Add HAVING clause
    func having(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder
    
    /// Add ORDER BY clause
    func orderBy(_ field: String, _ direction: SortDirection = .Ascending) -> FluentQueryBuilder
    
    /// Set LIMIT clause
    func limit(_ count: Int64) -> FluentQueryBuilder
    
    /// Set OFFSET clause
    func offset(_ count: Int64) -> FluentQueryBuilder
    
    /// Add DISTINCT modifier
    func distinct() -> FluentQueryBuilder
    
    /// Execute the query and return results
    func execute() -> Future<QueryResult, QueryError>
    
    /// Execute the query and return first result
    func first() -> Future<JsonObject?, QueryError>
    
    /// Execute the query and return count
    func count() -> Future<Int64, QueryError>
    
    /// Execute the query and check if any results exist
    func exists() -> Future<Bool, QueryError>
    
    /// Build the query to SQL string
    func build() -> String
}

/// Fluent Query Builder Implementation
public class FluentQueryBuilder : FluentQueryInterface {
    private var queryState: QueryState
    
    public init(
        databaseAdapter: DatabaseAdapter,
        table: String? = nil,
        selectFields: Array<String> = ["*"],
        whereConditions: Array<WhereClause> = [],
        joinClauses: Array<JoinClause> = [],
        groupByFields: Array<String> = [],
        havingConditions: Array<WhereClause> = [],
        orderByClauses: Array<OrderByClause> = [],
        limitValue: Int64? = None,
        offsetValue: Int64? = None,
        distinct: Bool = false,
        parameters: Array<Any> = []
    ) {
        self.queryState = QueryState(
            databaseAdapter: databaseAdapter,
            table: table,
            selectFields: selectFields,
            whereConditions: whereConditions,
            joinClauses: joinClauses,
            groupByFields: groupByFields,
            havingConditions: havingConditions,
            orderByClauses: orderByClauses,
            limitValue: limitValue,
            offsetValue: offsetValue,
            distinct: distinct,
            parameters: parameters
        )
    }
    
    /// Set the source table for the query
    public func from(table: String) -> FluentQueryBuilder {
        self.queryState.table = table
        return self
    }
    
    /// Add fields to select
    public func select(_ fields: String...) -> FluentQueryBuilder {
        self.queryState.selectFields = fields.toArray()
        return self
    }
    
    /// Add SELECT * (all fields)
    public func selectAll() -> FluentQueryBuilder {
        self.queryState.selectFields = ["*"]
        return self
    }
    
    /// Add WHERE condition
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.queryState.whereConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add WHERE IN condition
    public func whereIn(_ field: String, _ values: Array<Any>) -> FluentQueryBuilder {
        // Create an IN condition by combining multiple equality conditions with OR
        if values.isEmpty {
            // If no values, this condition will always be false - add a condition that's never true
            self.where(field, .Equals, "NONEXISTENT_VALUE_FOR_EMPTY_IN")
            return self
        }
        
        var conditions: Array<WhereClause> = []
        for value in values {
            conditions.append(WhereClause(
                field: field,
                operator: .Equals,
                value: value,
                logicalOperator: .Or
            ))
            self.queryState.parameters.append(value)
        }
        
        // Add these to where conditions treating them as a single complex condition
        // For now, we'll just add them individually with OR linking
        for (i, condition) in conditions.enumerated() {
            if i == 0 {
                self.queryState.whereConditions.append(condition)
            } else {
                var condCopy = condition
                condCopy.logicalOperator = .Or
                self.queryState.whereConditions.append(condCopy)
            }
        }
        
        return self
    }
    
    /// Add WHERE NOT IN condition
    public func whereNotIn(_ field: String, _ values: Array<Any>) -> FluentQueryBuilder {
        // Add a NOT IN condition
        // For now, using a combination of conditions
        if !values.isEmpty {
            // Create a complex condition to represent NOT IN
            var conditions: Array<WhereClause> = []
            for value in values {
                conditions.append(WhereClause(
                    field: field,
                    operator: .NotEquals,
                    value: value,
                    logicalOperator: .And
                ))
                self.queryState.parameters.append(value)
            }
            
            // Add the negated conditions - this is a simplified implementation
            // A proper implementation would handle this differently
            for (i, condition) in conditions.enumerated() {
                if i == 0 {
                    self.queryState.whereConditions.append(condition)
                } else {
                    var condCopy = condition
                    condCopy.logicalOperator = .And
                    self.queryState.whereConditions.append(condCopy)
                }
            }
        }
        
        return self
    }
    
    /// Add WHERE BETWEEN condition
    public func whereBetween(_ field: String, _ start: Any, _ end: Any) -> FluentQueryBuilder {
        // Add two conditions: field >= start AND field <= end
        let startClause = WhereClause(
            field: field,
            operator: .GreaterThanOrEqual,
            value: start,
            logicalOperator: .And
        )
        
        let endClause = WhereClause(
            field: field,
            operator: .LessThanOrEqual,
            value: end,
            logicalOperator: .And
        )
        
        self.queryState.whereConditions.append(startClause)
        self.queryState.whereConditions.append(endClause)
        self.queryState.parameters.append(start)
        self.queryState.parameters.append(end)
        
        return self
    }
    
    /// Add WHERE NULL condition
    public func whereNull(_ field: String) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: .IsNull,
            value: None,
            logicalOperator: .And
        )
        self.queryState.whereConditions.append(clause)
        return self
    }
    
    /// Add WHERE NOT NULL condition
    public func whereNotNull(_ field: String) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: .IsNotNull,
            value: None,
            logicalOperator: .And
        )
        self.queryState.whereConditions.append(clause)
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.queryState.whereConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add OR WHERE condition
    public func orWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .Or
        )
        self.queryState.whereConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add JOIN clause
    public func join(_ table: String, _ on: String, _ type: JoinType = .Inner) -> FluentQueryBuilder {
        let join = JoinClause(
            table: table,
            on: on,
            type: type
        )
        self.queryState.joinClauses.append(join)
        return self
    }
    
    /// Add LEFT JOIN clause
    public func leftJoin(_ table: String, _ on: String) -> FluentQueryBuilder {
        return self.join(table, on, .Left)
    }
    
    /// Add RIGHT JOIN clause
    public func rightJoin(_ table: String, _ on: String) -> FluentQueryBuilder {
        return self.join(table, on, .Right)
    }
    
    /// Add INNER JOIN clause
    public func innerJoin(_ table: String, _ on: String) -> FluentQueryBuilder {
        return self.join(table, on, .Inner)
    }
    
    /// Add FULL OUTER JOIN clause
    public func fullOuterJoin(_ table: String, _ on: String) -> FluentQueryBuilder {
        return self.join(table, on, .FullOuter)
    }
    
    /// Add CROSS JOIN clause
    public func crossJoin(_ table: String, _ on: String) -> FluentQueryBuilder {
        return self.join(table, on, .Cross)
    }
    
    /// Add GROUP BY clause
    public func groupBy(_ fields: String...) -> FluentQueryBuilder {
        for field in fields {
            self.queryState.groupByFields.append(field)
        }
        return self
    }
    
    /// Add HAVING clause
    public func having(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.queryState.havingConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add HAVING condition with AND
    public func andHaving(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.queryState.havingConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add HAVING condition with OR
    public func orHaving(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentQueryBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .Or
        )
        self.queryState.havingConditions.append(clause)
        self.queryState.parameters.append(value)
        return self
    }
    
    /// Add ORDER BY clause
    public func orderBy(_ field: String, _ direction: SortDirection = .Ascending) -> FluentQueryBuilder {
        let clause = OrderByClause(
            field: field,
            direction: direction
        )
        self.queryState.orderByClauses.append(clause)
        return self
    }
    
    /// Add MULTIPLE ORDER BY clauses
    public func orderBy(_ orders: OrderByClause...) -> FluentQueryBuilder {
        for order in orders {
            self.queryState.orderByClauses.append(order)
        }
        return self
    }
    
    /// Set LIMIT clause
    public func limit(_ count: Int64) -> FluentQueryBuilder {
        self.queryState.limitValue = count
        return self
    }
    
    /// Set OFFSET clause
    public func offset(_ count: Int64) -> FluentQueryBuilder {
        self.queryState.offsetValue = count
        return self
    }
    
    /// Add DISTINCT modifier
    public func distinct() -> FluentQueryBuilder {
        self.queryState.distinct = true
        return self
    }
    
    /// Add multiple WHERE conditions
    public func whereAll(_ conditions: WhereCondition...) -> FluentQueryBuilder {
        for condition in conditions {
            var clause = WhereClause(
                field: condition.field,
                operator: condition.operator,
                value: condition.value,
                logicalOperator: condition.logicalOperator
            )
            // If not the first condition, set to AND by default
            if self.queryState.whereConditions.isNotEmpty() {
                clause.logicalOperator = .And
            }
            self.queryState.whereConditions.append(clause)
            if condition.value != None {
                self.queryState.parameters.append(condition.value)
            }
        }
        return self
    }
    
    /// Execute the query and return results
    public func execute() -> Future<QueryResult, QueryError> {
        let sql = self.build()
        return self.queryState.databaseAdapter.executeQuery(sql: sql, parameters: self.queryState.parameters)
    }
    
    /// Execute the query and return first result  
    public func first() -> Future<JsonObject?, QueryError> {
        // Create a new query builder with limit 1
        var firstQuery = FluentQueryBuilder(
            databaseAdapter: self.queryState.databaseAdapter,
            table: self.queryState.table,
            selectFields: self.queryState.selectFields,
            whereConditions: self.queryState.whereConditions,
            joinClauses: self.queryState.joinClauses,
            groupByFields: self.queryState.groupByFields,
            havingConditions: self.queryState.havingConditions,
            orderByClauses: self.queryState.orderByClauses,
            limitValue: 1,
            offsetValue: self.queryState.offsetValue,
            distinct: self.queryState.distinct,
            parameters: self.queryState.parameters
        )
        
        return Future<JsonObject?, QueryError> { () -> Result<JsonObject?, QueryError> in
            let result = firstQuery.execute().await()
            switch result {
                case .ok(let queryResult):
                    if queryResult.data.isNotEmpty() {
                        return Result.ok(queryResult.data[0])
                    } else {
                        return Result.ok(None)
                    }
                case .err(let error):
                    return Result.err(error)
            }
        }
    }
    
    /// Execute the query and return count
    public func count() -> Future<Int64, QueryError> {
        // Create a count query from the current query
        var countQuery = FluentQueryBuilder(
            databaseAdapter: self.queryState.databaseAdapter,
            table: self.queryState.table,
            selectFields: ["COUNT(*) as TotalCount"],
            whereConditions: self.queryState.whereConditions,
            joinClauses: self.queryState.joinClauses,
            groupByFields: [],  // No group by for count
            havingConditions: [],  // No having for count
            orderByClauses: [],    // No order by for count
            limitValue: None,
            offsetValue: None,
            distinct: false,       // Distinct handled differently in count
            parameters: self.queryState.parameters
        )
        
        return Future<Int64, QueryError> { () -> Result<Int64, QueryError> in
            let result = countQuery.execute().await()
            switch result {
                case .ok(let queryResult):
                    if queryResult.data.isNotEmpty(), 
                       let row = queryResult.data[0],
                       let countValue = row["TotalCount"] {
                        if let countInt = countValue as? Int64 {
                            return Result.ok(countInt)
                        } else if let countNum = countValue as? Number {
                            return Result.ok(Int64(countNum.toInt()))
                        } else if let countStr = countValue as? String {
                            return Result.ok(Int64(countStr) ?? 0)
                        } else {
                            return Result.ok(0)
                        }
                    }
                    return Result.ok(0)
                case .err(let error):
                    return Result.err(error)
            }
        }
    }
    
    /// Execute the query and check if any results exist
    public func exists() -> Future<Bool, QueryError> {
        // Create a query with limit 1 and check if any results are returned
        var existsQuery = FluentQueryBuilder(
            databaseAdapter: self.queryState.databaseAdapter,
            table: self.queryState.table,
            selectFields: ["1"],
            whereConditions: self.queryState.whereConditions,
            joinClauses: self.queryState.joinClauses,
            groupByFields: self.queryState.groupByFields,
            havingConditions: self.queryState.havingConditions,
            orderByClauses: self.queryState.orderByClauses,
            limitValue: 1,
            offsetValue: self.queryState.offsetValue,
            distinct: self.queryState.distinct,
            parameters: self.queryState.parameters
        )
        
        return Future<Bool, QueryError> { () -> Result<Bool, QueryError> in
            let result = existsQuery.execute().await()
            switch result {
                case .ok(let queryResult):
                    return Result.ok(queryResult.data.isNotEmpty())
                case .err(let error):
                    return Result.err(error)
            }
        }
    }
    
    /// Build the query to SQL string
    public func build() -> String {
        var sql = StringBuilder()
        
        // SELECT clause
        sql.append("SELECT ")
        
        if self.queryState.distinct {
            sql.append("DISTINCT ")
        }
        
        sql.append(self.queryState.selectFields.joined(separator: ", "))
        
        // FROM clause
        if let table = self.queryState.table {
            sql.append(" FROM \(table)")
        }
        
        // JOIN clauses
        for join in self.queryState.joinClauses {
            sql.append(" ")
            sql.append(join.type.toString())
            sql.append(" JOIN ")
            sql.append(join.table)
            sql.append(" ON ")
            sql.append(join.on)
        }
        
        // WHERE clause
        if self.queryState.whereConditions.isNotEmpty() {
            sql.append(" WHERE ")
            var conditions: Array<String> = []
            
            for (i, condition) in self.queryState.whereConditions.enumerated() {
                if i > 0 {
                    sql.append(" \(condition.logicalOperator.toString()) ")
                }
                sql.append("\(condition.field) \(condition.operator.toSqlString()) ?")
            }
        }
        
        // GROUP BY clause
        if self.queryState.groupByFields.isNotEmpty() {
            sql.append(" GROUP BY ")
            sql.append(self.queryState.groupByFields.joined(separator: ", "))
        }
        
        // HAVING clause
        if self.queryState.havingConditions.isNotEmpty() {
            sql.append(" HAVING ")
            
            for (i, condition) in self.queryState.havingConditions.enumerate() {
                if i > 0 {
                    sql.append(" \(condition.logicalOperator.toString()) ")
                }
                sql.append("\(condition.field) \(condition.operator.toSqlString()) ?")
            }
        }
        
        // ORDER BY clause
        if self.queryState.orderByClauses.isNotEmpty() {
            sql.append(" ORDER BY ")
            var orderParts: Array<String> = []
            
            for clause in self.queryState.orderByClauses {
                let directionStr = clause.direction == .Ascending ? "ASC" : "DESC"
                orderParts.append("\(clause.field) \(directionStr)")
            }
            
            sql.append(orderParts.joined(separator: ", "))
        }
        
        // LIMIT clause
        if let limit = self.queryState.limitValue {
            sql.append(" LIMIT \(limit)")
        }
        
        // OFFSET clause
        if let offset = self.queryState.offsetValue {
            sql.append(" OFFSET \(offset)")
        }
        
        return sql.toString()
    }
    
    /// Get the parameters for the query
    public func getParameters() -> Array<Any> {
        return self.queryState.parameters
    }
    
    /// Get the current table
    public func getTable() -> String? {
        return self.queryState.table
    }
    
    /// Get the select fields
    public func getSelectFields() -> Array<String> {
        return self.queryState.selectFields
    }
    
    /// Get the where conditions
    public func getWhereConditions() -> Array<WhereClause> {
        return self.queryState.whereConditions
    }
    
    /// Clone the query builder
    public func clone() -> FluentQueryBuilder {
        return FluentQueryBuilder(
            databaseAdapter: self.queryState.databaseAdapter,
            table: self.queryState.table,
            selectFields: self.queryState.selectFields.clone(),
            whereConditions: self.queryState.whereConditions.clone(),
            joinClauses: self.queryState.joinClauses.clone(),
            groupByFields: self.queryState.groupByFields.clone(),
            havingConditions: self.queryState.havingConditions.clone(),
            orderByClauses: self.queryState.orderByClauses.clone(),
            limitValue: self.queryState.limitValue,
            offsetValue: self.queryState.offsetValue,
            distinct: self.queryState.distinct,
            parameters: self.queryState.parameters.clone()
        )
    }
}

/// Query State - holds the internal state of a query in progress
private class QueryState {
    var databaseAdapter: DatabaseAdapter
    var table: String?
    var selectFields: Array<String>
    var whereConditions: Array<WhereClause>
    var joinClauses: Array<JoinClause>
    var groupByFields: Array<String>
    var havingConditions: Array<WhereClause>
    var orderByClauses: Array<OrderByClause>
    var limitValue: Int64?
    var offsetValue: Int64?
    var distinct: Bool
    var parameters: Array<Any>
    
    init(
        databaseAdapter: DatabaseAdapter,
        table: String?,
        selectFields: Array<String>,
        whereConditions: Array<WhereClause>,
        joinClauses: Array<JoinClause>,
        groupByFields: Array<String>,
        havingConditions: Array<WhereClause>,
        orderByClauses: Array<OrderByClause>,
        limitValue: Int64?,
        offsetValue: Int64?,
        distinct: Bool,
        parameters: Array<Any>
    ) {
        self.databaseAdapter = databaseAdapter
        self.table = table
        self.selectFields = selectFields
        self.whereConditions = whereConditions
        self.joinClauses = joinClauses
        self.groupByFields = groupByFields
        self.havingConditions = havingConditions
        self.orderByClauses = orderByClauses
        self.limitValue = limitValue
        self.offsetValue = offsetValue
        self.distinct = distinct
        self.parameters = parameters
    }
}

/// Where Clause
public class WhereClause {
    public let field: String
    public let operator: ComparisonOperator
    public let value: Any
    public var logicalOperator: LogicalOperator
    
    public init(field: String, operator: ComparisonOperator, value: Any, logicalOperator: LogicalOperator = .And) {
        self.field = field
        self.operator = operator
        self.value = value
        self.logicalOperator = logicalOperator
    }
}

/// Join Clause
public class JoinClause {
    public let table: String
    public let on: String
    public let type: JoinType
    
    public init(table: String, on: String, type: JoinType) {
        self.table = table
        self.on = on
        self.type = type
    }
}

/// Order By Clause
public class OrderByClause {
    public let field: String
    public let direction: SortDirection
    
    public init(field: String, direction: SortDirection) {
        self.field = field
        self.direction = direction
    }
}

/// Where Condition (more comprehensive than WhereClause)
public class WhereCondition {
    public let field: String
    public let operator: ComparisonOperator
    public let value: Any
    public let logicalOperator: LogicalOperator
    
    public init(field: String, operator: ComparisonOperator, value: Any, logicalOperator: LogicalOperator = .And) {
        self.field = field
        self.operator = operator
        self.value = value
        self.logicalOperator = logicalOperator
    }
}

/// Join Type
public enum JoinType {
    case Inner
    case Left
    case Right
    case FullOuter
    case Cross
    
    public func toString() -> String {
        switch self {
            case .Inner: return "INNER"
            case .Left: return "LEFT"
            case .Right: return "RIGHT"
            case .FullOuter: return "FULL OUTER"
            case .Cross: return "CROSS"
        }
    }
}

/// Sort Direction
public enum SortDirection {
    case Ascending
    case Descending
    
    public func toString() -> String {
        switch self {
            case .Ascending: return "ASC"
            case .Descending: return "DESC"
        }
    }
}

/// Logical Operator 
public enum LogicalOperator {
    case And
    case Or
    
    public func toString() -> String {
        switch self {
            case .And: return "AND"
            case .Or: return "OR"
        }
    }
}

/// Query Error
public enum QueryError : Error {
    case databaseError(DatabaseError)
    case validationError(String)
    case executionTimeout
    case invalidQueryState(String)
    
    public var message: String {
        switch self {
            case .databaseError(let dbError):
                return "Database error: \(dbError.message)"
            case .validationError(let msg):
                return "Validation error: \(msg)"
            case .executionTimeout:
                return "Query execution timed out"
            case .invalidQueryState(let msg):
                return "Invalid query state: \(msg)"
        }
    }
}

/// Query Result
public class QueryResult {
    public let data: Array<JsonObject>
    public let affectedRows: Int64
    public let executionTime: Duration
    public let hasErrors: Bool
    public let errors: Array<String>
    
    public init(
        data: Array<JsonObject> = [],
        affectedRows: Int64 = 0,
        executionTime: Duration = Duration.zero,
        hasErrors: Bool = false,
        errors: Array<String> = []
    ) {
        self.data = data
        self.affectedRows = affectedRows
        self.executionTime = executionTime
        self.hasErrors = hasErrors
        self.errors = errors
    }
    
    public func isEmpty() -> Bool {
        return self.data.isEmpty()
    }
    
    public func count() -> Int64 {
        return Int64(self.data.size)
    }
    
    public func first() -> JsonObject? {
        return self.data.first()
    }
    
    public func last() -> JsonObject? {
        return self.data.last()
    }
}

/// Comparison Operator Extensions
extension ComparisonOperator {
    public func toSqlString() -> String {
        switch self {
            case .Equals: return "="
            case .NotEquals: return "!="
            case .GreaterThan: return ">"
            case .GreaterThanOrEqual: return ">="
            case .LessThan: return "<"
            case .LessThanOrEqual: return "<="
            case .Like: return "LIKE"
            case .ILike: return "ILIKE"  // PostgreSQL specific
            case .In: return "IN"
            case .NotIn: return "NOT IN"
            case .IsNull: return "IS NULL"
            case .IsNotNull: return "IS NOT NULL"
            case .Between: return "BETWEEN"
            case .Exists: return "EXISTS"
            case .NotExists: return "NOT EXISTS"
        }
    }
}

/// Fluent Query Factory
/// Creates instances of the fluent query builder
public class FluentQueryFactory {
    private var databaseAdapter: DatabaseAdapter
    
    public init(databaseAdapter: DatabaseAdapter) {
        self.databaseAdapter = databaseAdapter
    }
    
    /// Create a new fluent query builder
    public func create(table: String) -> FluentQueryBuilder {
        return FluentQueryBuilder(
            databaseAdapter: self.databaseAdapter,
            table: table
        )
    }
    
    /// Create a select query builder with all fields
    public func select(from table: String) -> FluentQueryBuilder {
        return FluentQueryBuilder(
            databaseAdapter: self.databaseAdapter,
            table: table,
            selectFields: ["*"]
        )
    }
    
    /// Create an insert query builder (returns a different interface in a full implementation)
    public func insert(into table: String) -> FluentInsertBuilder {
        return FluentInsertBuilder(
            databaseAdapter: self.databaseAdapter,
            table: table
        )
    }
    
    /// Create an update query builder (returns a different interface in a full implementation)
    public func update(table: String) -> FluentUpdateBuilder {
        return FluentUpdateBuilder(
            databaseAdapter: self.databaseAdapter,
            table: table
        )
    }
    
    /// Create a delete query builder (returns a different interface in a full implementation)
    public func delete(from table: String) -> FluentDeleteBuilder {
        return FluentDeleteBuilder(
            databaseAdapter: self.databaseAdapter,
            table: table
        )
    }
}

/// Fluent Insert Builder (for completeness)
public class FluentInsertBuilder {
    private var databaseAdapter: DatabaseAdapter
    private var table: String
    private var fields: HashMap<String, Any> = HashMap<String, Any>()
    private var batchData: Array<HashMap<String, Any>> = []
    
    public init(databaseAdapter: DatabaseAdapter, table: String) {
        self.databaseAdapter = databaseAdapter
        self.table = table
    }
    
    /// Set a field value
    public func set(field: String, value: Any) -> FluentInsertBuilder {
        self.fields[field] = value
        return self
    }
    
    /// Set multiple field values
    public func set(values: HashMap<String, Any>) -> FluentInsertBuilder {
        for (key, value) in values {
            self.fields[key] = value
        }
        return self
    }
    
    /// Add data for batch insertion
    public func addBatch(data: HashMap<String, Any>) -> FluentInsertBuilder {
        self.batchData.append(data)
        return self
    }
    
    /// Execute the insert operation
    public func execute() -> Future<Int64, QueryError> {  // Returns number of inserted rows
        // Implementation would build and execute the INSERT statement
        // For now returning a placeholder future
        return Future<Int64, QueryError> { () -> Result<Int64, QueryError> in
            // In a real implementation, this would execute the insert query
            return Result.ok(1)  // Assuming 1 row inserted
        }
    }
    
    /// Execute batch insert
    public func executeBatch() -> Future<Int64, QueryError> {  // Returns total number of inserted rows
        // Implementation would build and execute the batch INSERT statement
        return Future<Int64, QueryError> { () -> Result<Int64, QueryError> in
            // In a real implementation, this would execute the batch insert query
            return Result.ok(Int64(self.batchData.size))  // Return number of rows in batch
        }
    }
}

/// Fluent Update Builder (for completeness)
public class FluentUpdateBuilder {
    private var databaseAdapter: DatabaseAdapter
    private var table: String
    private var setFields: HashMap<String, Any> = HashMap<String, Any>()
    private var whereConditions: Array<WhereClause> = []
    private var parameters: Array<Any> = []
    
    public init(databaseAdapter: DatabaseAdapter, table: String) {
        self.databaseAdapter = databaseAdapter
        self.table = table
    }
    
    /// Set a field value
    public func set(field: String, value: Any) -> FluentUpdateBuilder {
        self.setFields[field] = value
        return self
    }
    
    /// Set multiple field values
    public func set(values: HashMap<String, Any>) -> FluentUpdateBuilder {
        for (key, value) in values {
            self.setFields[key] = value
        }
        return self
    }
    
    /// Add WHERE condition
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentUpdateBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(clause)
        self.parameters.append(value)
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentUpdateBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(clause)
        self.parameters.append(value)
        return self
    }
    
    /// Execute the update operation
    public func execute() -> Future<Int64, QueryError> {  // Returns number of affected rows
        return Future<Int64, QueryError> { () -> Result<Int64, QueryError> in
            // In a real implementation, this would build and execute the UPDATE statement
            return Result.ok(1)  // Assuming 1 row updated
        }
    }
}

/// Fluent Delete Builder (for completeness)
public class FluentDeleteBuilder {
    private var databaseAdapter: DatabaseAdapter
    private var table: String
    private var whereConditions: Array<WhereClause> = []
    private var parameters: Array<Any> = []
    
    public init(databaseAdapter: DatabaseAdapter, table: String) {
        self.databaseAdapter = databaseAdapter
        self.table = table
    }
    
    /// Add WHERE condition
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentDeleteBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(clause)
        self.parameters.append(value)
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> FluentDeleteBuilder {
        let clause = WhereClause(
            field: field,
            operator: operator,
            value: value,
            logicalOperator: .And
        )
        self.whereConditions.append(clause)
        self.parameters.append(value)
        return self
    }
    
    /// Execute the delete operation
    public func execute() -> Future<Int64, QueryError> {  // Returns number of deleted rows
        return Future<Int64, QueryError> { () -> Result<Int64, QueryError> in
            // In a real implementation, this would build and execute the DELETE statement
            return Result.ok(1)  // Assuming 1 row deleted
        }
    }
}

// MARK: - AI-Friendly Extensions and Utilities

/// AI Query Assistant
/// Helps with auto-completing and suggesting query patterns that are more 
/// predictable for AI code generation
public class AiQueryAssistant {
    /// Suggest common query patterns based on entity type
    public static func suggestQueryPattern(entityType: String) -> Array<String> {
        switch entityType.lowercased() {
            case "user", "customer", "account":
                return [
                    "SELECT * FROM \(entityType) WHERE active = 1 ORDER BY created_at DESC",
                    "SELECT COUNT(*) FROM \(entityType) WHERE created_at > ?",
                    "SELECT * FROM \(entityType) WHERE email LIKE ? OR name LIKE ?"
                ]
            case "product", "item", "inventory":
                return [
                    "SELECT * FROM \(entityType) WHERE price > ? AND stock > 0 ORDER BY price ASC",
                    "SELECT category, COUNT(*) as count FROM \(entityType) GROUP BY category",
                    "SELECT * FROM \(entityType) WHERE name LIKE ? AND price BETWEEN ? AND ?"
                ]
            case "order", "purchase", "transaction":
                return [
                    "SELECT * FROM \(entityType) WHERE status = ? AND created_at > ?",
                    "SELECT *, SUM(total) as customer_total FROM \(entityType) WHERE customer_id = ?",
                    "SELECT * FROM \(entityType) WHERE created_at BETWEEN ? AND ? ORDER BY created_at DESC"
                ]
            default:
                return [
                    "SELECT * FROM \(entityType)",
                    "SELECT COUNT(*) FROM \(entityType)",
                    "SELECT * FROM \(entityType) WHERE id = ?"
                ]
        }
    }
    
    /// Validate query pattern for AI-friendliness
    public static func isAIFriendlyQuery(query: String) -> Bool {
        // AI-friendly queries should have:
        // 1. Clear, predictable structure
        // 2. Standard SQL patterns
        // 3. Avoid complex nested queries when simpler ones would work
        
        let lowerQuery = query.lowercased()
        
        // Check for basic structural elements
        let hasSelect = lowerQuery.contains("select")
        let hasFrom = lowerQuery.contains("from")
        let hasStandardClauses = lowerQuery.contains("where") || 
                                 lowerQuery.contains("order by") || 
                                 lowerQuery.contains("group by") ||
                                 lowerQuery.contains("limit")
        
        // Check for overly complex elements that might confuse AI
        let hasComplexElements = lowerQuery.contains("union") || 
                                 lowerQuery.contains("with") ||  // CTEs
                                 (lowerQuery.countOf("(") > 3)  // Multiple nesting levels
        
        return hasSelect && hasFrom && !hasComplexElements
    }
    
    /// Normalize query for consistent AI processing
    public static func normalizeQuery(query: String) -> String {
        var normalized = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)  // Multiple spaces to single space
            .replacingOccurrences(of: "\\(\\s+", with: "(", options: .regularExpression)  // Spaces after parentheses
            .replacingOccurrences(of: "\\s+\\)", with: ")", options: .regularExpression)  // Spaces before parentheses
        
        // Ensure standard capitalization of SQL keywords
        normalized = normalized
            .replacingOccurrences(of: "\\bselect\\b", with: "SELECT", options: .regularExpression)
            .replacingOccurrences(of: "\\bfrom\\b", with: "FROM", options: .regularExpression)
            .replacingOccurrences(of: "\\bwhere\\b", with: "WHERE", options: .regularExpression)
            .replacingOccurrences(of: "\\border by\\b", with: "ORDER BY", options: .regularExpression)
            .replacingOccurrences(of: "\\bgroup by\\b", with: "GROUP BY", options: .regularExpression)
            .replacingOccurrences(of: "\\bhaving\\b", with: "HAVING", options: .regularExpression)
            .replacingOccurrences(of: "\\blimit\\b", with: "LIMIT", options: .regularExpression)
            .replacingOccurrences(of: "\\boffset\\b", with: "OFFSET", options: .regularExpression)
            .replacingOccurrences(of: "\\bas\\b", with: "AS", options: .regularExpression)
        
        return normalized
    }
}

/// Query Pattern Validator
/// Validates that queries follow predictable patterns suitable for AI generation
public class QueryPatternValidator {
    /// Validate if a query follows good patterns for AI
    public static func validateAiQueryPattern(query: String) -> ValidationResult {
        var errors: Array<String> = []
        var warnings: Array<String> = []
        var isPredictable = true
        
        let normalizedQuery = AiQueryAssistant.normalizeQuery(query: query)
        
        // Check if query is AI-friendly
        if !AiQueryAssistant.isAIFriendlyQuery(query: normalizedQuery) {
            errors.append("Query does not follow AI-friendly patterns")
            isPredictable = false
        }
        
        // Check for parameterized queries (good for security and predictability)
        let hasParameters = normalizedQuery.contains("?") || normalizedQuery.contains("@")
        if !hasParameters {
            warnings.append("Consider using parameterized queries for security")
        }
        
        // Check query length
        if normalizedQuery.count > 1000 {
            warnings.append("Query is quite long, consider breaking it into simpler components")
        }
        
        // Check for common patterns that AIs struggle with
        if normalizedQuery.contains("with") {  // Recursive CTEs
            warnings.append("CTEs may be challenging for AI to generate correctly")
        }
        
        if normalizedQuery.matches(pattern: "select\\s+\\*") && !normalizedQuery.lowercased().contains("limit") {
            warnings.append("Using SELECT * without LIMIT may return large result sets")
        }
        
        return ValidationResult(
            isValid: errors.isEmpty,
            errors: errors,
            warnings: warnings,
            isPredictable: isPredictable
        )
    }
}

/// Validation Result
public class ValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    public let warnings: Array<String>
    public let isPredictable: Bool
    
    public init(isValid: Bool, errors: Array<String>, warnings: Array<String>, isPredictable: Bool = true) {
        self.isValid = isValid
        self.errors = errors
        self.warnings = warnings
        self.isPredictable = isPredictable
    }
    
    public func hasErrors() -> Bool {
        return !self.errors.isEmpty
    }
    
    public func hasWarnings() -> Bool {
        return !self.warnings.isEmpty
    }
    
    public func isSuccess() -> Bool {
        return self.isValid && self.errors.isEmpty
    }
}
