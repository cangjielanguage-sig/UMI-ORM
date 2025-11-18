/*
 * UMI-ORM - NoSQL Query Builder Implementation
 *
 * This file implements the NoSQL-specific query builder for MongoDB
 * that constructs queries for document-based databases.
 */

package umi.orm.core.query

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.json.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import httpclient4cj.*

/// NoSQL Query Builder for MongoDB
/// Implements query building for document-based databases like MongoDB
public class NoSqlQueryBuilder : QueryBuilder {
    private var collection: String = ""
    private var queryFilter: JsonObject = JsonObject()
    private var projection: JsonObject = JsonObject()
    private var sortOptions: JsonObject = JsonObject()
    private var updateOperations: JsonObject = JsonObject()
    private var limitValue: Int64? = null
    private var skipValue: Int64? = null
    private var currentQueryType: QueryType = QueryType.Select
    
    /// Initialize a new NoSQL query builder
    public init() {
        // Initialize with default empty values
    }
    
    /// Set the target collection for the query
    public func from(collection: String) -> QueryBuilder {
        self.collection = collection
        return self
    }
    
    /// Add fields to select (in MongoDB terms, projection)
    public func select(_ fields: String...) -> QueryBuilder {
        self.currentQueryType = QueryType.Select
        for field in fields {
            self.projection.set(key: field, value: JsonValue(1))  // Include field in projection
        }
        return self
    }
    
    /// Add WHERE condition (in MongoDB terms, filter)
    public func where(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        let mongoOperator = self.convertOperatorToMongoOp(operator)
        var currentFilter = self.queryFilter
        
        // Create the condition based on operator and value
        let condition = self.createCondition(field: field, mongoOp: mongoOperator, value: value)
        
        // Merge the condition into the current filter
        currentFilter = self.mergeFilter(currentFilter, condition)
        self.queryFilter = currentFilter
        
        return self
    }
    
