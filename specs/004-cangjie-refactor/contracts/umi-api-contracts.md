# UMI Library API Contracts

## Overview
This document defines the expected interfaces and contracts for the UMI library after refactoring to comply with Cangjie programming standards.

## Module: Database Connection

### Interface: Connection
```cangjie
interface Connection {
    connect(): Result<void, ConnectionError>
    disconnect(): Result<void, ConnectionError>
    isConnected(): bool
}
```

### Interface: Pool
```cangjie
interface Pool {
    getConnection(): Result<Connection, PoolError>
    releaseConnection(conn: Connection): Result<void, PoolError>
    closeAll(): Result<void, PoolError>
}
```

## Module: Query Building

### Interface: QueryBuilder
```cangjie
interface QueryBuilder {
    select(fields: List<String>): QueryBuilder
    from(table: String): QueryBuilder
    where(condition: String, params: List<Value>): QueryBuilder
    orderBy(field: String, direction: OrderDirection): QueryBuilder
    limit(count: Int): QueryBuilder
    build(): Query
}
```

### Interface: Query
```cangjie
interface Query {
    execute<T>(connection: Connection): Result<List<T>, QueryError>
    executeRaw(connection: Connection): Result<List<Map<String, Value>>, QueryError>
}
```

## Module: Model Definition

### Interface: Model
```cangjie
interface Model<T> {
    find(id: String): Result<Option<T>,ModelError>
    findAll(): Result<List<T>, ModelError>
    create(data: T): Result<T, ModelError>
    update(id: String, data: T): Result<T, ModelError>
    delete(id: String): Result<bool, ModelError>
    where(condition: WhereCondition): Result<List<T>, ModelError>
}
```

## Module: Transaction Management

### Interface: Transaction
```cangjie
interface Transaction {
    begin(): Result<void, TransactionError>
    commit(): Result<void, TransactionError>
    rollback(): Result<void, TransactionError>
    isInTransaction(): bool
}
```

## Common Error Types

### ConnectionError
- InvalidConfig: Configuration parameters are invalid
- ConnectionFailed: Failed to establish connection to database
- ConnectionTimeout: Connection attempt timed out

### QueryError
- SyntaxError: SQL query syntax is invalid
- ConstraintViolation: Database constraint was violated
- ExecutionFailed: Query execution failed for unknown reason

### ModelError
- NotFound: Requested record was not found
- ValidationFailed: Data validation failed
- OperationFailed: Model operation failed for unknown reason

### TransactionError
- AlreadyInTransaction: Transaction already in progress
- TransactionNotStarted: Operation requires active transaction
- TransactionFailed: Transaction operation failed

## Data Types

### Value
A union type representing different data types that can be stored in the database:
- String
- Int
- Float
- Bool
- Date
- Bytes
- Null

### OrderDirection
An enum for ordering direction:
- ASC
- DESC

### WhereCondition
A structured representation of WHERE conditions in queries:
- field: String
- operator: String (e.g., "=", "!=", ">", "<", "IN", "LIKE")
- value: Value