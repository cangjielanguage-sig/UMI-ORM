package umi.orm.core.schema

import umi.orm.core.SchemaValidationError
import umi.orm.utils.Array
import std.time
import std.collections.Dictionary
import std.collections.Array

/// Relationship Entity
/// Represents relationships between database tables
public class Relationship {
    public let name: String
    public let type: RelationshipType
    public let fromTable: String
    public let fromFields: Array<String>
    public let toTable: String
    public let toFields: Array<String>
    public let onUpdateAction: OnUpdateAction
    public let onDeleteAction: OnDeleteAction
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        type: RelationshipType,
        fromTable: String,
        fromFields: Array<String>,
        toTable: String,
        toFields: Array<String>,
        onUpdateAction: OnUpdateAction = OnDeleteAction.Restrict,
        onDeleteAction: OnDeleteAction = OnDeleteAction.Restrict,
        metadata: Dictionary<String, String> = Dictionary<String, String>()
    ) {
        self.name = name
        self.type = type
        self.fromTable = fromTable
        self.fromFields = fromFields
        self.toTable = toTable
        self.toFields = toFields
        self.onUpdateAction = onUpdateAction
        self.onDeleteAction = onDeleteAction
        self.metadata = metadata
    }
    
    /// Check if relationship is self-referencing
    public func IsSelfReferencing(): Bool {
        return fromTable == toTable
    }
    
    /// Validate relationship definition
    public func Validate(): RelationshipValidationResult {
        var issues = Array<String>()
        
        // Basic validation
        if (name.isEmpty) {
            issues.append("Relationship name cannot be empty")
        }
        
        if (fromTable.isEmpty || toTable.isEmpty) {
            issues.append("Both from and to tables must be specified")
        }
        
        if (fromFields.size == 0 || toFields.size == 0) {
            issues.append("Relationship must specify at least one field from each table")
        }
        
        // Validate relationship type
        let typeValidation = validateRelationshipType(type: type)
        if (!typeValidation.isValid) {
            issues.appendArray(contentsOf: typeValidation.errors)
        }
        
        // Validate update/delete actions
        let onUpdateValidation = validateUpdateAction(action: onUpdateAction)
        if (!onUpdateValidation.isValid) {
            issues.appendArray(contentsOf: onUpdateValidation.errors)
        }
        
        let onDeleteValidation = validateDeleteAction(action: onDeleteAction)
        if (!onDeleteValidation.isValid) {
            issues.appendArray(contentsOf: onDeleteValidation.errors)
        }
        
        // Check for self-referencing cycles
        if (isSelfReferencing() && type != RelationshipType.ManyToMany) {
            issues.append("Self-referencing ManyToMany relationships not supported")
        }
        
        return RelationshipValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    /// Convert to dictionary for serialization
    public func ToDictionary(): Dictionary<String, Any> {
        var result = Dictionary<String, Any>()
        result["name"] = name
        result["type"] = type.ToDictionary()
        result["fromTable"] = fromTable
        result["fromFields"] = fromFields
        result["toTable"] = toTable
        result["toFields"] = toFields
        result["onUpdateAction"] = onUpdateAction.ToDictionary()
        result["onDeleteAction"] = onDeleteAction.ToDictionary()
        if (metadata.size > 0) {
            result["metadata"] = metadata
        }
        
        return result
    }
    
    // Private helper methods
    private func validateRelationshipType(type: RelationshipType): TypeValidationResult {
        match (type) {
            case OneToOne | OneToMany | ManyToOne | ManyToMany => TypeValidationResult(isValid: true, errors: Array<String>())
            case _ => TypeValidationResult(
                    isValid: false,
                    errors: ["Invalid relationship type"]
                )
        }
    }
    
    private func validateUpdateAction(action: OnUpdateAction): ActionValidationResult {
        match (action) {
            case Restrict => ActionValidationResult(isValid: true, errors: Array<String>())
            case Cascade => ActionValidationResult(isValid: true, errors: Array<String>())
            case SetNull => ActionValidationResult(isValid: true, errors: Array<String>())
            case _ => ActionValidationResult(
                    isValid: false,
                    errors: ["Invalid update action"]
                )
        }
    }
    
    private func validateDeleteAction(action: OnDeleteAction): ActionValidationResult {
        match (action) {
            case Restrict => ActionValidationResult(isValid: true, errors: Array<String>())
            case Cascade => ActionValidationResult(isValid: true, errors: Array<String>())
            case SetNull => ActionValidationResult(isValid: true, errors: Array<String>())
            case _ => ActionValidationResult(
                    isValid: false,
                    errors: ["Invalid delete action"]
                )
        }
    }
}

/// Relationship Type Enumeration
/// Defines types of relationships between tables
public enum RelationshipType {
    case OneToOne      // One-to-one relationship
    case OneToMany     // One-to-many relationship
    case ManyToOne     // Many-to-one relationship
    case ManyToMany     // Many-to-many relationship
}

/// Update Action Enumeration
/// Defines actions when referencing entity is updated
public enum OnUpdateAction {
    case Restrict         // Prevent update if referenced
    case Cascade          // Cascade updates to dependent entities
    case SetNull          // Set foreign key to null
    case _               // Default - no specific action
}

/// Delete Action Enumeration
/// Defines actions when referencing entity is deleted
public enum OnDeleteAction {
    case Restrict         // Prevent deletion if referenced
    case Cascade          // Cascade delete to dependent entities
    case SetNull          // Set foreign key to null
    case _               // Default - no specific action
}

/// Relationship Validation Result
/// Result of relationship validation
public class RelationshipValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}

/// Action Validation Result
/// Result of action validation
public class ActionValidationResult {
    public let isValid: Bool
    public let errors: Array<String>
    
    public init(isValid: Bool, errors: Array<String>) {
        self.isValid = isValid
        self.errors = errors
    }
}
