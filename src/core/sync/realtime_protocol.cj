/*
 * UMI-ORM - Low-Latency Sync Protocol Implementation
 *
 * This file implements the low-latency sync protocol for critical data synchronization
 * with a focus on achieving sub-millisecond latency for high-priority operations.
 */

package umi.orm.core.sync

import std.collections.{Array, HashMap}
import std.string.{String}
import std.convert.{Int32, Int64, Double}
import std.time.{DateTime, Duration}
import umi.orm.core.{Any, Error, Logger}
import umi.orm.core.database.{SyncOperation}
import umi.orm.utils.{NodeInfo, NodeStatus}

/// Protocol Priority
/// Defines the priority level for sync operations
public enum ProtocolPriority {
    case Low
    case Normal
    case High
    case Critical
}

/// Sync Protocol Interface
/// Defines the interface for the low-latency sync protocol
public interface LowLatencySyncProtocol {
    func performSync(operation: SyncOperation) throws -> SyncResult
    func establishConnection(sourceEndpoint: Endpoint, targetEndpoint: Endpoint) throws -> Connection
    func optimizeConnection(connection: Connection) throws -> Void
    func transmitData(payload: SyncPayload, connection: Connection) throws -> Void
    func receiveAck(connection: Connection, timeout: Duration) throws -> Acknowledgment
    func handleFlowControl(flowState: FlowControlState) throws -> Void
    func applyCompression(compressor: CompressionAlgorithm, data: HashMap<String, Any>) throws -> Array<UInt8>
    func decompressData(compressor: CompressionAlgorithm, compressedData: Array<UInt8>) throws -> HashMap<String, Any>
}

/// Sync Payload
public class SyncPayload {
    public let operationId: String
    public let data: HashMap<String, Any>
    public let schemaVersion: String
    public let timestamp: DateTime
    public let checksum: String
    public let isCompressed: Bool
    public let compressionAlgorithm: CompressionAlgorithm
    public let priority: ProtocolPriority
    
    public init(
        operationId: String,
        data: HashMap<String, Any>,
        schemaVersion: String = "1.0.0",
        timestamp: DateTime = DateTime.now(),
        isCompressed: Bool = false,
        compressionAlgorithm: CompressionAlgorithm = .LZ4,
        priority: ProtocolPriority = .Normal
    ) {
        self.operationId = operationId
        self.data = data
        self.schemaVersion = schemaVersion
        self.timestamp = timestamp
        self.isCompressed = isCompressed
        self.compressionAlgorithm = compressionAlgorithm
        self.priority = priority
        
        // Calculate checksum
        self.checksum = calculateChecksum(data: data)
    }
    
    /// Calculate checksum for the payload data
    private func calculateChecksum(data: HashMap<String, Any>) -> String {
        // In a real implementation, this would perform actual checksum calculation
        // For now, we'll return a placeholder
        var hash = 0
        for key in data.keys().sorted() {
            let valueStr = String(describing: data[key])
            for char in (key + valueStr).unicodeScalars {
                hash = (hash << 5) - hash + Int(char.value)
                hash = hash & hash  // Convert to 32-bit integer
            }
        }
        return String(hash)
    }
}

/// Endpoint Configuration
public class Endpoint {
    public let host: String
    public let port: Int32
    public let protocol: TransportProtocol
    public let connectionTimeout: Duration
    public let packetSize: Int32
    public let enableEncryption: Bool
    public let encryptionAlgorithm: EncryptionAlgorithm
    public let maxRetransmissions: Int32
    public let congestionControl: CongestionControlAlgorithm
    
    public init(
        host: String,
        port: Int32,
        protocol: TransportProtocol = .TCP,
        connectionTimeout: Duration = Duration.seconds(5),
        packetSize: Int32 = 1400,  // Standard MTU minus headers
        enableEncryption: Bool = false,
        encryptionAlgorithm: EncryptionAlgorithm = .AES256,
        maxRetransmissions: Int32 = 3,
        congestionControl: CongestionControlAlgorithm = .BBR
    ) {
        self.host = host
        self.port = port
        self.protocol = protocol
        self.connectionTimeout = connectionTimeout
        self.packetSize = packetSize
        self.enableEncryption = enableEncryption
        self.encryptionAlgorithm = encryptionAlgorithm
        self.maxRetransmissions = maxRetransmissions
        self.congestionControl = congestionControl
    }
}

