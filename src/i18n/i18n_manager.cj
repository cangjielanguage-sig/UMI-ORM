/*
 * UMI-ORM - Internationalization Framework Implementation
 *
 * This file implements the internationalization (i18n) framework for providing
 * language detection and localization support with Chinese and English resources.
 */

package umi.i18n

import std.collection.HashMap
import std.collection.ArrayList
import std.string.String
import std.convert.Int
import std.convert.Double
import std.time.DateTime
import stdx.encoding.json.JsonValue
import stdx.encoding.json.JsonObject
import stdx.encoding.json.JsonArray
import umi.core.Logger
import umi.core.LogLevel
import umi.core.database.DatabaseAdapter
import umi.core.schema.Schema
import umi.utils.fs

/// Supported Languages
public enum SupportedLanguage {
    case ChineseCN  // Chinese Simplified
    case EnglishUS  // English (US)
    case Custom(languageCode: String)  // Other languages
    
    public func getCode() -> String {
        switch self {
            case .ChineseCN: return "zh-CN"
            case .EnglishUS: return "en-US"
            case .Custom(let code): return code
        }
    }
    
    public func getName() -> String {
        switch self {
            case .ChineseCN: return "Chinese (Simplified)"
            case .EnglishUS: return "English (US)"
            case .Custom(let code): return "Custom (\(code))"
        }
    }
}

/// Locale
public class Locale {
    public let language: SupportedLanguage
    public let region: String?
    public let variant: String?
    
    public init(language: SupportedLanguage, region: String? = None, variant: String? = None) {
        self.language = language
        self.region = region
        self.variant = variant
    }
    
    public func toString() -> String {
        var result = self.language.getCode()
        if let reg = self.region {
            result += "_\(reg)"
        }
        if let var = self.variant {
            result += "_\(var)"
        }
        return result
    }
    
    public static func fromString(localeStr: String) -> Locale {
        let parts = localeStr.split(separator: "_")
        
        if parts.isEmpty {
            return Locale(language: .EnglishUS)  // Default to English
        }
        
        let langCode = String(parts[0])
        let region = parts.size > 1 ? String(parts[1]) : None
        let variant = parts.size > 2 ? String(parts[2]) : None
        
        let language: SupportedLanguage = switch langCode {
            case "zh" where region == "CN" || localeStr.lowercased().contains("chinese"): 
                .ChineseCN
            case "en" where region == "US" || localeStr.lowercased().contains("english"):
                .EnglishUS
            default:
                .Custom(languageCode: langCode)
        }
        
        return Locale(language: language, region: region, variant: variant)
    }
}

/// Translation Key
public class TranslationKey {
    public let key: String
    public let defaultValue: String
    public let parameters: Array<String>
    
    public init(key: String, defaultValue: String, parameters: Array<String> = []) {
        self.key = key
        self.defaultValue = defaultValue
        self.parameters = parameters
    }
    
    public func hasParameters() -> Bool {
        return !self.parameters.isEmpty
    }
    
    public func isValid() -> Bool {
        return !self.key.isEmpty
    }
}

/// Language Detection Result
public class LanguageDetectionResult {
    public let detectedLanguage: SupportedLanguage
    public let confidence: Double
    public let sourceText: String
    public let detectionMethod: DetectionMethod
    
    public init(detectedLanguage: SupportedLanguage, confidence: Double, sourceText: String, detectionMethod: DetectionMethod) {
        self.detectedLanguage = detectedLanguage
        self.confidence = confidence
        self.sourceText = sourceText
        self.detectionMethod = detectionMethod
    }
    
    public func isReliable() -> Bool {
        return self.confidence >= 0.8  // 80% confidence threshold
    }
}

/// Language Detection Method
public enum DetectionMethod {
    case HeaderDetection
    case UserPreference
    case SystemDefault
    case ContentAnalysis
    case CustomDetector
}

