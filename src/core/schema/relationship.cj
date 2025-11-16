package umi_orm.core.schema

import umi_orm.core.*
import umi_orm.utils.*
import std.time.*
import std.collections.*

/// Relationship Entity
/// Represents a relationship between database tables
public class Relationship {
    public let name: String
    public let type: RelationshipType
    public let fromTable: String
    public let fromFields: Array<String>
    public let toTable: String
    public let toFields: Array<String>
    public let onUpdateAction: OnDeleteAction
    public let onDeleteAction: OnDeleteAction
    public let metadata: Dictionary<String, String>
    
    public init(
        name: String,
        type: RelationshipType,
        fromTable: String,
        fromFields: Array<String>,
        toTable: String,
        toFields: Array<String>,
        onUpdateAction: OnDeleteAction = OnDeleteAction.Restrict,
        onDeleteAction: OnDeleteAction.Restrict,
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
    
    /// Check if relationship is between two tables
    public func isBetween(table1: String, table2: String): Bool {
        return (self.fromTable == table1 && self.toTable == table2) ||
               (self.fromTable == table2 && self.toTable == table1)
    }
    
    /// Validate relationship definition
    public func validate(): RelationshipValidationResult {
        var issues = Array<String>()
        
        if (name.isEmpty) {
            issues.append("Relationship name cannot be empty")
        }
        
        if (fromTable.isEmpty || toTable.isEmpty) {
            issues.append("Both from and to tables must be specified")
        }
        
        if (fromFields.size == 0) {
            issues.append("Relationship must specify at least one from field")
        }
        
        if (toFields.size == 0) {
            issues.append("Relationship must specify at least one to field")
        }
        
        if (isBetween(table1: fromTable, table2: toTable)) {
            issues.append("Self-referencing relationships are not supported")
        }
        
        // Validate relationship type and actions
        let typeValidation = validateRelationshipType(type: type)
        if (!typeValidation.isValid) {
            issues.appendArray(contentsOf: typeValidation.errors)
        }
        
        let onUpdateValidation = validateDeleteAction(action: onUpdateAction)
        if (!onUpdateValidation.isValid) {
            issues.appendArray(contentsOf: onUpdateValidation.errors)
        }
        
        let onDeleteValidation = validateDeleteAction(action: onDeleteAction)
        if (!onDeleteValidation.isValid) {
            issues.appendArray(contentsOf: onDeleteValidation.errors)
        }
        
        return RelationshipValidationResult(
            isValid: issues.size == 0,
            errors: issues
        )
    }
    
    // Private helper methods
    private func validateRelationshipType(type: RelationshipType): TypeValidationResult {
        match (type) {
            case OneToOne => TypeValidationResult(isValid: true)
            case OneToMany => TypeValidationResult(isValid: true)
            case ManyToOne => TypeValidationResult(isValid: true)
            case ManyToMany => TypeValidationResult(isValid: true)
            case _ => TypeValidationResult(
                isValid: false,
                errors: ["Invalid relationship type"]
            )
        }
    }
    
    private func validateDeleteAction(action: OnDeleteAction): ActionValidationResult {
        match (action) {
            case Restrict => ActionValidationResult(isValid: true)
            case Cascade => ActionValidationResult(isValid: true)
            case SetNull => ActionValidationResult(isValid: true)
            case _ => ActionValidationResult(
                isValid: false,
                errors: ["Invalid delete action"]
            )
        }
    }
}

/// Relationship Type Enumeration
/// Defines types of relationships
public enum RelationshipType {
    case OneToOne          // One-to-one relationship
    case OneToMany         // One-to-many relationship
    case ManyToOne         // Many-to-one relationship
    case ManyToMany        // Many-to-many relationship
}

/// Delete Action Enumeration
/// Defines actions when referenced entity is deleted
public enum OnDeleteAction {
    case Restrict         // Prevent deletion if referenced
    case Cascade          // Cascade delete to related entities
    case SetNull          // Set foreign key to null
    case SetDefault       // Set foreign key to default value
    case _ => // Invalid action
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

/// Type Validation Result
/// Result of type validation
public class TypeValidationResult {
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