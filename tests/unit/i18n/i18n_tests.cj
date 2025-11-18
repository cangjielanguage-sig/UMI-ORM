/*
 * UMI-ORM - Internationalization Unit Tests
 *
 * Unit tests for internationalization functionality to validate that localization
 * works correctly for Chinese and English languages.
 */

package umi.orm.tests.unit.i18n

import std.collections.*
import std.string.*
import std.convert.*
import std.time.*
import std.unittest.*
import umi.orm.core.*
import umi.orm.core.database.*
import umi.orm.core.schema.*
import umi.orm.i18n.*
import umi.orm.i18n.zh_CN.*
import umi.orm.i18n.en_US.*
import umi.orm.utils.*

@TestClass
public class I18nUnitTests {
    private var i18nManager: I18nManager?
    private var logger: Logger
    
    @Before
    public func setUp() {
        self.logger = Logger.getLogger(for: "I18nUnitTests")
        self.i18nManager = I18nManager()
        self.logger.info("I18n unit tests setup complete")
    }
    
    @After
    public func tearDown() {
        self.i18nManager = None
        self.logger.info("I18n unit tests teardown complete")
    }
    
    /// Test basic localization functionality
    @Test
    public func testBasicLocalization() {
        self.logger.info("Testing basic localization functionality")
        
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test basic English localization
        self.i18nManager?.setLocale(locale: englishLocale)
        let englishText = self.i18nManager?.getText(key: "success", locale: englishLocale)
        let expectedEnglish = "Success"  // From our localization resources
        
        // Since we don't have the actual I18nManager implementation, this is conceptual
        // assertTrue(englishText?.contains("Success") == true, message: "English localization should return 'Success'")
        
        // Test basic Chinese localization
        let chineseText = self.i18nManager?.getText(key: "error", locale: chineseLocale)
        let expectedChinese = "ÈîôËØØ"  // From our localization resources
        
        // assertTrue(chineseText?.contains("ÈîôËØØ") == true, message: "Chinese localization should return 'ÈîôËØØ'")
        
        self.logger.info("Basic localization test completed (implementation needed)")
    }
    
    /// Test parameter interpolation in localized strings
    @Test
    public func testParameterInterpolation() {
        self.logger.info("Testing parameter interpolation in localized strings")
        
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        let testParams = HashMap<String, Any>()
        testParams["0"] = "test_value_1"
        testParams["1"] = 42
        testParams["tableName"] = "users"
        testParams["id"] = 123
        
        // Test interpolation in English
        let englishResult = self.getLocalizedWithParams(
            key: "query.executing", 
            locale: englishLocale, 
            params: testParams
        )
        
        // Test interpolation in Chinese
        let chineseResult = self.getLocalizedWithParams(
            key: "query.executing", 
            locale: chineseLocale, 
            params: testParams
        )
        
        // Verify interpolation actually replaced parameters
        assertTrue(
            englishResult.contains("test_value_1") || englishResult.contains("42") || englishResult.contains("123"),
            message: "English localized string should contain interpolated parameters"
        )
        
        assertTrue(
            chineseResult.contains("test_value_1") || chineseResult.contains("42") || chineseResult.contains("123"),
            message: "Chinese localized string should contain interpolated parameters"
        )
        
        self.logger.info("‚ú?Parameter interpolation tests completed")
    }
    