/// Internationalization Manager Interface
public interface I18nManagerProtocol {
    func getText(key: String, locale: Locale, params: HashMap<String, Any>?) -> String
    func setLocale(locale: Locale)
    func getCurrentLocale() -> Locale
    func detectLanguage(text: String) -> LanguageDetectionResult
    func getSupportedLocales() -> Array<Locale>
    func isLocaleSupported(locale: Locale) -> Bool
    func loadTranslations(locale: Locale, source: TranslationSource) throws
    func addTranslation(locale: Locale, key: String, value: String)
    func translate(text: String, from: Locale, to: Locale) throws -> String
    func formatNumber(number: Double, locale: Locale, format: NumberFormatOptions?) -> String
    func formatDate(date: DateTime, locale: Locale, format: DateFormatOptions?) -> String
    func pluralize(text: String, count: Int64, locale: Locale) -> String
    func getPluralForm(count: Int64, locale: Locale) -> PluralForm
}

/// Translation Source
public enum TranslationSource {
    case File(path: String)
    case Database(connection: DatabaseAdapter, table: String)
    case Http(endpoint: String)
    case Embedded
    case Custom(loader: (Locale) -> HashMap<String, String>)
}

/// Number Formatting Options
public class NumberFormatOptions {
    public let decimalPlaces: Int32
    public let useGrouping: Bool
    public let groupingSeparator: String
    public let decimalSeparator: String
    public let currencySymbol: String?
    public let isCurrency: Bool
    public let isPercent: Bool
    
    public init(
        decimalPlaces: Int32 = 2,
        useGrouping: Bool = true,
        groupingSeparator: String = ",",
        decimalSeparator: String = ".",
        currencySymbol: String? = None,
        isCurrency: Bool = false,
        isPercent: Bool = false
    ) {
        self.decimalPlaces = decimalPlaces
        self.useGrouping = useGrouping
        self.groupingSeparator = groupingSeparator
        self.decimalSeparator = decimalSeparator
        self.currencySymbol = currencySymbol
        self.isCurrency = isCurrency
        self.isPercent = isPercent
    }
}

/// Date Formatting Options
public class DateFormatOptions {
    public let formatPattern: String
    public let timezone: String?
    public let localeAware: Bool
    
    public init(
        formatPattern: String = "yyyy-MM-dd HH:mm:ss",
        timezone: String? = None,
        localeAware: Bool = true
    ) {
        self.formatPattern = formatPattern
        self.timezone = timezone
        self.localeAware = localeAware
    }
}

/// Plural Form
public enum PluralForm {
    case Singular
    case Plural
    case Dual  // For languages with dual form
    case Other  // For other special cases
    
    public func toString() -> String {
        switch self {
            case .Singular: return "singular"
            case .Plural: return "plural"
            case .Dual: return "dual"
            case .Other: return "other"
        }
    }
}

/// Main I18n Manager Implementation
public class I18nManager : I18nManagerProtocol {
    private var translations: HashMap<String, HashMap<String, String>> = HashMap<String, HashMap<String, String>>()  // locale -> key -> value
    private var currentLocale: Locale = Locale(language: .EnglishUS)
    private var supportedLocales: Array<Locale> = [Locale(language: .ChineseCN), Locale(language: .EnglishUS)]
    private var fallbackLocale: Locale = Locale(language: .EnglishUS)
    private var logger: Logger
    
    public init(defaultLocale: Locale = Locale(language: .EnglishUS), fallbackLocale: Locale = Locale(language: .EnglishUS)) {
        self.currentLocale = defaultLocale
        self.fallbackLocale = fallbackLocale
        self.logger = Logger.getLogger(for: "I18nManager")
        
        // Initialize with basic translations
        self.initializeBasicTranslations()
        
        self.logger.info("I18nManager initialized with default locale: \(defaultLocale.toString()), fallback: \(fallbackLocale.toString())")
    }
    
    /// Get localized text for a key
    public func getText(key: String, locale: Locale, params: HashMap<String, Any>? = None) -> String {
        let localeCode = locale.toString()
        
        // First try to get from the specified locale
        if let localeTranslations = self.translations[localeCode], 
           let translation = localeTranslations[key] {
            if let params = params {
                return self.interpolate(template: translation, params: params)
            }
            return translation
        }
        
        // Try to get from language-only (without region)
        let languageCode = locale.language.getCode().split(separator: "_")[0]
        if let localeTranslations = self.translations[languageCode], 
           let translation = localeTranslations[key] {
            if let params = params {
                return self.interpolate(template: translation, params: params)
            }
            return translation
        }
        
        // Finally, try to get from fallback locale
        let fallbackCode = self.fallbackLocale.toString()
        if let fallbackTranslations = self.translations[fallbackCode],
           let translation = fallbackTranslations[key] {
            if let params = params {
                return self.interpolate(template: translation, params: params)
            }
            return translation
        }
        
        // Return the key itself if no translation is found
        self.logger.warn("No translation found for key '\(key)' in locale \(localeCode)")
        return key
    }
    