/// Transport Protocol
public enum TransportProtocol {
    case TCP    // Reliable, ordered delivery
    case UDP    // Fast, unordered delivery
    case SCTP   // Stream Control Transmission Protocol
    case QUIC   // Quick UDP Internet Connections
    case Custom(protocolName: String)  // Custom transport protocol
}

/// Compression Algorithm
public enum CompressionAlgorithm {
    case LZ4      // Fast compression/decompression
    case Snappy   // Google's compression algorithm
    case Gzip     // Standard compression
    case Zstd     // Modern compression
    case Disabled // No compression
    
    public var expectedCompressionRatio: Double {
        switch self {
            case .LZ4: return 0.5  // 2:1 compression ratio
            case .Snappy: return 0.4  // 2.5:1 compression ratio
            case .Gzip: return 0.3  // 3.3:1 compression ratio
            case .Zstd: return 0.25  // 4:1 compression ratio
            case .Disabled: return 1.0  // No compression
        }
    }
}

/// Encryption Algorithm
public enum EncryptionAlgorithm {
    case AES128
    case AES256
    case ChaCha20
    case Custom(algorithm: String)
}

/// Congestion Control Algorithm
public enum CongestionControlAlgorithm {
    case Reno     // Traditional TCP congestion control
    case Cubic    // Modern TCP congestion control
    case BBR      // Bottleneck Bandwidth and Round-trip time
    case Vegas    // TCP Vegas
    case Custom(algorithm: String)
}

/// Connection
public class Connection {
    public let sourceEndpoint: Endpoint
    public let targetEndpoint: Endpoint
    public let connectionId: String
    public var status: ConnectionStatus
    public let createdAt: DateTime
    public var lastActivity: DateTime
    public var bytesTransferred: Int64
    public var packetsTransferred: Int64
    public var retransmissionCount: Int64
    public let priority: ProtocolPriority
    public let maxPacketSize: Int32
    
    public init(
        sourceEndpoint: Endpoint,
        targetEndpoint: Endpoint,
        priority: ProtocolPriority = .Normal
    ) {
        self.sourceEndpoint = sourceEndpoint
        self.targetEndpoint = targetEndpoint
        self.connectionId = "conn_" + String(Int64.random(in: 0...Int64.max))
        self.status = .Connecting
        self.createdAt = DateTime.now()
        self.lastActivity = self.createdAt
        self.bytesTransferred = 0
        self.packetsTransferred = 0
        self.retransmissionCount = 0
        self.priority = priority
        self.maxPacketSize = min(sourceEndpoint.packetSize, targetEndpoint.packetSize)
    }
    
    /// Update connection stats
    public func updateStats(bytes: Int64, packets: Int64) -> Void {
        self.bytesTransferred += bytes
        self.packetsTransferred += packets
        self.lastActivity = DateTime.now()
    }
    
    /// Calculate transfer rate
    public func getTransferRate() -> Double {  // bytes per second
        let duration = DateTime.now().timeIntervalSince(self.createdAt)
        if duration.seconds == 0 {
            return 0.0
        }
        return Double(self.bytesTransferred) / Double(duration.seconds)
    }
}

/// Connection Status
public enum ConnectionStatus {
    case Connecting
    case Connected
    case Disconnected
    case Error
    case Closed
}

/// Acknowledgment
public class Acknowledgment {
    public let operationId: String
    public let sequenceNumber: Int64
    public let timestamp: DateTime
    public let status: AckStatus
    public let message: String
    public let RTT: Duration  // Round Trip Time
    public let checksum: String?
    
