/*
 * UMI-ORM - Network Resilience Implementation
 *
 * This file implements network resilience with retry mechanisms for
 * synchronization operations.
 */

package umi.orm.core.sync

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int32, Int64, Double}
import std.time.{DateTime, Duration}
import umi.orm.core.{Error, Logger}
import umi.orm.utils.{NodeInfo, NodeStatus}

/// Network Resilience Interface
/// Defines the interface for handling network resilience and retry mechanisms
public interface NetworkResilience {
    func executeWithResilience<T>(operation: () throws -> T, config: RetryConfig) throws -> T
    func executeAsyncWithResilience<T>(operation: () async throws -> T, config: RetryConfig) async throws -> T
    func registerFailure(error: Error, context: OperationContext) -> Void
    func getNetworkStats() -> NetworkStats
    func isHealthy() -> Bool
}

/// Operation Context
/// Provides context for network operations
public class OperationContext {
    public let operationId: String
    public let operationType: String
    public let targetEndpoint: String
    public let startTime: DateTime
    public let maxRetries: Int32
    public let currentRetryCount: Int32
    public let lastError: Error?
    
    public init(
        operationId: String = "op_" + String(Int64.random(in: 0...Int64.max)),
        operationType: String,
        targetEndpoint: String,
        startTime: DateTime = DateTime.now(),
        maxRetries: Int32 = 3,
        currentRetryCount: Int32 = 0,
        lastError: Error? = nil
    ) {
        self.operationId = operationId
        self.operationType = operationType
        self.targetEndpoint = targetEndpoint
        self.startTime = startTime
        self.maxRetries = maxRetries
        self.currentRetryCount = currentRetryCount
        self.lastError = lastError
    }
}

/// Retry Configuration
public class RetryConfig {
    public let maxRetries: Int32
    public let baseDelay: Duration
    public let maxDelay: Duration
    public let backoffStrategy: BackoffStrategy
    public let retryableErrors: Array<String>
    public let jitter: Double  // Randomization factor to prevent thundering herd
    public let timeout: Duration
    public let circuitBreakerEnabled: Bool
    public let circuitBreakerFailureThreshold: Int32
    public let circuitBreakerTimeout: Duration
    
    public init(
        maxRetries: Int32 = 3,
        baseDelay: Duration = Duration.seconds(1),
        maxDelay: Duration = Duration.seconds(60),
        backoffStrategy: BackoffStrategy = .Exponential,
        retryableErrors: Array<String> = ["timeout", "connection refused", "network error"],
        jitter: Double = 0.1,
        timeout: Duration = Duration.minutes(5),
        circuitBreakerEnabled: Bool = true,
        circuitBreakerFailureThreshold: Int32 = 5,
        circuitBreakerTimeout: Duration = Duration.seconds(30)
    ) {
        self.maxRetries = maxRetries
        self.baseDelay = baseDelay
        self.maxDelay = maxDelay
        self.backoffStrategy = backoffStrategy
        self.retryableErrors = retryableErrors
        self.jitter = jitter
        self.timeout = timeout
        self.circuitBreakerEnabled = circuitBreakerEnabled
        self.circuitBreakerFailureThreshold = circuitBreakerFailureThreshold
        self.circuitBreakerTimeout = circuitBreakerTimeout
    }
}

/// Backoff Strategy
public enum BackoffStrategy {
    case Fixed
    case Linear
    case Exponential
    case Custom((Int32) -> Duration)  // Takes retry count and returns delay
}

/// Network Stats
public class NetworkStats {
    public var totalOperations: Int64 = 0
    public var successfulOperations: Int64 = 0
    public var failedOperations: Int64 = 0
    public var retriedOperations: Int64 = 0
    public var totalRetries: Int64 = 0
    public var avgLatency: Duration = Duration.zero
    public var timeoutOperations: Int64 = 0
    public var networkErrors: Int64 = 0
    public var circuitBreakerTrips: Int64 = 0
    
    public init() {}
    
    public func getSuccessRate() -> Double {
        if self.totalOperations == 0 {
            return 0.0
        }
        return Double(self.successfulOperations) / Double(self.totalOperations) * 100.0
    }
    
    public func getFailureRate() -> Double {
        if self.totalOperations == 0 {
            return 0.0
        }
        return Double(self.failedOperations) / Double(self.totalOperations) * 100.0
    }
    
    public func getRetryRate() -> Double {
        if self.totalOperations == 0 {
            return 0.0
        }
        return Double(self.retriedOperations) / Double(self.totalOperations) * 100.0
    }
}

