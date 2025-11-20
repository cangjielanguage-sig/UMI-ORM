package umi.orm.core.database

import umi.orm.core.DatabaseConfig
import umi.orm.core.UMIError
import umi.orm.core.IDatabaseConnection
import umi.orm.core.ConnectionPoolConfig
import umi.orm.core.DatabaseConnectionError
import umi.orm.core.IDatabaseAdapter
import umi.orm.utils.Logger
import std.time.DateTime
import std.time.Duration
import std.collections.Array
import std.collections.LinkedList
import std.collections.HashSet
import std.concurrent.Mutex
import std.concurrent.ConditionVariable
import std.thread.Random

/// Connection Pool Interface and Base Implementation
/// Manages database connections efficiently with thread safety

/// Connection Pool Statistics
/// Tracks pool performance metrics
public class PoolStatistics {
    public var totalCreated: Int64 = 0
    public var totalBorrowed: Int64 = 0
    public var totalReturned: Int64 = 0
    public var currentActive: Int64 = 0
    public var currentIdle: Int64 = 0
    public var maxActive: Int64 = 0
    public var totalWaitTime: Duration = Duration.milliseconds(0)
    public var totalBorrowAttempts: Int64 = 0
    public var totalTimeouts: Int64 = 0
    
    public init() {}
    
    /// Get average wait time for connections
    public func getAverageWaitTime(): Duration {
        if (totalBorrowed == 0) {
            return Duration.milliseconds(0)
        }
        return Duration.milliseconds(totalWaitTime.toMilliseconds() / totalBorrowed)
    }
    
    /// Get pool utilization percentage
    public func getUtilizationPercentage(): Float64 {
        let total = currentActive + currentIdle
        if (total == 0) {
            return 0.0
        }
        return (currentActive as Float64) / (total as Float64) * 100.0
    }
    
    /// Reset statistics
    public func reset(): Unit {
        totalCreated = 0
        totalBorrowed = 0
        totalReturned = 0
        currentActive = 0
        currentIdle = 0
        maxActive = 0
        totalWaitTime = Duration.milliseconds(0)
        totalBorrowAttempts = 0
        totalTimeouts = 0
    }
}

/// Connection Pool
/// Thread-safe pool of database connections
public class ConnectionPool {
    private let config: DatabaseConfig
    private let poolConfig: ConnectionPoolConfig
    private let factory: ConnectionFactory
    private let logger: Logger
    
    private var connections: Array<PooledConnection> = Array<PooledConnection>()
    private var idleConnections: LinkedList<PooledConnection> = LinkedList<PooledConnection>()
    private var activeConnections: HashSet<PooledConnection> = HashSet<PooledConnection>()
    private var waitingQueue: LinkedList<WaitingBorrower> = LinkedList<WaitingBorrower>()
    private var statistics: PoolStatistics
    private var isShutdown: Bool = false
    private var mutex: Mutex
    private var condition: ConditionVariable
    
    public init(config: DatabaseConfig, poolConfig: ConnectionPoolConfig, factory: ConnectionFactory, logger: Logger) {
        self.config = config
        self.poolConfig = poolConfig
        self.factory = factory
        self.logger = logger
        self.mutex = Mutex()
        self.condition = ConditionVariable()
        
        // Initialize pool with minimum connections
        initializePool()
    }
    
    /// Borrow a connection from the pool
    public func borrow(): IDatabaseConnection throws UMIError {
        mutex.lock()
        
        try {
            if (isShutdown) {
                throw DatabaseConnectionError(
                    databaseType: config.type.getName(),
                    host: config.host,
                    port: config.port,
                    message: "Connection pool is shutdown",
                    suggestion: "Create a new pool instance"
                )
            }
            
            let startTime = DateTime.now()
            statistics.totalBorrowAttempts += 1
            
            // Try to get idle connection first
            if (idleConnections.size > 0) {
                let pooledConnection = idleConnections.removeFirst()
                return useConnection(connection: pooledConnection, startTime: startTime)
            }
            
            // Can we create a new connection?
            if (connections.size < poolConfig.maxSize) {
                let newConnection = createNewConnection()
                return useConnection(connection: newConnection, startTime: startTime)
            }
            
            // Pool is full, need to wait
            return waitForAvailableConnection(startTime: startTime)
            
        } finally {
            mutex.unlock()
        }
    }
    