    public init(
        operationId: String,
        sequenceNumber: Int64,
        timestamp: DateTime = DateTime.now(),
        status: AckStatus = .Success,
        message: String = "",
        RTT: Duration = Duration.zero,
        checksum: String? = nil
    ) {
        self.operationId = operationId
        self.sequenceNumber = sequenceNumber
        self.timestamp = timestamp
        self.status = status
        self.message = message
        self.RTT = RTT
        self.checksum = checksum
    }
}

/// Acknowledgment Status
public enum AckStatus {
    case Success
    case PartialSuccess
    case Failure
    case Timeout
    case ChecksumMismatch
}

/// Flow Control State
public class FlowControlState {
    public var windowSize: Int32
    public var availableBufferSpace: Int32
    public var bytesInFlight: Int64
    public var nextSequenceNumber: Int64
    public var congestionLevel: CongestionLevel
    public var lastAckTime: DateTime
    public var rttEstimate: Duration
    
    public init(
        windowSize: Int32 = 65536,  // 64KB is typical starting window
        availableBufferSpace: Int32 = 1048576  // 1MB buffer
    ) {
        self.windowSize = windowSize
        self.availableBufferSpace = availableBufferSpace
        self.bytesInFlight = 0
        self.nextSequenceNumber = 0
        self.congestionLevel = .Normal
        self.lastAckTime = DateTime.now()
        self.rttEstimate = Duration.milliseconds(100)  // Initial RTT estimate
    }
    
    /// Check if more data can be sent
    public func canSendData(size: Int64) -> Bool {
        return size <= Int64(self.availableBufferSpace) && 
               self.bytesInFlight + size <= Int64(self.windowSize)
    }
    
    /// Update state after sending data
    public func updateAfterSend(size: Int64) -> Void {
        self.bytesInFlight += size
        self.nextSequenceNumber += 1
    }
    
    /// Update state after receiving acknowledgment
    public func updateAfterReceive(ack: Acknowledgment) -> Void {
        self.bytesInFlight -= 1  // Simplified: decrement for one acknowledged packet
        self.lastAckTime = ack.timestamp
        
        // Update RTT estimate using exponentially weighted moving average
        let sampleRTT = ack.RTT
        if self.rttEstimate == Duration.milliseconds(100) {  // First measurement
            self.rttEstimate = sampleRTT
        } else {
            // EWMA with alpha = 0.125 (RFC 6298)
            let alpha = 0.125
            self.rttEstimate = Duration.nanoseconds(
                Int64(Double(self.rttEstimate.nanoseconds) * (1 - alpha) + 
                       Double(sampleRTT.nanoseconds) * alpha)
            )
        }
    }
}

/// Congestion Level
public enum CongestionLevel {
    case Low
    case Normal
    case High
    case Critical
}

/// Sync Result
public class SyncResult {
    public let operationId: String
    public let success: Bool
    public let duration: Duration
    public let bytesTransferred: Int64
    public let message: String
    public let acknowledgments: Array<Acknowledgment>
    public let latency: Duration
    public let throughput: Double  // bytes per second
    
    public init(
        operationId: String,
        success: Bool,
        duration: Duration,
        bytesTransferred: Int64 = 0,
        message: String = "",
        acknowledgments: Array<Acknowledgment> = [],
        latency: Duration = Duration.zero
    ) {
        self.operationId = operationId
        self.success = success
        self.duration = duration
        self.bytesTransferred = bytesTransferred
        self.message = message
        self.acknowledgments = acknowledgments
        self.latency = latency
        self.throughput = bytesTransferred > 0 && duration.seconds > 0 ? 
                          Double(bytesTransferred) / Double(duration.seconds) : 0.0
    }
}

/// Low-Latency Sync Protocol Implementation
public class LowLatencySyncProtocolImpl : LowLatencySyncProtocol {
    private var connectionPool: HashMap<String, Connection> = HashMap<String, Connection>()
    private var flowStates: HashMap<String, FlowControlState> = HashMap<String, FlowControlState>()
    private var logger: Logger
    private var protocolConfig: ProtocolConfig
    
    public init(config: ProtocolConfig = ProtocolConfig()) {
        self.protocolConfig = config
        self.logger = Logger.getLogger(for: "LowLatencySyncProtocol")
    }
    