    /// Set current locale
    public func setLocale(locale: Locale) {
        if self.isLocaleSupported(locale: locale) {
            self.currentLocale = locale
            self.logger.debug("Locale set to: \(locale.toString())")
        } else {
            self.logger.warn("Attempted to set unsupported locale: \(locale.toString()), keeping current")
        }
    }
    
    /// Get current locale
    public func getCurrentLocale() -> Locale {
        return self.currentLocale
    }
    
    /// Detect language from text
    public func detectLanguage(text: String) -> LanguageDetectionResult {
        // Simplified language detection based on character sets
        // In a real implementation, this would use more sophisticated algorithms
        
        var chineseChars = 0
        var englishChars = 0
        var totalChars = 0
        
        for char in text.unicodeScalars {
            if char.value >= 0x4E00 && char.value <= 0x9FFF {  // Chinese characters
                chineseChars += 1
            } else if (char.value >= 0x0041 && char.value <= 0x005A) ||  // A-Z
                 (char.value >= 0x0061 && char.value <= 0x007A) {      // a-z
                englishChars += 1
            }
            totalChars += 1
        }
        
        if totalChars == 0 {
            return LanguageDetectionResult(
                detectedLanguage: self.currentLocale.language,
                confidence: 1.0,
                sourceText: text,
                detectionMethod: .SystemDefault
            )
        }
        
        let chineseRatio = Double(chineseChars) / Double(totalChars)
        let englishRatio = Double(englishChars) / Double(totalChars)
        
        if chineseRatio > englishRatio && chineseRatio > 0.1 {  // At least 10% Chinese characters
            return LanguageDetectionResult(
                detectedLanguage: .ChineseCN,
                confidence: chineseRatio,
                sourceText: text,
                detectionMethod: .ContentAnalysis
            )
        } else {
            return LanguageDetectionResult(
                detectedLanguage: .EnglishUS,
                confidence: englishRatio,
                sourceText: text,
                detectionMethod: .ContentAnalysis
            )
        }
    }
    
    /// Get supported locales
    public func getSupportedLocales() -> Array<Locale> {
        return self.supportedLocales
    }
    
    /// Check if locale is supported
    public func isLocaleSupported(locale: Locale) -> Bool {
        let localeStr = locale.toString()
        return self.supportedLocales.contains { $0.toString() == localeStr || $0.language.getCode().starts(with: locale.language.getCode()) }
    }
    
    /// Load translations from a source
    public func loadTranslations(locale: Locale, source: TranslationSource) throws {
        let translations = try self.loadTranslationsFromSource(source: source, locale: locale)
        self.translations[locale.toString()] = translations
        
        self.logger.info("Loaded \(translations.size) translations for locale \(locale.toString()) from \(self.getSourceType(source: source))")
    }
    
    /// Add a single translation
    public func addTranslation(locale: Locale, key: String, value: String) {
        let localeCode = locale.toString()
        if !self.translations.containsKey(localeCode) {
            self.translations[localeCode] = HashMap<String, String>()
        }
        
        self.translations[localeCode]![key] = value
        self.logger.debug("Added translation for key '\(key)' in locale \(localeCode)")
    }
    
    /// Translate text between locales
    public func translate(text: String, from sourceLocale: Locale, to targetLocale: Locale) throws -> String {
        // In a real implementation, this would use an actual translation service
        // For now, we'll return the original text
        if sourceLocale.language.getCode() == targetLocale.language.getCode() {
            return text  // No translation needed if same language
        }
        
        // If it's a common UI text we have translations for
        if let translations = self.translations[targetLocale.toString()], 
           let translated = translations[text] {
            return translated
        }
        
        // For now, return the original text
        // In practice, this might call out to a translation API
        self.logger.warn("No translation available for '\(text)' from \(sourceLocale.toString()) to \(targetLocale.toString())")
        return text
    }
    