    /// Return a connection to the pool
    public func `return`(connection: IDatabaseConnection): Unit {
        mutex.lock()
        
        try {
            let pooledConnection = findPooledConnection(connection: connection)
            if (pooledConnection == None) {
                logger.warn("Attempted to return connection not from this pool")
                return
            }
            
            let pooledConn = pooledConnection!
            
            // Move from active to idle
            activeConnections.remove(pooledConn)
            
            // Validate connection before returning to pool
            if (validateOnReturn && !validateConnection(connection: pooledConn.connection)) {
                // Connection is broken, remove it
                removeConnection(pooledConn: pooledConn)
                return
            }
            
            idleConnections.append(pooledConn)
            pooledConn.lastUsed = DateTime.now()
            statistics.totalReturned += 1
            
            // Notify one waiting borrower
            if (waitingQueue.size > 0) {
                let borrower = waitingQueue.removeFirst()
                borrower.condition.signal()
            }
            
        } finally {
            mutex.unlock()
        }
    }
    
    /// Close all connections and shutdown pool
    public func shutdown(): Unit throws UMIError {
        mutex.lock()
        
        try {
            isShutdown = true
            
            // Close all connections
            for (pooledConn in connections) {
                try {
                    pooledConn.connection.close()
                } catch (e: UMIError) {
                    logger.error("Failed to close connection during shutdown: ${e.message}", error: e)
                }
            }
            
            connections.clear()
            idleConnections.clear()
            activeConnections.clear()
            
            // Wake up all waiting threads
            for (borrower in waitingQueue) {
                borrower.condition.signal()
            }
            
            logger.info("Connection pool shutdown completed")
            
        } finally {
            mutex.unlock()
        }
    }
    
    /// Get current pool statistics
    public func getStatistics(): PoolStatistics {
        mutex.lock()
        let stats = statistics
        mutex.unlock()
        return stats
    }
    
    /// Force validation of all idle connections
    public func validateIdleConnections(): Unit throws UMIError {
        mutex.lock()
        
        try {
            let iterator = idleConnections.iterator()
            let toValidate = Array<PooledConnection>()
            
            while (iterator.hasNext()) {
                toValidate.append(iterator.next())
            }
            
            for (pooledConn in toValidate) {
                if (!validateConnection(connection: pooledConn.connection)) {
                    removeConnection(pooledConn: pooledConn)
                    logger.warn("Removed invalid connection from pool: ${pooledConn.id}")
                }
            }
            
        } finally {
            mutex.unlock()
        }
    }
    
    // Private methods
    
    private func initializePool(): Unit {
        try {
            for (_ in 0..poolConfig.minSize) {
                if (connections.size < poolConfig.maxSize) {
                    let newConnection = createNewConnection()
                    idleConnections.append(newConnection)
                }
            }
        } catch (e: UMIError) {
            logger.error("Failed to initialize connection pool: ${e.message}", error: e)
        }
    }
    
    private func createNewConnection(): PooledConnection {
        let connection = factory.createConnection(config: config)
        let pooledConnection = PooledConnection(
            id: generateConnectionId(),
            connection: connection,
            created: DateTime.now(),
            lastUsed: DateTime.now(),
            isIdle: true
        )
        
        connections.append(pooledConnection)
        statistics.totalCreated += 1
        statistics.currentIdle += 1
        
        return pooledConnection
    }
    
    private func useConnection(connection: PooledConnection, startTime: DateTime): IDatabaseConnection throws UMIError {
        let waitTime = DateTime.now().difference(from: startTime)
        statistics.totalWaitTime += waitTime
        statistics.totalBorrowed += 1
        statistics.currentIdle -= 1
        statistics.currentActive += 1
        
        if (statistics.currentActive > statistics.maxActive) {
            statistics.maxActive = statistics.currentActive
        }
        
        idleConnections.remove(connection)
        activeConnections.add(connection)
        connection.lastUsed = DateTime.now()
        connection.isIdle = false
        
        // Test connection if required
        if (poolConfig.testOnBorrow) {
            if (!testConnection(connection: connection.connection)) {
                removeConnection(pooledConn: connection)
                throw DatabaseConnectionError(
                    databaseType: config.type.getName(),
                    host: config.host,
                    port: config.port,
                    message: "Connection validation failed",
                    suggestion: "Check database connectivity and configuration"
                )
            }
        }
        
        return connection.connection
    }
    