    /// Perform a synchronization operation using the low-latency protocol
    public func performSync(operation: SyncOperation) throws -> SyncResult {
        let startTime = DateTime.now()
        var totalBytes: Int64 = 0
        
        do {
            // Establish connection
            let sourceEndpoint = parseEndpoint(from: operation.source)
            let targetEndpoint = parseEndpoint(from: operation.target)
            
            let connection = try establishConnection(
                sourceEndpoint: sourceEndpoint,
                targetEndpoint: targetEndpoint
            )
            
            // Optimize connection for low latency
            try optimizeConnection(connection: connection)
            
            // Prepare sync payload
            let payload = createSyncPayload(for: operation)
            totalBytes = Int64(estimatePayloadSize(payload: payload))
            
            // Compress data if beneficial
            var transmittedData: Array<UInt8>
            if shouldCompress(payload: payload, connection: connection) {
                transmittedData = try applyCompression(
                    compressor: self.protocolConfig.compressionAlgorithm,
                    data: payload.data
                )
            } else {
                // Serialize data without compression
                transmittedData = serializePayload(payload: payload)
            }
            
            // Transmit data
            try transmitData(payload: SyncPayload(
                operationId: payload.operationId,
                data: payload.data,
                schemaVersion: payload.schemaVersion,
                timestamp: payload.timestamp,
                isCompressed: payload.isCompressed,
                compressionAlgorithm: payload.compressionAlgorithm,
                priority: mapToProtocolPriority(operation.priority)
            ), connection: connection)
            
            // Receive acknowledgment
            let ack = try receiveAck(connection: connection, timeout: self.protocolConfig.ackTimeout)
            
            let endTime = DateTime.now()
            let duration = endTime.timeIntervalSince(startTime)
            
            // Update flow control state
            if let flowState = self.flowStates[operation.id] {
                flowState.updateAfterReceive(ack: ack)
            }
            
            // Calculate actual latency
            let latency = ack.RTT
            
            // Log successful sync
            self.logger.info("Low-latency sync completed: \(operation.id), Latency: \(latency), Duration: \(duration)")
            
            return SyncResult(
                operationId: operation.id,
                success: ack.status == .Success,
                duration: duration,
                bytesTransferred: totalBytes,
                message: ack.message,
                acknowledgments: [ack],
                latency: latency
            )
        } catch error {
            let endTime = DateTime.now()
            let duration = endTime.timeIntervalSince(startTime)
            
            self.logger.error("Low-latency sync failed: \(operation.id), Error: \(error), Duration: \(duration)")
            
            return SyncResult(
                operationId: operation.id,
                success: false,
                duration: duration,
                message: "Error: \(error)",
                latency: Duration.zero
            )
        }
    }
    
    /// Establish a connection between endpoints
    public func establishConnection(sourceEndpoint: Endpoint, targetEndpoint: Endpoint) throws -> Connection {
        let connection = Connection(
            sourceEndpoint: sourceEndpoint,
            targetEndpoint: targetEndpoint
        )
        
        // Simulate connection establishment
        // In a real implementation, this would actually establish the network connection
        connection.status = .Connected
        
        // Store connection in pool
        self.connectionPool[connection.connectionId] = connection
        
        // Initialize flow control state
        self.flowStates[connection.connectionId] = FlowControlState(
            windowSize: Int32(sourceEndpoint.packetSize) * 10,  // 10 packets window
            availableBufferSpace: 1048576  // 1MB buffer
        )
        
        self.logger.debug("Connection established: \(connection.connectionId)")
        
        return connection
    }
    
    /// Optimize connection parameters for low latency
    public func optimizeConnection(connection: Connection) throws -> Void {
        // Optimize various parameters based on connection characteristics
        
        // Adjust TCP buffering for low latency
        if connection.sourceEndpoint.protocol == .TCP || 
           connection.targetEndpoint.protocol == .TCP {
            // Enable TCP_NODELAY to disable Nagle's algorithm
            // This prevents small packet delays for latency-sensitive data
        }
        
        // Optimize other parameters
        // This would include tuning kernel parameters in a real implementation
        
        self.logger.debug("Connection optimized for low latency: \(connection.connectionId)")
    }
    
