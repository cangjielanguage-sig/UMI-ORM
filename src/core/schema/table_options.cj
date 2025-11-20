package umi.orm.core.schema

import umi.orm.core.Schema
import umi.orm.utils.Array
import std.time
import std.collections.Dictionary
import std.collections.Array

/// Table Options
/// Configuration options for database tables
public class TableOptions {
    public let engine: String?
    public let charset: String
    public let collation: String?
    public let autoIncrement: Bool
    public let rowFormat: String?
    public let comment: String?
    
    public init(
        engine: String? = None,
        charset: String = "utf8",
        collation: String? = None,
        autoIncrement: Bool = false,
        rowFormat: String? = None,
        comment: String? = None
    ) {
        self.engine = engine
        self.charset = charset
        self.collation = collation
        self.autoIncrement = autoIncrement
        self.rowFormat = rowFormat
        self.comment = comment
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        
        if (engine != None) {
            result["engine"] = engine
        }
        
        if (!charset.equals("utf8")) {
            result["charset"] = charset
        }
        
        if (collation != None) {
            result["collation"] = collation
        }
        
        result["autoIncrement"] = autoIncrement
        if (rowFormat != None) {
            result["rowFormat"] = rowFormat
        }
        
        if (comment != None) {
            result["comment"] = comment
        }
        
        return result
    }
}