    private func waitForAvailableConnection(startTime: DateTime): IDatabaseConnection throws UMIError {
        let borrower = WaitingBorrower(
            condition: ConditionVariable(),
            timestamp: startTime
        )
        
        waitingQueue.append(borrower)
        
        // Wait for available connection or timeout
        let elapsed = Duration.milliseconds(0)
        let maxWaitTime = poolConfig.timeout
        
        while (elapsed < maxWaitTime && !isShutdown) {
            let waitResult = borrower.condition.waitFor(timeout: maxWaitTime - elapsed)
            if (waitResult) {
                // Check if we got a connection
                for (pooledConn in idleConnections) {
                    if (pooledConn.lastUsed.isAfter(startTime)) {
                        return useConnection(connection: pooledConn, startTime: startTime)
                    }
                }
            }
            elapsed = DateTime.now().difference(from: startTime)
        }
        
        waitingQueue.remove(borrower)
        
        if (isShutdown) {
            throw DatabaseConnectionError(
                databaseType: config.type.getName(),
                host: config.host,
                port: config.port,
                message: "Pool shutdown while waiting for connection",
                suggestion: "Create new pool or wait for restart"
            )
        }
        
        statistics.totalTimeouts += 1
        throw DatabaseConnectionError(
            databaseType: config.type.getName(),
            host: config.host,
            port: config.port,
            message: "Connection pool timeout after ${elapsed.toMilliseconds()}ms",
            suggestion: "Increase pool size or timeout"
        )
    }
    
    private func findPooledConnection(connection: IDatabaseConnection): PooledConnection? {
        for (pooledConn in connections) {
            if (pooledConn.connection === connection) {
                return pooledConn
            }
        }
        return None
    }
    
    private func removeConnection(pooledConn: PooledConnection): Unit {
        connections.remove(pooledConn)
        idleConnections.remove(pooledConn)
        activeConnections.remove(pooledConn)
        
        if (pooledConn.isIdle) {
            statistics.currentIdle -= 1
        } else {
            statistics.currentActive -= 1
        }
        
        try {
            pooledConn.connection.close()
        } catch (e: UMIError) {
            logger.error("Failed to close connection: ${e.message}", error: e)
        }
    }
    
    private func validateConnection(connection: IDatabaseConnection): Bool {
        try {
            if (poolConfig.validationQuery != None) {
                return connection.isOpen()
            } else {
                let result = connection.execute(query: poolConfig.validationQuery!)
                return result.getAffectedRows() >= 0
            }
        } catch (_) {
            return false
        }
    }
    
    private func testConnection(connection: IDatabaseConnection): Bool {
        try {
            if (poolConfig.validationQuery != None) {
                let result = connection.execute(query: poolConfig.validationQuery!)
                return result.getAffectedRows() >= 0
            } else {
                return connection.isOpen()
            }
        } catch (_) {
            return false
        }
    }
    
    private func generateConnectionId(): String {
        return "conn-${DateTime.now().toUnixTime()}-${Random.nextInt(upperBound: 9999)}"
    }
    
    private func validateOnReturn(): Bool {
        return poolConfig.testWhileIdle
    }
}

/// Pooled Connection
/// Wrapper for database connection in pool
public class PooledConnection {
    public let id: String
    public let connection: IDatabaseConnection
    public let created: DateTime
    public var lastUsed: DateTime
    public var isIdle: Bool
    
    public init(id: String, connection: IDatabaseConnection, created: DateTime, lastUsed: DateTime, isIdle: Bool = true) {
        self.id = id
        self.connection = connection
        self.created = created
        self.lastUsed = lastUsed
        self.isIdle = isIdle
    }
    
    /// Get connection age
    public func getAge(): Duration {
        return DateTime.now().difference(from: created)
    }
    
    /// Get idle time
    public func getIdleTime(): Duration {
        if (isIdle) {
            return DateTime.now().difference(from: lastUsed)
        } else {
            return Duration.milliseconds(0)
        }
    }
}

/// Waiting Borrower
/// Represents a thread waiting for a connection
public class WaitingBorrower {
    public let condition: ConditionVariable
    public let timestamp: DateTime
    
    public init(condition: ConditionVariable, timestamp: DateTime) {
        self.condition = condition
        self.timestamp = timestamp
    }
    
    /// Get wait time so far
    public func getWaitTime(): Duration {
        return DateTime.now().difference(from: timestamp)
    }
}

/// Connection Factory Interface
/// Creates database connections
public interface ConnectionFactory {
    func createConnection(config: DatabaseConfig): IDatabaseConnection throws UMIError
}

/// Default Connection Factory
/// Default implementation using database adapter
public class DefaultConnectionFactory : ConnectionFactory {
    private let adapter: IDatabaseAdapter
    
    public init(adapter: IDatabaseAdapter) {
        self.adapter = adapter
    }
    
    public func createConnection(config: DatabaseConfig): IDatabaseConnection throws UMIError {
        return adapter.createConnection(config: config)
    }
}