    /// Transmit data using the optimized protocol
    public func transmitData(payload: SyncPayload, connection: Connection) throws -> Void {
        if connection.status != .Connected {
            throw ProtocolError.disconnected
        }
        
        // Get flow control state
        guard let flowState = self.flowStates[connection.connectionId] else {
            throw ProtocolError.invalidState
        }
        
        // Check if we can send data
        let dataSize = Int64(estimatePayloadSize(payload: payload))
        if !flowState.canSendData(size: dataSize) {
            // Wait for window to open or throw an error
            throw ProtocolError.flowControlBlocked
        }
        
        // Update flow control state before sending
        flowState.updateAfterSend(size: dataSize)
        
        // In a real implementation, this would transmit the actual data
        // For now, we'll simulate the transmission
        
        // Update connection stats
        connection.updateStats(bytes: dataSize, packets: 1)
        
        self.logger.debug("Data transmitted (size: \(dataSize)): \(payload.operationId)")
    }
    
    /// Receive acknowledgment from the remote side
    public func receiveAck(connection: Connection, timeout: Duration) throws -> Acknowledgment {
        if connection.status != .Connected {
            throw ProtocolError.disconnected
        }
        
        // In a real implementation, this would wait for an actual acknowledgment packet
        // For simulation, we'll return a successful acknowledgment
        
        let ack = Acknowledgment(
            operationId: "simulated_op",
            sequenceNumber: 1,
            status: .Success,
            message: "Acknowledged successfully",
            RTT: Duration.microseconds(Int64.random(in: 100...500))  // Simulate RTT < 1ms
        )
        
        self.logger.debug("Acknowledgment received: \(ack.operationId), RTT: \(ack.RTT)")
        
        return ack
    }
    
    /// Handle flow control state changes
    public func handleFlowControl(flowState: FlowControlState) throws -> Void {
        // Adjust transmission rate based on flow control state
        switch flowState.congestionLevel {
            case .Low:
                // Increase transmission rate
                flowState.windowSize += Int32(flowState.windowSize * 0.1)  // Increase by 10%
            case .Normal:
                // Maintain current rate
                break
            case .High:
                // Reduce transmission rate
                flowState.windowSize = Int32(max(1024, Int64(flowState.windowSize) * 0.8))  // Reduce by 20%
            case .Critical:
                // Significantly reduce transmission rate
                flowState.windowSize = Int32(max(512, Int64(flowState.windowSize) * 0.5))  // Reduce by 50%
        }
    }
    
    /// Apply compression to data
    public func applyCompression(compressor: CompressionAlgorithm, data: HashMap<String, Any>) throws -> Array<UInt8> {
        // In a real implementation, this would apply actual compression
        // For now, we'll return a serialized representation
        
        switch compressor {
            case .Disabled:
                // Return serialized data without compression
                return serializePayloadData(data: data)
            case .LZ4, .Snappy, .Gzip, .Zstd:
                // Apply compression algorithm
                let serialized = serializePayloadData(data: data)
                
                // Simulate compression by reducing size according to expected ratio
                let ratio = compressor.expectedCompressionRatio
                let compressedSize = Int(Double(serialized.size) * ratio)
                
                // Create compressed data array (this is just simulation)
                var compressed = Array<UInt8>()
                for i in 0..<compressedSize {
                    compressed.append(UInt8(i % 256))  // Fill with dummy data
                }
                
                return compressed
        }
    }
    
    /// Decompress data
    public func decompressData(compressor: CompressionAlgorithm, compressedData: Array<UInt8>) throws -> HashMap<String, Any> {
        if compressor == .Disabled {
            // Data is not compressed, return deserialized payload
            return deserializePayloadData(serializedData: compressedData)
        }
        
        // Simulate decompression process
        var decompressed = Array<UInt8>()
        
        // In a real implementation, this would decompress the data
        // For now, we'll simulate by reversing the compression ratio
        let ratio = compressor.expectedCompressionRatio
        let originalSize = Int(Double(compressedData.size) / ratio)
        
        // Create decompressed data array (this is just simulation)
        for i in 0..<originalSize {
            decompressed.append(UInt8(i % 256))  // Fill with dummy data
        }
        
        return deserializePayloadData(serializedData: decompressed)
    }
    