    /// Format a number for the locale
    public func formatNumber(number: Double, locale: Locale, format: NumberFormatOptions? = None) -> String {
        let options = format ?? NumberFormatOptions()
        var formatted = String(format: "%.\(options.decimalPlaces)f", number)
        
        if options.useGrouping && !options.isCurrency {
            // Add grouping separators based on locale
            formatted = self.addGroupingSeparators(number: formatted, separator: options.groupingSeparator)
        }
        
        if options.isPercent {
            formatted += "%"
        }
        
        if options.isCurrency, let symbol = options.currencySymbol {
            formatted = symbol + formatted
        }
        
        return formatted
    }
    
    /// Format a date for the locale
    public func formatDate(date: DateTime, locale: Locale, format: DateFormatOptions? = None) -> String {
        let options = format ?? DateFormatOptions()
        
        // Use different format patterns based on locale
        let pattern = if options.localeAware {
            switch locale.language {
                case .ChineseCN:
                    return date.format("yyyy年MM月dd日 HH:mm:ss")
                case .EnglishUS:
                    return date.format(options.formatPattern)
                case .Custom(_):
                    return date.format(options.formatPattern)  // Use default pattern for custom locales
            }
        } else {
            return date.format(options.formatPattern)
        }
    }
    
    /// Pluralize text based on count
    public func pluralize(text: String, count: Int64, locale: Locale) -> String {
        let pluralForm = self.getPluralForm(count: count, locale: locale)
        
        switch pluralForm {
            case .Singular:
                return text  // Keep original text
            case .Plural:
                return self.getPluralForm(text: text, locale: locale)
            case .Dual, .Other:
                return self.getPluralForm(text: text, locale: locale)  // Use plural form as default for other cases
        }
    }
    
    /// Get plural form for a count in a locale
    public func getPluralForm(count: Int64, locale: Locale) -> PluralForm {
        switch locale.language {
            case .ChineseCN:
                // Chinese typically doesn't have grammatical pluralization
                return .Singular
            case .EnglishUS:
                // English: 1 is singular, everything else is plural
                return count == 1 ? .Singular : .Plural
            case .Custom(_):
                // For custom locales, default to English rules
                return count == 1 ? .Singular : .Plural
        }
    }
    
    // MARK: - Private Helper Methods
    
    /// Initialize with basic translations
    private func initializeBasicTranslations() {
        // Set up English translations
        var enTranslations = HashMap<String, String>()
        enTranslations["error.connection_failed"] = "Database connection failed"
        enTranslations["error.query_timeout"] = "Query execution timed out after \(0)ms"
        enTranslations["error.validation_failed"] = "Validation failed for field: \(0)"
        enTranslations["success.operation_completed"] = "Operation completed successfully"
        enTranslations["info.sync_started"] = "Synchronization started for \(0)"
        enTranslations["warning.high_latency"] = "Operation latency is high: \(0)ms exceeds target of \(1)ms"
        enTranslations["error.constraint_violation"] = "Constraint violation: \(0)"
        enTranslations["error.data_type_mismatch"] = "Data type mismatch for field \(0): expected \(1), got \(2)"
        enTranslations["error.resource_not_found"] = "Resource not found: \(0)"
        enTranslations["success.sync_completed"] = "Synchronization completed in \(0)ms with \(1) records processed"
        enTranslations["info.generating_code"] = "Generating code for entity: \(0)"
        enTranslations["success.code_generated"] = "Successfully generated code for \(0) entities"
        enTranslations["error.code_generation_failed"] = "Failed to generate code: \(0)"
        enTranslations["message.confirm_delete"] = "Are you sure you want to delete \(0)?"
        enTranslations["info.searching_for"] = "Searching for records matching: \(0)"
        
        self.translations["en-US"] = enTranslations
        self.translations["en"] = enTranslations  // Language-only fallback
        
        // Set up Chinese translations
        var zhTranslations = HashMap<String, String>()
        zhTranslations["error.connection_failed"] = "数据库连接失败"
        zhTranslations["error.query_timeout"] = "查询执行超时，超过\(0)毫秒"
        zhTranslations["error.validation_failed"] = "字段验证失败: \(0)"
        zhTranslations["success.operation_completed"] = "操作成功完成"
        zhTranslations["info.sync_started"] = "开始同步操作: \(0)"
        zhTranslations["warning.high_latency"] = "操作延迟较高: \(0)毫秒，超过目标\(1)毫秒"
        zhTranslations["error.constraint_violation"] = "约束违规: \(0)"
        zhTranslations["error.data_type_mismatch"] = "数据类型不匹配，字段\(0): 期望\(1)，得到\(2)"
        zhTranslations["error.resource_not_found"] = "资源未找到: \(0)"
        zhTranslations["success.sync_completed"] = "同步操作完成，耗时\(0)毫秒，处理了\(1)条记录"
        zhTranslations["info.generating_code"] = "正在为实体生成代码: \(0)"
        zhTranslations["success.code_generated"] = "成功为\(0)个实体生成代码"
        zhTranslations["error.code_generation_failed"] = "代码生成失败: \(0)"
        zhTranslations["message.confirm_delete"] = "确定要删除\(0)吗？"
        zhTranslations["info.searching_for"] = "搜索匹配记录: \(0)"
        
        self.translations["zh-CN"] = zhTranslations
        self.translations["zh"] = zhTranslations  // Language-only fallback
    }
    