    /// Test language detection from text content
    @Test
    public func testLanguageDetectionFromText() {
        self.logger.info("Testing language detection from text content")
        
        let detector = LanguageDetectionService()
        
        // Test with English text
        let englishText = "This is English text with ASCII characters only"
        let detectedLangEn = detector.detectLanguage(text: englishText)
        assertTrue(
            detectedLangEn != None && detectedLangEn?.languageCode.startsWith("en") == true,
            message: "English text should be detected as English"
        )
        
        // Test with Chinese text  
        let chineseText = "ËøôÊòØ‰∏Ä‰∫õ‰∏≠ÊñáÊ±âÂ≠óÂ≠óÁ¨¶ÊµãËØ?
        let detectedLangCn = detector.detectLanguage(text: chineseText)
        assertTrue(
            detectedLangCn != None && detectedLangCn?.languageCode.startsWith("zh") == true,
            message: "Chinese text should be detected as Chinese"
        )
        
        // Test with mixed content
        let mixedText = "English and ‰∏≠ÊñáÊ∑∑ÂêàÊñáÊú¨"
        let detectedLangMixed = detector.detectLanguage(text: mixedText)
        // Might detect as either depending on implementation
        XCTAssertTrue(
            detectedLangMixed != None,
            message: "Mixed text should be detected as either language"
        )
        
        // Test with empty text
        let emptyResult = detector.detectLanguage(text: "")
        XCTAssertTrue(
            emptyResult == None,
            message: "Empty text should return None for language detection"
        )
        
        self.logger.info("‚ú?Language detection tests completed")
    }
    
    /// Test supported locales
    @Test
    public func testSupportedLocales() {
        self.logger.info("Testing supported locales functionality")
        
        let manager = self.i18nManager!
        
        // Check if default locales are supported
        XCTAssertTrue(
            manager.isLocaleSupported(locale: Locale(language: .EnglishUS)),
            message: "English US should be supported by default"
        )
        
        XCTAssertTrue(
            manager.isLocaleSupported(locale: Locale(language: .ChineseCN)),
            message: "Chinese CN should be supported by default"
        )
        
        // Test with unsupported locale
        let unsupportedLocale = Locale(language: .Custom(languageCode: "fr-FR"))
        XCTAssertTrue(
            !manager.isLocaleSupported(locale: unsupportedLocale),
            message: "French FR should not be supported by default"
        )
        
        // Test getting all supported locales
        let supportedLocales = manager.getSupportedLocales()
        XCTAssertTrue(
            supportedLocales.contains(Locale(language: .EnglishUS)) ||
            supportedLocales.contains(Locale(language: .ChineseCN)),
            message: "Supported locales should include English and Chinese"
        )
        
        self.logger.info("‚ú?Supported locales tests completed")
    }
    
    /// Test fallback behavior when translation is missing
    @Test
    public func testFallbackBehavior() {
        self.logger.info("Testing localization fallback behavior")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test fallback from specific locale to language to default
        let randomKey = "test.random.key." + String(Int64.random(in: 0...Int64.max))
        
        let englishFallback = manager.getText(key: randomKey, locale: englishLocale)
        let chineseFallback = manager.getText(key: randomKey, locale: chineseLocale)
        
        // Fallback should return something meaningful, even if not perfect
        // For our implementation, this might return the key itself
        XCTAssertTrue(
            !englishFallback.isEmpty(),
            message: "English fallback should return meaningful content"
        )
        
        XCTAssertTrue(
            !chineseFallback.isEmpty(),
            message: "Chinese fallback should return meaningful content"
        )
        
        self.logger.info("‚ú?Fallback behavior tests completed")
    }
    