    // MARK: - Helper Methods
    
    /// Parse endpoint from connection string
    private func parseEndpoint(from connectionString: String) -> Endpoint {
        // Parse connection string to extract host, port, etc.
        // This is a simplified implementation
        let components = connectionString.split(separator: ":")
        if components.size >= 2 {
            let host = String(components[0])
            if let port = Int32(String(components[1])) {
                return Endpoint(host: host, port: port)
            }
        }
        
        // Default fallback
        return Endpoint(host: "localhost", port: 8080)
    }
    
    /// Create sync payload from operation
    private func createSyncPayload(for operation: SyncOperation) -> SyncPayload {
        var data = HashMap<String, Any>()
        data["operationId"] = operation.id
        data["source"] = operation.source
        data["target"] = operation.target
        data["type"] = operation.type.toString()
        data["timestamp"] = operation.timestamp
        
        return SyncPayload(
            operationId: operation.id,
            data: data,
            priority: self.mapToProtocolPriority(operation.priority)
        )
    }
    
    /// Estimate payload size
    private func estimatePayloadSize(payload: SyncPayload) -> Int32 {
        // This is a simplified estimation
        // In a real implementation, this would calculate actual serialized size
        var size = 0
        for key in payload.data.keys() {
            size += key.count
            let valueStr = String(describing: payload.data[key])
            size += valueStr.count
        }
        return Int32(size)
    }
    
    /// Check if compression should be applied
    private func shouldCompress(payload: SyncPayload, connection: Connection) -> Bool {
        // Apply compression if:
        // 1. The data is large enough to benefit from compression
        // 2. The expected compression ratio is significant
        // 3. The connection has sufficient bandwidth to handle compression overhead
        
        let estimatedSize = self.estimatePayloadSize(payload: payload)
        let compressionRatio = payload.compressionAlgorithm.expectedCompressionRatio
        
        return estimatedSize > 1000 &&  // Only compress if larger than 1KB
               compressionRatio < 0.8 &&  // Only if compression ratio is better than 1.25:1
               true  // For now, always allow compression
    }
    
    /// Serialize payload to byte array
    private func serializePayload(payload: SyncPayload) -> Array<UInt8> {
        // In a real implementation, this would perform actual serialization
        // For now, return a simple representation
        return self.serializePayloadData(data: payload.data)
    }
    
    /// Serialize payload data
    private func serializePayloadData(data: HashMap<String, Any>) -> Array<UInt8> {
        // Simplified serialization for demonstration
        var bytes = Array<UInt8>()
        
        for key in data.keys().sorted() {
            let keyValue = key + ":" + String(describing: data[key] ?? "")
            for char in keyValue.unicodeScalars {
                bytes.append(UInt8(char.value))
            }
        }
        
        return bytes
    }
    
    /// Deserialize payload data from byte array
    private func deserializePayloadData(serializedData: Array<UInt8>) -> HashMap<String, Any> {
        // Simplified deserialization for demonstration
        var data = HashMap<String, Any>()
        
        let stringData = String(decoding: serializedData, as: UTF8.self)
        let keyValuePairs = stringData.split(separator: "\n")
        
        for pair in keyValuePairs {
            let parts = pair.split(separator: ":", maxSplits: 1)
            if parts.size == 2 {
                let key = String(parts[0])
                let value = String(parts[1])
                data[key] = value
            }
        }
        
        return data
    }
    
    /// Map sync operation priority to protocol priority
    private func mapToProtocolPriority(_ priority: String) -> ProtocolPriority {
        switch priority.lowercased() {
            case "critical":
                return .Critical
            case "high":
                return .High
            case "normal":
                return .Normal
            case "low":
                return .Low
            default:
                return .Normal
        }
    }
}