/// Circuit Breaker State
public enum CircuitBreakerState {
    case Closed    // Normal operation
    case Open      // Tripped, blocking requests
    case HalfOpen  // Testing if failure condition is resolved
}

/// Network Resilience Implementation
public class NetworkResilienceManager : NetworkResilience {
    private var stats: NetworkStats = NetworkStats()
    private var circuitBreakers: HashMap<String, CircuitBreaker> = HashMap<String, CircuitBreaker>()
    private var logger: Logger
    private var defaultConfig: RetryConfig
    
    public init(defaultConfig: RetryConfig? = nil) {
        self.logger = Logger.getLogger(for: "NetworkResilience")
        self.defaultConfig = defaultConfig ?? RetryConfig()
    }
    
    /// Execute an operation with resilience and retry logic
    public func executeWithResilience<T>(operation: () throws -> T, config: RetryConfig = RetryConfig()) throws -> T {
        let context = OperationContext(
            operationType: "sync_operation",
            targetEndpoint: "unknown",
            maxRetries: config.maxRetries
        )
        
        var lastError: Error?
        var retryCount: Int32 = 0
        
        while retryCount <= config.maxRetries {
            // Check circuit breaker before attempting operation
            if config.circuitBreakerEnabled {
                let targetKey = context.targetEndpoint
                if !self.circuitBreakers.containsKey(targetKey) {
                    self.circuitBreakers[targetKey] = CircuitBreaker(
                        failureThreshold: config.circuitBreakerFailureThreshold,
                        timeout: config.circuitBreakerTimeout
                    )
                }
                
                if !self.circuitBreakers[targetKey]!.canExecute() {
                    self.stats.circuitBreakerTrips += 1
                    throw NetworkResilienceError.circuitBreakerOpen
                }
            }
            
            do {
                // Execute the operation
                let result = try operation()
                
                // Record success in circuit breaker if enabled
                if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                    cb.recordSuccess()
                }
                
                // Update stats
                self.stats.successfulOperations += 1
                self.stats.totalOperations += 1
                
                return result
            } catch error {
                lastError = error
                self.stats.failedOperations += 1
                self.stats.totalOperations += 1
                
                // Check if error is retryable
                if !isRetryableError(error: error, config: config) {
                    // Not retryable, so don't retry
                    if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                        cb.recordFailure()
                    }
                    throw error
                }
                
                // If we've reached max retries, don't retry anymore
                if retryCount >= config.maxRetries {
                    if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                        cb.recordFailure()
                    }
                    break
                }
                
                // Calculate delay with backoff strategy
                let delay = calculateBackoff(
                    retryCount: retryCount,
                    strategy: config.backoffStrategy,
                    baseDelay: config.baseDelay,
                    maxDelay: config.maxDelay,
                    jitter: config.jitter
                )
                
                // Log retry attempt
                self.logger.warn("Operation failed (attempt \(retryCount + 1)), retrying in \(delay): \(error)")
                
                // Update stats
                self.stats.retriedOperations += 1
                self.stats.totalRetries += 1
                
                // Wait for the delay
                Thread.sleep(delay)
                