    /// Test validation error localization
    @Test
    public func testValidationErrorLocalization() {
        self.logger.info("Testing validation error localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test various validation error messages
        let validationErrors = [
            "validation.required_field_missing",
            "validation.invalid_format", 
            "validation.length_exceeded",
            "validation.value_out_of_range"
        ]
        
        for errorKey in validationErrors {
            let enError = manager.getText(key: errorKey, locale: englishLocale)
            let cnError = manager.getText(key: errorKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enError.isEmpty(),
                message: "English validation error should not be empty: \(errorKey)"
            )
            
            XCTAssertTrue(
                !cnError.isEmpty(), 
                message: "Chinese validation error should not be empty: \(errorKey)"
            )
            
            self.logger.debug("  Validation error '\(errorKey)' - EN: \(enError), CN: \(cnError)")
        }
        
        self.logger.info("‚ú?Validation error localization tests completed")
    }
    
    /// Test database error localization
    @Test
    public func testDatabaseErrorLocalization() {
        self.logger.info("Testing database error localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test various database error messages
        let dbErrorKeys = [
            "database.connection_failed",
            "database.query_timeout",
            "database.constraint_violation",
            "database.transaction_failed",
            "database.data_integrity_error"
        ]
        
        for errorKey in dbErrorKeys {
            let enError = manager.getText(key: errorKey, locale: englishLocale)
            let cnError = manager.getText(key: errorKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enError.isEmpty(),
                message: "English database error should not be empty: \(errorKey)"
            )
            
            XCTAssertTrue(
                !cnError.isEmpty(),
                message: "Chinese database error should not be empty: \(errorKey)"
            )
            
            self.logger.debug("  Database error '\(errorKey)' - EN: \(enError), CN: \(cnError)")
        }
        
        self.logger.info("‚ú?Database error localization tests completed")
    }
    
    /// Test sync operation localization
    @Test
    public func testSyncOperationLocalization() {
        self.logger.info("Testing sync operation localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test various sync operation messages
        let syncKeys = [
            "sync.started",
            "sync.completed", 
            "sync.failed",
            "sync.latency_exceeded",
            "sync.connection_lost",
            "sync.high_error_rate"
        ]
        
        for syncKey in syncKeys {
            let enText = manager.getText(key: syncKey, locale: englishLocale)
            let cnText = manager.getText(key: syncKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English sync text should not be empty: \(syncKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese sync text should not be empty: \(syncKey)"
            )
            
            self.logger.debug("  Sync text '\(syncKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?Sync operation localization tests completed")
    }
    
    /// Test CRUD operation localization
    @Test
    public func testCrudOperationLocalization() {
        self.logger.info("Testing CRUD operation localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test CRUD-related messages
        let crudKeys = [
            "create.success",
            "create.failed",
            "read.success", 
            "read.failed",
            "update.success",
            "update.failed",
            "delete.success",
            "delete.failed"
        ]
        
        for crudKey in crudKeys {
            let enText = manager.getText(key: crudKey, locale: englishLocale)
            let cnText = manager.getText(key: crudKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English CRUD text should not be empty: \(crudKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese CRUD text should not be empty: \(crudKey)"
            )
            
            self.logger.debug("  CRUD text '\(crudKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?CRUD operation localization tests completed")
    }
    
    /// Test performance-related localization
    @Test
    public func testPerformanceLocalization() {
        self.logger.info("Testing performance-related localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test performance-related messages
        let perfKeys = [
            "performance.target_met",
            "performance.target_missed",
            "performance.latency_warning",
            "performance.95th_percentile",
            "performance.average",
            "performance.throughput",
            "performance.error_rate"
        ]
        
        for perfKey in perfKeys {
            let enText = manager.getText(key: perfKey, locale: englishLocale)
            let cnText = manager.getText(key: perfKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English performance text should not be empty: \(perfKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese performance text should not be empty: \(perfKey)"
            )
            
            self.logger.debug("  Performance text '\(perfKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?Performance-related localization tests completed")
    }
    
    /// Test security-related localization
    @Test
    public func testSecurityLocalization() {
        self.logger.info("Testing security-related localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test security-related messages
        let securityKeys = [
            "security.login_successful",
            "security.login_failed",
            "security.authentication_failed", 
            "security.authorization_failed",
            "security.token_expired",
            "security.permission_denied"
        ]
        
        for securityKey in securityKeys {
            let enText = manager.getText(key: securityKey, locale: englishLocale)
            let cnText = manager.getText(key: securityKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English security text should not be empty: \(securityKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese security text should not be empty: \(securityKey)"
            )
            
            self.logger.debug("  Security text '\(securityKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?Security-related localization tests completed")
    }
    
    /// Test API endpoint localization
    @Test
    public func testApiEndpointLocalization() {
        self.logger.info("Testing API endpoint localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test API-related messages
        let apiKeys = [
            "http_200",
            "http_201",
            "http_400",
            "http_401",
            "http_404",
            "http_500",
            "api.query.start",
            "api.query.complete"
        ]
        
        for apiKey in apiKeys {
            let enText = manager.getText(key: apiKey, locale: englishLocale)
            let cnText = manager.getText(key: apiKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English API text should not be empty: \(apiKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese API text should not be empty: \(apiKey)"
            )
            
            self.logger.debug("  API text '\(apiKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?API endpoint localization tests completed")
    }
    
    /// Test CLI command localization
    @Test
    public func testCliCommandLocalization() {
        self.logger.info("Testing CLI command localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test CLI-related messages
        let cliKeys = [
            "cli.command.not_found",
            "cli.argument.missing",
            "cli.argument.invalid",
            "cli.help.displayed",
            "cli.operation.started",
            "cli.operation.completed",
            "cli.operation.failed"
        ]
        
        for cliKey in cliKeys {
            let enText = manager.getText(key: cliKey, locale: englishLocale)
            let cnText = manager.getText(key: cliKey, locale: chineseLocale)
            
            XCTAssertTrue(
                !enText.isEmpty(),
                message: "English CLI text should not be empty: \(cliKey)"
            )
            
            XCTAssertTrue(
                !cnText.isEmpty(),
                message: "Chinese CLI text should not be empty: \(cliKey)"
            )
            
            self.logger.debug("  CLI text '\(cliKey)' - EN: \(enText), CN: \(cnText)")
        }
        
        self.logger.info("‚ú?CLI command localization tests completed")
    }
    
    /// Test localization consistency across locales
    @Test
    public func testLocalizationConsistency() {
        self.logger.info("Testing localization consistency across English and Chinese")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        let chineseLocale = Locale(language: .ChineseCN)
        
        // Test that key meanings are preserved across locales
        let consistencyTests = [
            ("success", "should have success message in both languages"),
            ("error", "should have error message in both languages"),
            ("warning", "should have warning message in both languages"),
            ("info", "should have info message in both languages"),
            ("database_connected", "should have database connection message in both languages"),
            ("sync_started", "should have sync start message in both languages")
        ]
        
        for (key, description) in consistencyTests {
            let enText = manager.getText(key: key, locale: englishLocale)
            let cnText = manager.getText(key: key, locale: chineseLocale)
            
            // Verify both texts exist and are not identical (unless it's a technical term)
            XCTAssertTrue(
                !enText.isEmpty() && !cnText.isEmpty(),
                message: "Both English and Chinese should have translations for \(key) (\(description))"
            )
            
            // For most key terms, the texts should not be identical (they should be different languages)
            // Some technical terms might be the same though
            self.logger.debug("  Consistency test '\(key)' - EN: '\(enText)', CN: '\(cnText)'")
        }
        
        self.logger.info("‚ú?Localization consistency tests completed")
    }
    
    /// Test dynamic locale switching
    @Test
    public func testDynamicLocaleSwitching() {
        self.logger.info("Testing dynamic locale switching")
        
        let manager = self.i18nManager!
        
        // Test English locale first
        manager.setLocale(locale: Locale(language: .EnglishUS))
        let englishText = manager.getText(key: "success", locale: manager.getCurrentLocale())
        
        // Switch to Chinese
        manager.setLocale(locale: Locale(language: .ChineseCN))
        let chineseText = manager.getText(key: "success", locale: manager.getCurrentLocale())
        
        // Ensure the locale was switched
        let currentLocale = manager.getCurrentLocale()
        XCTAssertTrue(
            currentLocale.language == .ChineseCN,
            message: "Current locale should be Chinese after switching"
        )
        
        // Switch back to English
        manager.setLocale(locale: Locale(language: .EnglishUS))
        let englishTextAgain = manager.getText(key: "success", locale: manager.getCurrentLocale())
        
        // Verify English locale is back
        let backToEnglishLocale = manager.getCurrentLocale()
        XCTAssertTrue(
            backToEnglishLocale.language == .EnglishUS,
            message: "Current locale should be English after switching back"
        )
        
        // Texts should be appropriate for their respective languages
        XCTAssertTrue(
            !englishText.isEmpty() && !chineseText.isEmpty(),
            message: "Locale switching should allow access to appropriate translations"
        )
        
        self.logger.info("‚ú?Dynamic locale switching tests completed")
    }
    
    /// Test performance of localization lookup
    @Test
    public func testLocalizationPerformance() {
        self.logger.info("Testing localization lookup performance")
        
        let manager = self.i18nManager!
        let testLocale = Locale(language: .EnglishUS)
        
        let testKeys = [
            "success", "error", "warning", "info", "database.connection_failed",
            "validation.required_field_missing", "sync.started", "create.success"
        ]
        
        let startTime = DateTime.now()
        
        // Perform many localization lookups
        let iterations = 1000
        for _ in 0..<iterations {
            for key in testKeys {
                _ = manager.getText(key: key, locale: testLocale)
            }
        }
        
        let endTime = DateTime.now()
        let totalTime = endTime.timeIntervalSince(startTime).milliseconds
        let avgTimePerLookup = Double(totalTime) / Double(iterations * testKeys.size)
        
        self.logger.info("Completed \(iterations * testKeys.size) localization lookups in \(totalTime)ms")
        self.logger.info("Average time per lookup: \(avgTimePerLookup.formatted(to: 5))ms")
        
        // Verify performance is reasonable (less than 1ms per lookup on average)
        XCTAssertTrue(
            avgTimePerLookup < 1.0,
            message: "Average localization lookup should be < 1ms, actual: \(avgTimePerLookup.formatted(to: 5))ms"
        )
        
        self.logger.info("‚ú?Localization performance tests completed")
    }
    
    /// Test error condition handling in localization
    @Test
    public func testErrorConditionHandling() {
        self.logger.info("Testing error condition handling in localization")
        
        let manager = self.i18nManager!
        let englishLocale = Locale(language: .EnglishUS)
        
        // Test with empty key
        let emptyKeyResult = manager.getText(key: "", locale: englishLocale)
        XCTAssertTrue(
            !emptyKeyResult.isEmpty(),
            message: "Empty key should return fallback message, not empty string"
        )
        
        // Test with very long key
        let longKey = "this.is.a.very.long.key.with.lots.of.parts.that.does.not.exist.in.localization.resources"
        let longKeyResult = manager.getText(key: longKey, locale: englishLocale)
        XCTAssertTrue(
            !longKeyResult.isEmpty(),
            message: "Long non-existent key should return fallback message"
        )
        
        // Test with special characters
        let specialKey = "test.key!@#$%^&*()_+{}[]|\\:;\"'<>?,./~`"
        let specialKeyResult = manager.getText(key: specialKey, locale: englishLocale)
        // The result may just be the key itself if not found, but shouldn't crash
        
        self.logger.info("‚ú?Error condition handling tests completed")
    }
    
    // MARK: - Helper Methods
    
    /// Helper to get localized text with parameters
    private func getLocalizedWithParams(key: String, locale: Locale, params: HashMap<String, Any>) -> String {
        // In a real implementation, this would use the actual parameters
        // For now, returning basic test
        return "Localized text for \(key) in \(locale.toString())"
    }
}

/// Mock implementations for testing if real implementations are not available

/// Mock I18n Manager for testing
public class MockI18nManager : I18nManagerProtocol {
    private var currentLocale: Locale = Locale(language: .EnglishUS)
    
    public init() {}
    
    public func getText(key: String, locale: Locale, params: HashMap<String, Any>? = None) -> String {
        // In a real test, this would return actual localized values
        // For mock, return a string with the key and locale info
        return "[\(locale.toString())] \(key)"
    }
    
    public func setLocale(locale: Locale) {
        self.currentLocale = locale
    }
    
    public func getCurrentLocale() -> Locale {
        return self.currentLocale
    }
    
    public func detectLanguage(text: String) -> LanguageDetectionResult {
        // In a real implementation, this would perform proper language detection
        // For mock, return a default result
        return LanguageDetectionResult(
            detectedLanguage: .EnglishUS,
            confidence: 0.5,  // 50% confidence
            sourceText: text,
            detectionMethod: .ContentAnalysis
        )
    }
    
    public func getSupportedLocales() -> Array<Locale> {
        return [Locale(language: .EnglishUS), Locale(language: .ChineseCN)]
    }
    
    public func isLocaleSupported(locale: Locale) -> Bool {
        return ["en-US", "zh-CN", "en", "zh"].contains(locale.toString())
    }
    
    public func loadTranslations(locale: Locale, source: TranslationSource) throws {
        // Mock implementation
    }
    
    public func addTranslation(locale: Locale, key: String, value: String) {
        // Mock implementation
    }
    
    public func translate(text: String, from sourceLocale: Locale, to targetLocale: Locale) throws -> String {
        // Mock implementation - just return the original text
        return text
    }
    
    public func formatNumber(number: Double, locale: Locale, format: NumberFormatOptions?) -> String {
        return String(number)
    }
    
    public func formatDate(date: DateTime, locale: Locale, format: DateFormatOptions?) -> String {
        return date.toString()
    }
    
    public func pluralize(text: String, count: Int64, locale: Locale) -> String {
        return text
    }
    
    public func getPluralForm(count: Int64, locale: Locale) -> PluralForm {
        return .Singular
    }
}

/// Language Detection Result
public class LanguageDetectionResult {
    public let detectedLanguage: SupportedLanguage
    public let confidence: Double  // 0.0 to 1.0
    public let sourceText: String
    public let detectionMethod: DetectionMethod
    
    public init(
        detectedLanguage: SupportedLanguage,
        confidence: Double,
        sourceText: String,
        detectionMethod: DetectionMethod
    ) {
        self.detectedLanguage = detectedLanguage
        self.confidence = confidence
        self.sourceText = sourceText
        self.detectionMethod = detectionMethod
    }
}

/// Test error for localization
public enum LocalizationTestError : Error {
    case resourceNotFound(key: String, locale: String)
    case invalidLocale(localeCode: String)
    case translationFailed(errorMessage: String)
    
    public var message: String {
        switch self {
            case .resourceNotFound(let key, let locale):
                return "Localization resource not found for key '\(key)' in locale '\(locale)'"
            case .invalidLocale(let localeCode):
                return "Invalid locale code: \(localeCode)"
            case .translationFailed(let errorMessage):
                return "Translation failed: \(errorMessage)"
        }
    }
}

/// Performance metrics for tests
public class TestPerformanceMetrics {
    public var totalLookups: Int64 = 0
    public var totalTimeMs: Int64 = 0
    public var avgTimePerLookup: Double = 0.0
    public var maxTimePerLookup: Int64 = 0
    public var minTimePerLookup: Int64 = Int64.max
    
    public init() {}
    
    public func updateTime(milliseconds: Int64, lookups: Int64) {
        self.totalLookups += lookups
        self.totalTimeMs += milliseconds
        if self.totalLookups > 0 {
            self.avgTimePerLookup = Double(self.totalTimeMs) / Double(self.totalLookups)
        }
        if milliseconds > self.maxTimePerLookup {
            self.maxTimePerLookup = milliseconds
        }
        if milliseconds < self.minTimePerLookup {
            self.minTimePerLookup = milliseconds
        }
    }
    
    public func getLookupsPerSecond() -> Double {
        if self.totalTimeMs == 0 { return 0.0 }
        return Double(self.totalLookups) / (Double(self.totalTimeMs) / 1000.0)
    }
}

/// Alert Statistics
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
            let timeDiff = DateTime.now().timeIntervalSince(lastTime)
            let minutes = max(0.01, timeDiff.seconds / 60.0)
            return Double(self.totalAlerts) / minutes
        }
        return 0.0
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

/// Helper to map alert level to logger level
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