/// Protocol Configuration
public class ProtocolConfig {
    public var compressionAlgorithm: CompressionAlgorithm
    public var encryptionAlgorithm: EncryptionAlgorithm
    public var ackTimeout: Duration
    public var maxRetransmissions: Int32
    public var enableFlowControl: Bool
    public var enableCongestionControl: Bool
    public var useUDP: Bool  // Use UDP for lower latency
    public var udpPacketSize: Int32
    public var connectionPoolSize: Int32
    public var enableCompression: Bool
    public var enableMultiplexing: Bool
    
    public init(
        compressionAlgorithm: CompressionAlgorithm = .LZ4,
        encryptionAlgorithm: EncryptionAlgorithm = .AES256,
        ackTimeout: Duration = Duration.milliseconds(100),
        maxRetransmissions: Int32 = 3,
        enableFlowControl: Bool = true,
        enableCongestionControl: Bool = true,
        useUDP: Bool = false,  // Use TCP by default for reliability
        udpPacketSize: Int32 = 1200,  // Smaller packet size for UDP
        connectionPoolSize: Int32 = 10,
        enableCompression: Bool = true,
        enableMultiplexing: Bool = true
    ) {
        self.compressionAlgorithm = compressionAlgorithm
        self.encryptionAlgorithm = encryptionAlgorithm
        self.ackTimeout = ackTimeout
        self.maxRetransmissions = maxRetransmissions
        self.enableFlowControl = enableFlowControl
        self.enableCongestionControl = enableCongestionControl
        self.useUDP = useUDP
        self.udpPacketSize = udpPacketSize
        self.connectionPoolSize = connectionPoolSize
        self.enableCompression = enableCompression
        self.enableMultiplexing = enableMultiplexing
    }
}

/// Protocol Error
public enum ProtocolError : Error {
    case disconnected
    case invalidState
    case flowControlBlocked
    case checksumMismatch
    case timeout
    case connectionEstablishmentFailed
    case transmissionFailed
    
    public var message: String {
        switch self {
            case .disconnected: return "Connection is disconnected"
            case .invalidState: return "Invalid connection state"
            case .flowControlBlocked: return "Flow control blocking transmission"
            case .checksumMismatch: return "Data checksum mismatch"
            case .timeout: return "Operation timed out"
            case .connectionEstablishmentFailed: return "Failed to establish connection"
            case .transmissionFailed: return "Data transmission failed"
        }
    }
}

/// Protocol Utilities
public class ProtocolUtils {
    /// Calculate optimal packet size for minimum latency
    public static func calculateOptimalPacketSize(bandwidth: Double, rtt: Duration) -> Int32 {
        // Bandwidth-delay product suggests optimal buffer size
        // For packet size, we typically want smaller packets for lower latency
        let bdp = bandwidth * rtt.seconds
        let optimalSize = min(1500, max(512, Int32(bdp / 10)))  // Clamp to reasonable range
        return optimalSize
    }
    
    /// Check if connection can achieve low latency
    public static func canAchieveLowLatency(bandwidth: Double, rtt: Duration, targetLatency: Duration) -> Bool {
        // Check if the physical network characteristics can support low latency
        return rtt < targetLatency
    }
    
    /// Calculate theoretical maximum throughput
    public static func calculateMaxThroughput(packetSize: Int32, rtt: Duration) -> Double {
        return Double(packetSize * 8) / rtt.seconds  // bits per second
    }
    
    /// Estimate transmission latency
    public static func estimateTransmissionLatency(dataSize: Int64, bandwidth: Double, rtt: Duration) -> Duration {
        let transmissionTime = Duration.seconds(dataSize * 8 / Int64(bandwidth))
        return rtt.adding(transmissionTime)
    }
}

/// Performance Optimizer for Low-Latency Protocol
public class PerformanceOptimizer {
    private var protocolConfig: ProtocolConfig
    private var logger: Logger
    
    public init(config: ProtocolConfig = ProtocolConfig()) {
        self.protocolConfig = config
        self.logger = Logger.getLogger(for: "PerformanceOptimizer")
    }
    