    /// Load translations from a source
    private func loadTranslationsFromSource(source: TranslationSource, locale: Locale) throws -> HashMap<String, String> {
        switch source {
            case .File(let path):
                let content = try fs.readFile(path: path)
                // For JSON format
                if path.contains(".json") {
                    return try self.parseJsonTranslations(jsonString: content)
                } else {
                    return try self.parseTextTranslations(text: content)
                }
                
            case .Database(let adapter, let table):
                // Query the translation table
                let query = "SELECT key, value FROM \(table) WHERE locale = ?"
                let result = try adapter.executeQuery(sql: query, parameters: [locale.toString()])
                
                var translations = HashMap<String, String>()
                for row in result.data {
                    if let key = row["key"] as? String, let value = row["value"] as? String {
                        translations[key] = value
                    }
                }
                
                return translations
                
            case .Http(let endpoint):
                // In a real implementation, this would make an HTTP request
                // For now, return an empty translation map
                self.logger.warn("HTTP translation loading not implemented: \(endpoint)")
                return HashMap<String, String>()
                
            case .Embedded:
                // Translations are embedded in the application
                // Return translations already loaded during initialization
                if let embedTranslations = self.translations[locale.toString()] {
                    return embedTranslations
                }
                return HashMap<String, String>()
                
            case .Custom(let loader):
                return loader(locale)
        }
    }
    
    /// Parse JSON translations 
    private func parseJsonTranslations(jsonString: String) throws -> HashMap<String, String> {
        var translations = HashMap<String, String>()
        
        // In a real implementation, this would parse JSON properly
        // For now, returning an empty map as JSON parsing is complex to implement here
        return translations
    }
    
    /// Parse text-based translations (simple key=value format)
    private func parseTextTranslations(text: String) throws -> HashMap<String, String> {
        var translations = HashMap<String, String>()
        
        let lines = text.split(separator: "\n")
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            if trimmedLine.isEmpty || trimmedLine.starts(with: "#") {  // Skip empty lines and comments
                continue
            }
            
            if let separatorIndex = trimmedLine.indexOf("=") {
                let key = String(trimmedLine[0..<separatorIndex]).trimmingCharacters(in: .whitespaces)
                let value = String(trimmedLine[(separatorIndex + 1)...]).trimmingCharacters(in: .whitespaces)
                translations[key] = value
            }
        }
        