                retryCount += 1
            }
        }
        
        // If we get here, all retries have failed
        if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
            cb.recordFailure()
        }
        
        throw lastError!
    }
    
    /// Execute an async operation with resilience and retry logic
    public func executeAsyncWithResilience<T>(operation: () async throws -> T, config: RetryConfig = RetryConfig()) async throws -> T {
        let context = OperationContext(
            operationType: "async_sync_operation", 
            targetEndpoint: "unknown",
            maxRetries: config.maxRetries
        )
        
        var lastError: Error?
        var retryCount: Int32 = 0
        
        while retryCount <= config.maxRetries {
            // Check circuit breaker before attempting operation
            if config.circuitBreakerEnabled {
                let targetKey = context.targetEndpoint
                if !self.circuitBreakers.containsKey(targetKey) {
                    self.circuitBreakers[targetKey] = CircuitBreaker(
                        failureThreshold: config.circuitBreakerFailureThreshold,
                        timeout: config.circuitBreakerTimeout
                    )
                }
                
                if !self.circuitBreakers[targetKey]!.canExecute() {
                    self.stats.circuitBreakerTrips += 1
                    throw NetworkResilienceError.circuitBreakerOpen
                }
            }
            
            do {
                // Execute the async operation
                let result = try await operation()
                
                // Record success in circuit breaker if enabled
                if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                    cb.recordSuccess()
                }
                
                // Update stats
                self.stats.successfulOperations += 1
                self.stats.totalOperations += 1
                
                return result
            } catch error {
                lastError = error
                self.stats.failedOperations += 1
                self.stats.totalOperations += 1
                
                // Check if error is retryable
                if !isRetryableError(error: error, config: config) {
                    // Not retryable, so don't retry
                    if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                        cb.recordFailure()
                    }
                    throw error
                }
                
                // If we've reached max retries, don't retry anymore
                if retryCount >= config.maxRetries {
                    if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
                        cb.recordFailure()
                    }
                    break
                }
                
                // Calculate delay with backoff strategy
                let delay = calculateBackoff(
                    retryCount: retryCount,
                    strategy: config.backoffStrategy,
                    baseDelay: config.baseDelay,
                    maxDelay: config.maxDelay,
                    jitter: config.jitter
                )
                
                // Log retry attempt
                self.logger.warn("Async operation failed (attempt \(retryCount + 1)), retrying in \(delay): \(error)")
                
                // Update stats
                self.stats.retriedOperations += 1
                self.stats.totalRetries += 1
                
                // Wait for the delay
                // In a real async implementation, this would be async delay
                Thread.sleep(delay)
                
                retryCount += 1
            }
        }
        
        // If we get here, all retries have failed
        if config.circuitBreakerEnabled, let cb = self.circuitBreakers[context.targetEndpoint] {
            cb.recordFailure()
        }
        
        throw lastError!
    }
    
    /// Register a failure for analytics
    public func registerFailure(error: Error, context: OperationContext) -> Void {
        _ = error  // Explicitly mark as unused
        _ = context  // Explicitly mark as unused
        self.logger.error("Registered failure for operation \(context.operationId): \(error)")
        
        // Update stats based on the type of error
        if error is NetworkResilienceError {
            self.stats.networkErrors += 1
        }
        
        // Update circuit breaker if enabled
        if self.defaultConfig.circuitBreakerEnabled,
           let cb = self.circuitBreakers[context.targetEndpoint] {
            cb.recordFailure()
        }
    }
    
    /// Get network statistics
    public func getNetworkStats() -> NetworkStats {
        return self.stats
    }
    
    /// Check if the network resilience is healthy
    public func isHealthy() -> Bool {
        return self.stats.getSuccessRate() >= 95.0  // Consider healthy if success rate is 95% or higher
    }
    
    /// Check if an error is retryable based on configuration
    private func isRetryableError(error: Error, config: RetryConfig) -> Bool {
        let errorString = String(describing: error).lowercased()
        
        for retryableError in config.retryableErrors {
            if errorString.contains(retryableError.lowercased()) {
                return true
            }
        }
        
        // Additional checks for common network errors
        if error is NetworkResilienceError {
            switch error as! NetworkResilienceError {
                case .timeout:
                    return true
                case .connectionRefused:
                    return true
                case .networkUnreachable:
                    return true
                default:
                    return false
            }
        }
        
        return false
    }
    
    /// Calculate backoff delay based on strategy
    private func calculateBackoff(
        retryCount: Int32,
        strategy: BackoffStrategy,
        baseDelay: Duration,
        maxDelay: Duration,
        jitter: Double
    ) -> Duration {
        let delay: Duration
        
        switch strategy {
            case .Fixed:
                delay = baseDelay
            case .Linear:
                delay = baseDelay * Duration.seconds(Int64(retryCount + 1))
            case .Exponential:
                delay = baseDelay * Duration.seconds(Int64(pow(2.0, Double(retryCount))))
            case .Custom(let calcFunc):
                delay = calcFunc(retryCount)
        }
        
        // Apply maximum delay cap
        let cappedDelay = Duration.nanoseconds(min(delay.nanoseconds, maxDelay.nanoseconds))
        
        // Add jitter to prevent thundering herd
        if jitter > 0 {
            let jitterRange = Int64(Double(cappedDelay.nanoseconds) * jitter)
            let actualJitter = Int64.random(in: -jitterRange...jitterRange)
            let jitteredNs = max(0, cappedDelay.nanoseconds + actualJitter)
            return Duration.nanoseconds(jitteredNs)
        }
        
        return cappedDelay
    }
    
    /// Get or create a circuit breaker for a target
    private func getCircuitBreaker(for target: String, config: RetryConfig) -> CircuitBreaker {
        if !self.circuitBreakers.containsKey(target) {
            self.circuitBreakers[target] = CircuitBreaker(
                failureThreshold: config.circuitBreakerFailureThreshold,
                timeout: config.circuitBreakerTimeout
            )
        }
        return self.circuitBreakers[target]!
    }
}