    /// Optimize protocol settings based on network conditions
    public func optimizeForNetworkConditions(bandwidth: Double, rtt: Duration, priority: ProtocolPriority) -> ProtocolConfig {
        var config = self.protocolConfig
        
        // Adjust settings based on priority
        switch priority {
            case .Critical, .High:
                // For high priority, favor speed over efficiency
                config.compressionAlgorithm = .Disabled  // No compression for fastest transmission
                config.ackTimeout = Duration.milliseconds(50)  // Faster timeout for retries
                config.enableMultiplexing = true  // Multiplex streams for better utilization
            case .Normal:
                // Balanced settings
                config.compressionAlgorithm = .LZ4  // Fast compression algorithm
                config.ackTimeout = Duration.milliseconds(100)
                config.enableMultiplexing = true
            case .Low:
                // For low priority, favor efficiency over speed
                config.compressionAlgorithm = .Zstd  // Better compression ratio
                config.ackTimeout = Duration.milliseconds(250)  // More tolerant timeout
                config.enableMultiplexing = false  // Reduce overhead
        }
        
        // Adjust packet size based on network conditions
        config.udpPacketSize = ProtocolUtils.calculateOptimalPacketSize(bandwidth: bandwidth, rtt: rtt)
        
        self.logger.info("Protocol optimized for network conditions: BW=\(bandwidth), RTT=\(rtt), Priority=\(priority)")
        
        return config
    }
    
    /// Adjust settings dynamically based on performance metrics
    public func adjustSettingsDynamically(metrics: PerformanceMetrics) -> ProtocolConfig {
        var config = self.protocolConfig
        
        // Adjust based on observed metrics
        if metrics.networkLatency > Duration.milliseconds(50) {
            // Increase timeouts if experiencing high latency
            config.ackTimeout = config.ackTimeout.multiplying(by: 1.5)
        }
        
        if metrics.cpuUsage > 80.0 {
            // Reduce compression if CPU is under heavy load
            if config.compressionAlgorithm != .Disabled {
                config.compressionAlgorithm = .LZ4  // Use fastest algorithm
            }
        }
        
        return config
    }
}

/// Protocol Health Checker
public class ProtocolHealthChecker {
    private var healthyConnections: Int64 = 0
    private var unhealthyConnections: Int64 = 0
    private var totalLatency: Duration = Duration.zero
    private var operationCount: Int64 = 0
    
    public init() {}
    
    /// Record a sync result for health monitoring
    public func recordSyncResult(result: SyncResult) -> Void {
        if result.success {
            self.healthyConnections += 1
            self.totalLatency = self.totalLatency.adding(result.latency)
        } else {
            self.unhealthyConnections += 1
        }
        
        self.operationCount += 1
    }
    
    /// Get health metrics
    public func getHealthMetrics() -> ProtocolHealthMetrics {
        let avgLatency = self.operationCount > 0 ? 
            Duration.nanoseconds(self.totalLatency.nanoseconds / self.operationCount) : 
            Duration.zero
            
        return ProtocolHealthMetrics(
            healthyConnections: self.healthyConnections,
            unhealthyConnections: self.unhealthyConnections,
            successRate: self.operationCount > 0 ? 
                Double(self.healthyConnections) / Double(self.operationCount) * 100.0 : 0.0,
            averageLatency: avgLatency,
            totalOperations: self.operationCount
        )
    }
}

/// Protocol Health Metrics
public class ProtocolHealthMetrics {
    public let healthyConnections: Int64
    public let unhealthyConnections: Int64
    public let successRate: Double
    public let averageLatency: Duration
    public let totalOperations: Int64
    
    public init(
        healthyConnections: Int64,
        unhealthyConnections: Int64,
        successRate: Double,
        averageLatency: Duration,
        totalOperations: Int64
    ) {
        self.healthyConnections = healthyConnections
        self.unhealthyConnections = unhealthyConnections
        self.successRate = successRate
        self.averageLatency = averageLatency
        self.totalOperations = totalOperations
    }
}