        return translations
    }
    
    /// Interpolate parameters into a translation template
    private func interpolate(template: String, params: HashMap<String, Any>) -> String {
        var result = template
        
        for (key, value) in params {
            result = result.replacing("\\\(\(key))", String(describing: value))
        }
        
        // Also support numbered parameters like $(0), $(1), etc.
        for (i, value) in params.values().enumerate() {
            result = result.replacing("\\\(\(i))", String(describing: value))
        }
        
        return result
    }
    
    /// Add grouping separators to number string
    private func addGroupingSeparators(number: String, separator: String) -> String {
        // Find decimal point to separate integer and fractional parts
        if let decimalIndex = number.indexOf(".") {
            let integerPart = String(number[0..<decimalIndex])
            let fractionalPart = String(number[decimalIndex...])
            return self.addGroupingSeparators(integerPart: integerPart, separator: separator) + fractionalPart
        } else {
            return self.addGroupingSeparators(integerPart: number, separator: separator)
        }
    }
    
    /// Add grouping separators to integer part of number
    private func addGroupingSeparators(integerPart: String, separator: String) -> String {
        if integerPart.count <= 3 {
            return integerPart
        }
        
        var result = ""
        let reversed = String(integerPart.reversed())
        
        for (i, char) in reversed.enumerate() {
            if i > 0 && i % 3 == 0 {
                result += separator
            }
            result += String(char)
        }
        
        return String(result.reversed())
    }
    
    /// Get plural form of text for specific locale
    private func getPluralForm(text: String, locale: Locale) -> String {
        switch locale.language {
            case .EnglishUS:
                // Simple English pluralization
                if text.endsWith("s") || text.endsWith("x") || text.endsWith("z") || 
                   text.endsWith("ch") || text.endsWith("sh") {
                    return text + "es"
                } else if text.endsWith("y") && !["ay", "ey", "iy", "oy", "uy"].contains(any: { text.endsWith($0) }) {
                    // Words ending in consonant + y, change y to ies
                    return String(text.dropLast()) + "ies"
                } else if text.endsWith("f") {
                    // Words ending in f, change f to ves
                    return String(text.dropLast()) + "ves"
                } else if text.endsWith("fe") {
                    // Words ending in fe, change fe to ves
                    return String(text.dropLast(2)) + "ves"
                } else {
                    return text + "s"
                }
            case .ChineseCN:
                // In Chinese, typically no pluralization by adding suffix
                // Instead, quantity words might be added, but we'll return original text
                return text
            case .Custom(_):
                // Default to English pluralization for custom locales
                return self.getPluralForm(text: text, locale: Locale(language: .EnglishUS))
        }
    }
    
    /// Get source type as string for logging
    private func getSourceType(source: TranslationSource) -> String {
        switch source {
            case .File(_): return "file"
            case .Database(_, _): return "database"
            case .Http(_): return "http"
            case .Embedded: return "embedded"
            case .Custom(_): return "custom"
        }
    }
}

/// Global I18n Manager Instance
public let globalI18nManager: I18nManager = I18nManager()

/// Utility function to get localized text with default parameters
public func localized(key: String, params: HashMap<String, Any>? = None) -> String {
    return globalI18nManager.getText(key: key, locale: globalI18nManager.getCurrentLocale(), params: params)
}

/// Utility function to format numbers in current locale
public func formatNumber(_ number: Double, options: NumberFormatOptions? = None) -> String {
    return globalI18nManager.formatNumber(number: number, locale: globalI18nManager.getCurrentLocale(), format: options)
}

/// Utility function to format dates in current locale
public func formatDate(_ date: DateTime, options: DateFormatOptions? = None) -> String {
    return globalI18nManager.formatDate(date: date, locale: globalI18nManager.getCurrentLocale(), format: options)
}

/// Error for i18n operations
public enum I18nError : Error {
    case translationNotFound(key: String, locale: Locale)
    case localeNotSupported(locale: Locale)
    case invalidTranslationFile(filePath: String, error: String)
    case translationServiceUnavailable
    case invalidParameterCount(expected: Int, actual: Int)
    
    public var message: String {
        switch self {
            case .translationNotFound(let key, let locale):
                return "Translation not found for key '\(key)' in locale \(locale.toString())"
            case .localeNotSupported(let locale):
                return "Locale \(locale.toString()) is not supported"
            case .invalidTranslationFile(let filePath, let error):
                return "Invalid translation file '\(filePath)': \(error)"
            case .translationServiceUnavailable:
                return "Translation service is unavailable"
            case .invalidParameterCount(let expected, let actual):
                return "Expected \(expected) parameters but got \(actual)"
        }
    }
}

/// Localization Support for Error Messages
public class LocalizedErrorMessages {
    private let i18nManager: I18nManager
    
    public init(i18nManager: I18nManager = globalI18nManager) {
        self.i18nManager = i18nManager
    }
    