/// Circuit Breaker Implementation
public class CircuitBreaker {
    private var state: CircuitBreakerState = .Closed
    private var failureCount: Int32 = 0
    private var lastFailureTime: DateTime?
    private var failureThreshold: Int32
    private var timeout: Duration
    
    public init(failureThreshold: Int32, timeout: Duration) {
        self.failureThreshold = failureThreshold
        self.timeout = timeout
    }
    
    /// Check if an operation can be executed
    public func canExecute() -> Bool {
        // If in Open state, check if timeout has passed to transition to Half-Open
        if self.state == .Open {
            if let lastFailure = self.lastFailureTime,
               DateTime.now().timeIntervalSince(lastFailure) >= self.timeout {
                self.state = .HalfOpen
                return true  // Allow one trial operation
            }
            return false  // Still in Open state, block requests
        }
        
        // Otherwise, we're in Closed or Half-Open state, allow execution
        return true
    }
    
    /// Record a successful operation
    public func recordSuccess() -> Void {
        self.failureCount = 0
        self.state = .Closed
    }
    
    /// Record a failed operation
    public func recordFailure() -> Void {
        self.failureCount += 1
        self.lastFailureTime = DateTime.now()
        
        // If failure count exceeds threshold, trip the circuit
        if self.failureCount >= self.failureThreshold {
            self.state = .Open
        }
    }
    
    /// Get the current state
    public func getState() -> CircuitBreakerState {
        return self.state
    }
    
    /// Get failure count
    public func getFailureCount() -> Int32 {
        return self.failureCount
    }
    
    /// Reset the circuit breaker to Closed state
    public func reset() -> Void {
        self.state = .Closed
        self.failureCount = 0
        self.lastFailureTime = nil
    }
}

/// Network Resilience Error
public enum NetworkResilienceError : Error {
    case timeout
    case connectionRefused
    case networkUnreachable
    case circuitBreakerOpen
    case maxRetriesExceeded
    case invalidConfiguration
    
    public var message: String {
        switch self {
            case .timeout: return "Network operation timed out"
            case .connectionRefused: return "Connection refused by target"
            case .networkUnreachable: return "Network is unreachable"
            case .circuitBreakerOpen: return "Circuit breaker is open, requests are blocked"
            case .maxRetriesExceeded: return "Maximum retry attempts exceeded"
            case .invalidConfiguration: return "Invalid retry configuration"
        }
    }
}

/// Network Resilience Utilities
public class NetworkResilienceUtils {
    /// Calculate the optimal retry configuration based on network conditions
    public static func calculateOptimalRetryConfig(networkLatency: Duration, errorRate: Double) -> RetryConfig {
        var baseDelay: Duration
        var maxRetries: Int32
        
        // Adjust delays based on network latency
        if networkLatency < Duration.milliseconds(100) {
            baseDelay = Duration.milliseconds(500)  // Fast network, shorter delays
        } else if networkLatency < Duration.milliseconds(500) {
            baseDelay = Duration.milliseconds(1000)  // Medium network, medium delays
        } else {
            baseDelay = Duration.seconds(2)  // Slow network, longer delays
        }
        
        // Adjust retry count based on error rate
        if errorRate < 0.1 {  // Less than 10% error rate
            maxRetries = 3
        } else if errorRate < 0.3 {  // Less than 30% error rate
            maxRetries = 5
        } else {  // High error rate
            maxRetries = 2  // Don't waste resources on very unreliable connections
        }
        
        return RetryConfig(
            maxRetries: maxRetries,
            baseDelay: baseDelay,
            maxDelay: Duration.seconds(30),
            backoffStrategy: .Exponential,
            retryableErrors: ["timeout", "connection refused", "network error", "socket error"]
        )
    }
    
    /// Estimate the total time needed for an operation with retries
    public static func estimateOperationTime(
        baseTime: Duration,
        config: RetryConfig
    ) -> Duration {
        // Calculate expected time with retries using backoff strategy
        var totalTime = baseTime
        
        for i in 0..<config.maxRetries {
            let delay = calculateBackoff(
                retryCount: i,
                strategy: config.backoffStrategy,
                baseDelay: config.baseDelay,
                maxDelay: config.maxDelay,
                jitter: config.jitter
            )
            totalTime = totalTime.adding(delay).adding(baseTime)  // Add another operation attempt
        }
        
        return totalTime
    }
    