    /// Add AND WHERE condition
    public func andWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        // In MongoDB, multiple conditions in the same object are implicitly ANDed
        return self.where(field, operator, value)
    }
    
    /// Add OR WHERE condition
    public func orWhere(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        // Create the condition based on operator and value for this field
        let mongoOperator = self.convertOperatorToMongoOp(operator)
        let condition = self.createCondition(field: field, mongoOp: mongoOperator, value: value)
        
        // If there's already an $or in the filter, add to it, otherwise create new $or
        var currentFilter = self.queryFilter
        var orArray: Array<JsonObject> = []
        
        if currentFilter.has(key: "$or") {
            // Get existing $or array and add to it
            if let existingOr = currentFilter.get(key: "$or")?.asArray() {
                for item in existingOr {
                    if let obj = item.asObject() {
                        orArray.append(obj)
                    }
                }
            }
            // Remove the old $or from the filter
            currentFilter.remove(key: "$or")
        }
        
        orArray.append(condition)
        currentFilter.set(key: "$or", value: JsonValue(orArray))
        
        self.queryFilter = currentFilter
        return self
    }
    
    /// Add JOIN clause (not applicable to MongoDB, but we can simulate with lookups)
    public func join(_ table: String, _ on: String, _ type: JoinType = JoinType.Inner) -> QueryBuilder {
        // MongoDB doesn't have JOINs, but we can use $lookup for similar functionality
        // This would be implemented in a more complete version
        return self
    }
    
    /// Add LEFT JOIN clause (simulated with $lookup)
    public func leftJoin(_ table: String, _ on: String) -> QueryBuilder {
        // MongoDB doesn't have JOINs, $lookup is the closest equivalent
        return self
    }
    
    /// Add RIGHT JOIN clause (simulated with $lookup)
    public func rightJoin(_ table: String, _ on: String) -> QueryBuilder {
        // MongoDB doesn't have JOINs, $lookup is the closest equivalent
        return self
    }
    
    /// Add INNER JOIN clause (simulated with $lookup)
    public func innerJoin(_ table: String, _ on: String) -> QueryBuilder {
        // MongoDB doesn't have JOINs, $lookup is the closest equivalent
        return self
    }
    
    /// Add GROUP BY clause (in MongoDB terms, aggregation pipeline with $group)
    public func groupBy(_ fields: String...) -> QueryBuilder {
        // GROUP BY in MongoDB is handled through aggregation pipeline
        // This would be implemented in a more complete version
        return self
    }
    
    /// Add HAVING clause (in MongoDB terms, used with aggregation pipeline)
    public func having(_ field: String, _ operator: ComparisonOperator, _ value: Any) -> QueryBuilder {
        // HAVING in MongoDB is handled through aggregation pipeline with $match after $group
        return self
    }
    
    /// Add ORDER BY clause (in MongoDB terms, sort)
    public func orderBy(_ field: String, _ direction: SortDirection = SortDirection.Ascending) -> QueryBuilder {
        let sortValue = direction == SortDirection.Ascending ? JsonValue(1) : JsonValue(-1)
        self.sortOptions.set(key: field, value: sortValue)
        return self
    }
    
    /// Add ORDER BY clause for multiple fields
    public func orderBy(_ sorts: OrderBy...) -> QueryBuilder {
        for sort in sorts {
            let sortValue = sort.direction == SortDirection.Ascending ? JsonValue(1) : JsonValue(-1)
            self.sortOptions.set(key: sort.field, value: sortValue)
        }
        return self
    }
    
    /// Set LIMIT clause
    public func limit(_ count: Int64) -> QueryBuilder {
        self.limitValue = count
        return self
    }
    
    /// Set OFFSET clause (in MongoDB terms, skip)
    public func offset(_ count: Int64) -> QueryBuilder {
        self.skipValue = count
        return self
    }
    
    /// Add DISTINCT modifier (in MongoDB terms, handled differently)
    public func distinct() -> QueryBuilder {
        // In MongoDB, distinct is a separate operation; for queries we handle this in execution
        return self
    }
    
    /// Add UNION with another query (not directly applicable to MongoDB)
    public func union(_ query: QueryBuilder) -> QueryBuilder {
        return self
    }
    
    /// Add UNION ALL with another query (not directly applicable to MongoDB)
    public func unionAll(_ query: QueryBuilder) -> QueryBuilder {
        return self
    }
    
    /// Build the query into a Query object
    public func build() -> Query {
        return Query(
            type: self.currentQueryType,
            collection: self.collection,
            filter: self.queryFilter,
            projection: self.projection,
            sort: self.sortOptions,
            limit: self.limitValue,
            skip: self.skipValue
        )
    }
    
    /// Get the MongoDB query representation as JSON
    public func toMongoQuery() -> JsonObject {
        var queryObj = JsonObject()
        queryObj.set(key: "filter", value: JsonValue(self.queryFilter))
        queryObj.set(key: "collection", value: JsonValue(self.collection))
        
        if !self.projection.isEmpty() {
            queryObj.set(key: "projection", value: JsonValue(self.projection))
        }
        
        if !self.sortOptions.isEmpty() {
            queryObj.set(key: "sort", value: JsonValue(self.sortOptions))
        }
        
        if let limit = self.limitValue {
            queryObj.set(key: "limit", value: JsonValue(limit))
        }
        
        if let skip = self.skipValue {
            queryObj.set(key: "skip", value: JsonValue(skip))
        }
        
        return queryObj
    }
    
    /// Get the query representation as string (for logging/debugging)
    public func toSQL() -> String {
        // For MongoDB, this would return a JSON representation of the query
        return self.toMongoQuery().toString()
    }
    
    /// Get the parameters for the query (empty for MongoDB as it uses JSON objects)
    public func getParameters() -> Array<Any> {
        // MongoDB queries use JSON objects, not parameters like SQL
        return []
    }
    
    /// Execute the query and return results
    public func execute(dbAdapter: DatabaseAdapter) -> QueryResult {
        // This would execute the MongoDB query through the adapter
        // Implementation depends on the specific adapter interface
        return QueryResult()
    }
    
    /// Execute the query and return first result
    public func first(dbAdapter: DatabaseAdapter) -> JsonObject? {
        let limitedQuery = self.limit(1)
        let result = limitedQuery.execute(dbAdapter: dbAdapter)
        return result.data.first
    }
    
    /// Execute the query and return count
    public func count(dbAdapter: DatabaseAdapter) -> Int64 {
        // Execute a count query through the adapter
        // This would call a count method on the adapter
        return 0
    }
    
    /// Execute the query and check if any results exist
    public func exists(dbAdapter: DatabaseAdapter) -> Bool {
        let count = self.limit(1).count(dbAdapter: dbAdapter)
        return count > 0
    }
    
    // Helper methods for MongoDB query construction
    
    /// Convert comparison operator to MongoDB operator
    private func convertOperatorToMongoOp(_ op: ComparisonOperator) -> String {
        switch op {
            case ComparisonOperator.Equals => return "$eq"
            case ComparisonOperator.NotEquals => return "$ne"
            case ComparisonOperator.GreaterThan => return "$gt"
            case ComparisonOperator.GreaterThanOrEqual => return "$gte"
            case ComparisonOperator.LessThan => return "$lt"
            case ComparisonOperator.LessThanOrEqual => return "$lte"
            case ComparisonOperator.Like => return "$regex"  // For pattern matching
            case ComparisonOperator.ILike => return "$regex" // For case-insensitive pattern matching
            case ComparisonOperator.In => return "$in"
            case ComparisonOperator.NotIn => return "$nin"
            case ComparisonOperator.IsNull => return "$exists"  // Use with value false
            case ComparisonOperator.IsNotNull => return "$exists" // Use with value true
            case ComparisonOperator.Between => return "$gte"  // Would need to combine with $lte
            case ComparisonOperator.Exists => return "$exists"
            case ComparisonOperator.NotExists => return "$exists" // Use with value false
        }
    }
    
    /// Create a condition object for the filter
    private func createCondition(field: String, mongoOp: String, value: Any) -> JsonObject {
        var condition = JsonObject()
        var operatorObj = JsonObject()
        
        switch mongoOp {
            case "$exists" => {
                if value is Bool {
                    operatorObj.set(key: mongoOp, value: JsonValue(value as! Bool))
                } else {
                    // Default to true for exists
                    operatorObj.set(key: mongoOp, value: JsonValue(true))
                }
            }
            case "$regex" => {
                // For LIKE operations, convert SQL LIKE pattern to regex
                if let valueStr = value as? String {
                    let regexValue = self.sqlLikeToRegex(likePattern: valueStr)
                    operatorObj.set(key: mongoOp, value: JsonValue(regexValue))
                } else {
                    operatorObj.set(key: mongoOp, value: JsonValue(String(describing: value)))
                }
            }
            case "$in", "$nin" => {
                // Value should be an array for these operators
                if let valueArray = value as? Array<Any> {
                    var jsonValues = Array<JsonValue>()
                    for v in valueArray {
                        jsonValues.append(JsonValue(String(describing: v)))
                    }
                    operatorObj.set(key: mongoOp, value: JsonValue(jsonValues))
                } else {
                    // If it's not an array, treat as single-element array
                    operatorObj.set(key: mongoOp, value: JsonValue([JsonValue(String(describing: value))]))
                }
            }
            case "$not" => {
                // Special handling for NOT operations
                var notObj = JsonObject()
                notObj.set(key: mongoOp, value: JsonValue(String(describing: value)))
                var conditionForField = JsonObject()
                conditionForField.set(key: field, value: JsonValue(notObj))
                return conditionForField
            }
            default => {
                operatorObj.set(key: mongoOp, value: JsonValue(String(describing: value)))
            }
        }
        
        condition.set(key: field, value: JsonValue(operatorObj))
        return condition
    }
    
    /// Convert SQL LIKE pattern to MongoDB regex
    private func sqlLikeToRegex(likePattern: String) -> String {
        var regexPattern = likePattern
        // Replace SQL LIKE wildcards with regex equivalents
        regexPattern = regexPattern.replace("%", ".*")
        regexPattern = regexPattern.replace("_", ".")
        // Add anchors for full string match (equivalent to LIKE)
        return "^" + regexPattern + "$"
    }
    
    /// Merge two filter objects
    private func mergeFilter(_ filter1: JsonObject, _ filter2: JsonObject) -> JsonObject {
        var result = JsonObject()
        
        // Add all properties from filter1
        for key in filter1.keys() {
            result.set(key: key, value: filter1.get(key: key)!)
        }
        
        // Add all properties from filter2
        for key in filter2.keys() {
            result.set(key: key, value: filter2.get(key: key)!)
        }
        
        return result
    }
}

/// Extension to add MongoDB-specific functionality to Query class
extension Query {
    public let collection: String
    public let filter: JsonObject
    public let projection: JsonObject
    public let sort: JsonObject
    public let limit: Int64?
    public let skip: Int64?
    
    public init(
        type: QueryType = QueryType.Select,
        collection: String = "",
        filter: JsonObject = JsonObject(),
        projection: JsonObject = JsonObject(),
        sort: JsonObject = JsonObject(), 
        limit: Int64? = null,
        skip: Int64? = null,
        parameters: Array<Any> = []
    ) {
        self.collection = collection
        self.filter = filter
        self.projection = projection
        self.sort = sort
        self.limit = limit
        self.skip = skip
        
        // Call the original init
        self.type = type
        self.parameters = parameters
    }
}