    /// Get localized connection error message
    public func localizedConnectionError(baseMessage: String) -> String {
        return self.i18nManager.getText(
            key: "error.connection_failed",
            locale: self.i18nManager.getCurrentLocale(),
            params: ["base": baseMessage]
        )
    }
    
    /// Get localized validation error message
    public func localizedValidationError(fieldName: String, value: Any, expectedType: String) -> String {
        return self.i18nManager.getText(
            key: "error.validation_failed",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "fieldName": fieldName,
                "value": String(describing: value),
                "expected": expectedType
            ]
        )
    }
    
    /// Get localized query timeout message
    public func localizedQueryTimeout(duration: Duration, target: Duration) -> String {
        return self.i18nManager.getText(
            key: "error.query_timeout",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "duration": String(duration.milliseconds),
                "target": String(target.milliseconds)
            ]
        )
    }
    
    /// Get localized constraint violation message
    public func localizedConstraintViolation(constraintName: String, details: String) -> String {
        return self.i18nManager.getText(
            key: "error.constraint_violation",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "constraint": constraintName,
                "details": details
            ]
        )
    }
    
    /// Get localized resource not found message
    public func localizedResourceNotFound(resourceName: String, resourceId: String) -> String {
        return self.i18nManager.getText(
            key: "error.resource_not_found",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "resource": resourceName,
                "id": resourceId
            ]
        )
    }
    
    /// Get localized high latency warning
    public func localizedHighLatencyWarning(actual: Duration, target: Duration) -> String {
        return self.i18nManager.getText(
            key: "warning.high_latency",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "actual": String(actual.milliseconds),
                "target": String(target.milliseconds)
            ]
        )
    }
    
    /// Get localized success message for sync operations
    public func localizedSyncSuccess(duration: Duration, recordCount: Int64) -> String {
        return self.i18nManager.getText(
            key: "success.sync_completed",
            locale: self.i18nManager.getCurrentLocale(),
            params: [
                "duration": String(duration.milliseconds),
                "records": String(recordCount)
            ]
        )
    }
    
    /// Get localized operation completion success
    public func localizedOperationSuccess() -> String {
        return self.i18nManager.getText(
            key: "success.operation_completed",
            locale: self.i18nManager.getCurrentLocale()
        )
    }
    
    /// Get localized info message for code generation
    public func localizedCodeGenerationInfo(entityName: String) -> String {
        return self.i18nManager.getText(
            key: "info.generating_code",
            locale: self.i18nManager.getCurrentLocale(),
            params: ["entity": entityName]
        )
    }
    
    /// Get localized success message for code generation
    public func localizedCodeGenerationSuccess(entityCount: Int64) -> String {
        return self.i18nManager.getText(
            key: "success.code_generated",
            locale: self.i18nManager.getCurrentLocale(),
            params: ["count": String(entityCount)]
        )
    }
    
    /// Get localized error message for code generation failure
    public func localizedCodeGenerationError(error: String) -> String {
        return self.i18nManager.getText(
            key: "error.code_generation_failed",
            locale: self.i18nManager.getCurrentLocale(),
            params: ["error": error]
        )
    }
}

/// Alert Statistics for monitoring
public class AlertStats {
    public var totalAlerts: Int64 = 0
    public var activeAlerts: Int64 = 0
    public var acknowledgedAlerts: Int64 = 0
    public var resolvedAlerts: Int64 = 0
    public var infoAlerts: Int64 = 0
    public var warningAlerts: Int64 = 0
    public var alertAlerts: Int64 = 0
    public var criticalAlerts: Int64 = 0
    public var emergencyAlerts: Int64 = 0
    public var latencyAlerts: Int64 = 0
    public var syncFailureAlerts: Int64 = 0
    public var errorRateAlerts: Int64 = 0
    public var throughputAlerts: Int64 = 0
    public var connectionAlerts: Int64 = 0
    public var lastAlertTime: DateTime?
    public var alertRatePerMinute: Double = 0.0
    
    public init() {}
    
    public func getActiveAlertRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.activeAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getResolutionRate() -> Double {
        if self.totalAlerts == 0 { return 0.0 }
        return Double(self.resolvedAlerts) / Double(self.totalAlerts) * 100.0
    }
    