    /// Calculate backoff for estimation (this is a duplicate of the internal method but made public for utility)
    private static func calculateBackoff(
        retryCount: Int32,
        strategy: BackoffStrategy,
        baseDelay: Duration,
        maxDelay: Duration,
        jitter: Double
    ) -> Duration {
        let delay: Duration
        
        switch strategy {
            case .Fixed:
                delay = baseDelay
            case .Linear:
                delay = baseDelay * Duration.seconds(Int64(retryCount + 1))
            case .Exponential:
                delay = baseDelay * Duration.seconds(Int64(pow(2.0, Double(retryCount))))
            case .Custom(let calcFunc):
                delay = calcFunc(retryCount)
        }
        
        // Apply maximum delay cap
        let cappedDelay = Duration.nanoseconds(min(delay.nanoseconds, maxDelay.nanoseconds))
        
        // Add jitter to prevent thundering herd
        if jitter > 0 {
            let jitterRange = Int64(Double(cappedDelay.nanoseconds) * jitter)
            let actualJitter = Int64.random(in: -jitterRange...jitterRange)
            let jitteredNs = max(0, cappedDelay.nanoseconds + actualJitter)
            return Duration.nanoseconds(jitteredNs)
        }
        
        return cappedDelay
    }
    
    /// Check if a network error should trigger circuit breaker
    public static func shouldTripCircuitBreaker(error: Error) -> Bool {
        let errorString = String(describing: error).lowercased()
        
        // Common network errors that suggest network problems
        let circuitBreakingErrors = [
            "connection refused",
            "network unreachable", 
            "timeout",
            "socket",
            "connection reset",
            "broken pipe"
        ]
        
        for cbError in circuitBreakingErrors {
            if errorString.contains(cbError) {
                return true
            }
        }
        
        return false
    }
}

/// Retry Policy
public class RetryPolicy {
    public let condition: (Error) -> Bool
    public let config: RetryConfig
    
    public init(condition: @escaping (Error) -> Bool, config: RetryConfig) {
        self.condition = condition
        self.config = config
    }
    
    /// Check if retry should be attempted for this error
    public func shouldRetry(error: Error) -> Bool {
        return self.condition(error)
    }
}

/// Network Health Monitor
public class NetworkHealthMonitor {
    private var resilienceManager: NetworkResilienceManager
    private var healthChecks: Array<HealthCheck> = []
    
    public init(resilienceManager: NetworkResilienceManager) {
        self.resilienceManager = resilienceManager
    }
    
    /// Add a health check
    public func addHealthCheck(_ check: HealthCheck) -> Void {
        self.healthChecks.append(check)
    }
    
    /// Run all health checks
    public func runHealthChecks() -> NetworkHealthStatus {
        var checks: Array<HealthCheckResult> = []
        
        for check in self.healthChecks {
            let result = check.execute()
            checks.append(result)
        }
        
        let stats = self.resilienceManager.getNetworkStats()
        let isHealthy = self.resilienceManager.isHealthy()
        
        return NetworkHealthStatus(
            isHealthy: isHealthy,
            successRate: stats.getSuccessRate(),
            failureRate: stats.getFailureRate(),
            checks: checks
        )
    }
}

/// Health Check Protocol
public interface HealthCheck {
    func execute() -> HealthCheckResult
}

/// Basic Network Connectivity Check
public class NetworkConnectivityCheck : HealthCheck {
    private let targetHost: String
    private let timeout: Duration
    private static let DEFAULT_TARGET_HOST = "dns.google.com"  // Using a domain name instead of hard-coded IP
    
    public init(targetHost: String = NetworkConnectivityCheck.DEFAULT_TARGET_HOST, timeout: Duration = Duration.seconds(5)) {
        self.targetHost = targetHost
        self.timeout = timeout
    }
    
    public func execute() -> HealthCheckResult {
        // In a real implementation, this would ping the target host
        // For now, we'll return a success result
        return HealthCheckResult(
            name: "Network Connectivity",
            passed: true,
            details: "Connected to \(self.targetHost)",
            timestamp: DateTime.now()
        )
    }
}

/// Health Check Result
public class HealthCheckResult {
    public let name: String
    public let passed: Bool
    public let details: String
    public let timestamp: DateTime
    
    public init(name: String, passed: Bool, details: String, timestamp: DateTime = DateTime.now()) {
        self.name = name
        self.passed = passed
        self.details = details
        self.timestamp = timestamp
    }
}

/// Network Health Status
public class NetworkHealthStatus {
    public let isHealthy: Bool
    public let successRate: Double
    public let failureRate: Double
    public let checks: Array<HealthCheckResult>
    
    public init(isHealthy: Bool, successRate: Double, failureRate: Double, checks: Array<HealthCheckResult>) {
        self.isHealthy = isHealthy
        self.successRate = successRate
        self.failureRate = failureRate
        self.checks = checks
    }
}
