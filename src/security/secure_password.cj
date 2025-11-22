package umi.security

import std.crypto.Sha256
import stdx.encoding.base64.{toBase64String, fromBase64String}
import std.time.DateTime
import std.collection.Array
import std.convert.UInt8

/// Secure Password
/// Securely handles password storage and validation
public class SecurePassword {
    private let hash: Array<UInt8>
    private let salt: Array<UInt8>
    private let createdAt: DateTime
    
    public init(password: String, salt: Array<UInt8>? = None) {
        self.salt = salt ?? generateSalt()
        self.hash = hashPassword(password: password, salt: self.salt)
        self.createdAt = DateTime.now()
    }
    
    public init(hash: Array<UInt8>, salt: Array<UInt8>) {
        self.hash = hash
        self.salt = salt
        self.createdAt = DateTime.now()
    }
    
    /// Verify if a password matches this secure password
    public func verify(password: String): Bool {
        let testHash = hashPassword(password: password, salt: self.salt)
        return compareHashes(hash1: self.hash, hash2: testHash)
    }
    
    /// Get the hash as a base64 string
    public func getHashString(): String {
        return toBase64String(self.hash)
    }

    /// Get the salt as a base64 string
    public func getSaltString(): String {
        return toBase64String(self.salt)
    }
    
    /// Get the hash bytes
    public func getHash(): Array<UInt8> {
        return self.hash
    }
    
    /// Get the salt bytes
    public func getSalt(): Array<UInt8> {
        return self.salt
    }
    
    // Private methods
    
    private func generateSalt(): Array<UInt8> {
        // In a real implementation, this would use a cryptographically secure random generator
        // For now, we'll create a simple implementation
        var salt = Array<UInt8>()
        for (i in 0..<32) {  // 32 bytes = 256 bits
            salt.append(UInt8(i % 256))
        }
        return salt
    }
    
    private func hashPassword(password: String, salt: Array<UInt8>): Array<UInt8> {
        // Combine password and salt
        let data = password.bytes() + salt
        return Sha256.hash(data: data)
    }
    
    private func compareHashes(hash1: Array<UInt8>, hash2: Array<UInt8>): Bool {
        if (hash1.size != hash2.size) {
            return false
        }
        
        var result = 0
        for (i in 0..<hash1.size) {
            result |= hash1[i] ^ hash2[i]
        }
        
        return result == 0
    }
}