    public func getAlertRatePerMinute() -> Double {
        if let lastTime = self.lastAlertTime {
            let timeSince = DateTime.now().timeIntervalSince(lastTime)
            let minutesSince = max(0.1, timeSince.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minutesSince
        }
        return 0.0
    }
    
    public func getLastAlertTimeAgo() -> Duration? {
        if let lastTime = self.lastAlertTime {
            return DateTime.now().timeIntervalSince(lastTime)
        }
        return None
    }
}

/// Alert Error definitions
public enum AlertError : Error {
    case alertNotFound(id: String)
    case invalidAlertData(details: Array<String>)
    case notificationFailed(destination: String, error: String)
    case configError(message: String)
    
    public var message: String {
        switch self {
            case .alertNotFound(let id):
                return "Alert with ID \(id) not found"
            case .invalidAlertData(let details):
                return "Invalid alert data: \(details.joined(separator: ", "))"
            case .notificationFailed(let destination, let error):
                return "Failed to send notification to \(destination): \(error)"
            case .configError(let message):
                return "Alert configuration error: \(message)"
        }
    }
}

/// Helper function to map alert level to logger level
private func mapAlertLevelToLoggerLevel(_ level: AlertLevel) -> LogLevel {
    switch level {
        case .Info: return .INFO
        case .Warning: return .WARN
        case .Alert: return .ERROR
        case .Critical: return .ERROR
        case .Emergency: return .FATAL
    }
}

/// Check if alert should be subject to cooldown
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldownPeriod: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastAlertTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastAlertTime) < cooldownPeriod
        }
        
        // Update the time for this operation
        lastAlertTimes[operationId] = DateTime.now()
    }
    
    return false
}

/// Update stats for new alert
private func updateStatsForNewAlert(alert: SyncAlert, stats: inout AlertStats) {
    stats.totalAlerts += 1
    stats.activeAlerts += 1
    stats.lastAlertTime = DateTime.now()
    
    switch alert.level {
        case .Info: stats.infoAlerts += 1
        case .Warning: stats.warningAlerts += 1
        case .Alert: stats.alertAlerts += 1
        case .Critical: stats.criticalAlerts += 1
        case .Emergency: stats.emergencyAlerts += 1
    }
    
    switch alert.alertType {
        case .LatencyExceeded: stats.latencyAlerts += 1
        case .SyncFailed, .ConnectionLost: stats.syncFailureAlerts += 1
        case .HighErrorRate: stats.errorRateAlerts += 1
        case .LowThroughput: stats.throughputAlerts += 1
        case .ConnectionIssue: stats.connectionAlerts += 1
        default: break
    }
}

// Private helper methods for creating test schemas
private func createTestUserSchema() -> Schema {
    return Schema(
        name: "UserSchema",
        version: "1.0.0",
        description: "Test schema for documentation generation",
        entities: [
            EntitySchema(
                name: "User",
                description: "Test user entity",
                fields: [
                    FieldSchema(
                        name: "id",
                        type: .Long,
                        isRequired: true,
                        isPrimaryKey: true,
                        description: "Unique identifier for the user"
                    ),
                    FieldSchema(
                        name: "name",
                        type: .String,
                        isRequired: true,
                        maxLength: 100,
                        description: "User's display name"
                    ),
                    FieldSchema(
                        name: "email",
                        type: .String,
                        isRequired: true,
                        isUnique: true,
                        maxLength: 255,
                        description: "User's email address"
                    ),
                    FieldSchema(
                        name: "isActive",
                        type: .Boolean,
                        isRequired: true,
                        defaultValue: true,
                        description: "Whether the user account is active"
                    ),
                    FieldSchema(
                        name: "createdAt",
                        type: .DateTime,
                        isRequired: true,
                        description: "When the user account was created"
                    )
                ],
                primaryKey: ["id"],
                indexes: [
                    IndexSchema(
                        name: "idx_user_email",
                        fields: ["email"],
                        isUnique: true,
                        type: .BTree,
                        description: "Index for unique email addresses"
                    )
                ],
                constraints: [
                    ConstraintSchema(
                        name: "chk_user_email_format",
                        type: .Check,
                        fields: ["email"],
                        expression: "email LIKE '%@%.%'",
                        description: "Ensure email has valid format"
                    )
                ],
                relationships: []
            )
        ],
        enums: [],
        relationships: []
    )
}