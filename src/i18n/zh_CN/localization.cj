/*
 * UMI-ORM - Chinese Localization Resources (zh-CN)
 *
 * Localization resources for all user-facing messages in Chinese (Simplified).
 * Contains translations for error messages, success messages, and UI elements.
 */

package umi.orm.i18n.zh_cn

import std.collections.HashMap
import std.string.String
import std.convert.Int
import std.convert.Double
import umi.orm.i18n.I18nManager
import umi.orm.i18n.Locale
import umi.orm.i18n.TranslationSource
import umi.orm.i18n.NumberFormatOptions
import umi.orm.i18n.DateFormatOptions
import umi.orm.i18n.PluralForm
import umi.orm.i18n.AlertLevel
import umi.orm.i18n.SyncAlert
import umi.orm.i18n.Duration
import umi.orm.i18n.DateTime

/// Chinese Localization Resources for User-Facing Messages
public class ZhCnLocalizationResources {
    public static func getTranslations() -> HashMap<String, String> {
        var translations = HashMap<String, String>()
        
        // General messages
        translations["welcome_message"] = "欢迎使用UMI-ORM - AI驱动的通用模型接口ORM"
        translations["success"] = "成功"
        translations["error"] = "错误"
        translations["warning"] = "警告"
        translations["info"] = "信息"
        translations["critical"] = "严重"
        translations["emergency"] = "紧急"
        
        // Database related messages
        translations["database_connected"] = "数据库连接成功"
        translations["database_disconnected"] = "数据库断开连接"
        translations["connection_error"] = "数据库连接错误"
        translations["connection_failed"] = "连接数据库失败"
        translations["query_executed"] = "查询执行成功"
        translations["query_failed"] = "查询执行失败"
        translations["transaction_started"] = "事务已开始"
        translations["transaction_committed"] = "事务已提交"
        translations["transaction_rolled_back"] = "事务已回滚"
        
        // Schema related messages
        translations["schema_loaded"] = "模式加载成功"
        translations["schema_validated"] = "模式验证通过"
        translations["schema_invalid"] = "模式验证失败"
        translations["schema_processing"] = "正在处理模式定义"
        translations["invalid_schema_format"] = "无效的模式格式"
        translations["missing_required_field"] = "缺少必填字段"
        translations["field_validation_error"] = "字段验证错误"
        translations["constraint_violation"] = "违反约束条件"
        
        // CRUD operation messages
        translations["create_success"] = "创建成功"
        translations["create_failed"] = "创建失败"
        translations["read_success"] = "读取成功"
        translations["read_failed"] = "读取失败"
        translations["update_success"] = "更新成功"
        translations["update_failed"] = "更新失败"
        translations["delete_success"] = "删除成功"
        translations["delete_failed"] = "删除失败"
        
        // Sync operation messages
        translations["sync_started"] = "同步操作已开始"
        translations["sync_completed"] = "同步操作已完成"
        translations["sync_failed"] = "同步操作失败"
        translations["sync_cancelled"] = "同步操作已取消"
        translations["sync_in_progress"] = "同步进行中"
        translations["sync_paused"] = "同步已暂停"
        translations["sync_resumed"] = "同步已恢复"
        translations["sync_consistency_error"] = "同步一致性错误"
        translations["sync_latency_exceeded"] = "同步延迟超标"
        translations["sync_connection_lost"] = "同步连接丢失"
        translations["sync_high_error_rate"] = "同步错误率过高"
        translations["sync_low_throughput"] = "同步吞吐量过低"
        
        // Error messages
        translations["error.invalid_parameter"] = "参数无效: $(0)"
        translations["error.record_not_found"] = "找不到记录: $(0)=$(1)"
        translations["error.database_unavailable"] = "数据库不可用"
        translations["error.timeout"] = "操作超时: $(0)毫秒"
        translations["error.permission_denied"] = "权限被拒绝"
        translations["error.insufficient_privileges"] = "权限不足"
        translations["error.validation_failed"] = "验证失败: $(0)"
        translations["error.connection_refused"] = "连接被拒绝"
        translations["error.invalid_credentials"] = "凭证无效"
        translations["error.not_authenticated"] = "未经过身份验证"
        translations["error.not_authorized"] = "未授权访问"
        
        // Performance related messages
        translations["performance.target_met"] = "性能目标达成"
        translations["performance.target_missed"] = "性能目标未达成"
        translations["performance.latency_warning"] = "性能延迟警告: 当前$(0)毫秒，目标$(1)毫秒"
        translations["performance.95th_percentile"] = "95百分位延迟: $(0)毫秒"
        translations["performance.99th_percentile"] = "99百分位延迟: $(0)毫秒"
        translations["performance.average"] = "平均延迟: $(0)毫秒"
        translations["performance.throughput"] = "吞吐量: $(0)操作/秒"
        translations["performance.error_rate"] = "错误率: $(0)%"
        translations["performance.sla_compliant"] = "$(0)%的同步操作在$(1)秒内完成，满足服务等级协议"
        translations["performance.sla_violated"] = "服务等级协议被违反: 只有$(0)%的同步操作在$(1)秒内完成"
        
        // Configuration messages
        translations["config.loaded"] = "配置已加载: $(0)"
        translations["config.saved"] = "配置已保存: $(0)"
        translations["config.validation_error"] = "配置验证错误: $(0)"
        translations["config.missing_value"] = "配置值缺失: $(0)"
        translations["config.invalid_value"] = "配置值无效: $(0)=$(1)"
        translations["config.applied"] = "配置已应用"
        translations["config.reloaded"] = "配置已重新加载"
        translations["config.reset"] = "配置已重置为默认值"
        
        // Security messages
        translations["security.login_successful"] = "登录成功"
        translations["security.login_failed"] = "登录失败"
        translations["security.authentication_failed"] = "身份验证失败"
        translations["security.authorization_failed"] = "授权失败"
        translations["security.token_expired"] = "令牌已过期"
        translations["security.token_invalid"] = "令牌无效"
        translations["security.token_generated"] = "令牌已生成"
        translations["security.token_refreshed"] = "令牌已刷新"
        translations["security.user_locked"] = "用户账户已锁定，直到$(0)"
        translations["security.account_inactive"] = "账户未激活"
        translations["security.password_changed"] = "密码已更改"
        translations["security.password_reset_requested"] = "密码重置请求已提交"
        translations["security.two_factor_enabled"] = "双因素认证已启用"
        
        // Query messages
        translations["query.building"] = "正在构建查询"
        translations["query.executing"] = "正在执行查询"
        translations["query.completed"] = "查询完成，返回$(0)条记录"
        translations["query.no_results"] = "查询无结果"
        translations["query.invalid_syntax"] = "查询语法无效: $(0)"
        translations["query.too_slow"] = "查询太慢，当前$(0)毫秒，阈值$(1)毫秒"
        translations["query.optimized"] = "查询已优化"
        translations["query.caching_enabled"] = "查询缓存已启用"
        translations["query.caching_disabled"] = "查询缓存已禁用"
        
        return translations
    }
    
    /// Get error message translations
    public static func getErrorTranslations() -> HashMap<String, String> {
        var errorTranslations = HashMap<String, String>()
        
        // Common error codes
        errorTranslations["ERR_0001"] = "数据库连接失败"
        errorTranslations["ERR_0002"] = "查询执行超时"
        errorTranslations["ERR_0003"] = "验证失败 - 非法数据格式"
        errorTranslations["ERR_0004"] = "权限不足 - 无法访问此资源"
        errorTranslations["ERR_0005"] = "记录不存在"
        errorTranslations["ERR_0006"] = "数据库约束违反"
        errorTranslations["ERR_0007"] = "同步操作失败"
        errorTranslations["ERR_0008"] = "配置错误"
        errorTranslations["ERR_0009"] = "网络连接错误"
        errorTranslations["ERR_0010"] = "认证失败"
        errorTranslations["ERR_0011"] = "资源耗尽"
        errorTranslations["ERR_0012"] = "请求频率过高"
        errorTranslations["ERR_0013"] = "会话已过期"
        errorTranslations["ERR_0014"] = "操作冲突"
        errorTranslations["ERR_0015"] = "数据完整性错误"
        errorTranslations["ERR_0016"] = "磁盘空间不足"
        errorTranslations["ERR_0017"] = "内存不足"
        errorTranslations["ERR_0018"] = "并发冲突"
        errorTranslations["ERR_0019"] = "连接池已满"
        errorTranslations["ERR_0020"] = "服务器繁忙"
        
        // Error categories
        errorTranslations["database_error"] = "数据库错误"
        errorTranslations["network_error"] = "网络错误" 
        errorTranslations["validation_error"] = "验证错误"
        errorTranslations["authentication_error"] = "认证错误"
        errorTranslations["authorization_error"] = "授权错误"
        errorTranslations["sync_error"] = "同步错误"
        errorTranslations["performance_error"] = "性能错误"
        errorTranslations["configuration_error"] = "配置错误"
        errorTranslations["resource_error"] = "资源错误"
        errorTranslations["consistency_error"] = "一致性错误"
        
        return errorTranslations
    }
    
    /// Get field-specific error translations
    public static func getFieldErrorTranslations() -> HashMap<String, String> {
        var fieldErrorTranslations = HashMap<String, String>()
        
        // Common field validation errors
        fieldErrorTranslations["required_field_missing"] = "必填字段'$(0)'缺失"
        fieldErrorTranslations["invalid_email_format"] = "电子邮件格式无效: '$(0)'"
        fieldErrorTranslations["invalid_url_format"] = "URL格式无效: '$(0)'"
        fieldErrorTranslations["value_too_long"] = "字段'$(0)'的值太长，最大长度为$(1)字符"
        fieldErrorTranslations["value_too_short"] = "字段'$(0)'的值太短，最少需要$(1)字符"
        fieldErrorTranslations["invalid_number"] = "字段'$(0)'需要有效的数字，收到: '$(1)'"
        fieldErrorTranslations["number_out_of_range"] = "字段'$(0)'的数值超出范围，应在$(1)至$(2)之间，收到: $(3)"
        fieldErrorTranslations["invalid_boolean"] = "字段'$(0)'需要布尔值，收到: '$(1)'"
        fieldErrorTranslations["invalid_datetime"] = "字段'$(0)'需要有效的日期时间格式，收到: '$(1)'"
        fieldErrorTranslations["value_not_unique"] = "字段'$(0)'的值不唯一，已存在: '$(1)'"
        fieldErrorTranslations["foreign_key_violation"] = "外键约束违反: 字段'$(0)'引用的值不存在于$(1)表中"
        fieldErrorTranslations["not_null_violation"] = "字段'$(0)'不能为空"
        fieldErrorTranslations["check_constraint_violation"] = "检查约束违反: $(0)"
        
        return fieldErrorTranslations
    }
    
    /// Get API specific translations
    public static func getApiTranslations() -> HashMap<String, String> {
        var apiTranslations = HashMap<String, String>()
        
        // HTTP status code messages
        apiTranslations["http_200"] = "请求成功"
        apiTranslations["http_201"] = "创建成功" 
        apiTranslations["http_204"] = "删除成功或内容为空"
        apiTranslations["http_400"] = "请求参数错误"
        apiTranslations["http_401"] = "未授权访问"
        apiTranslations["http_403"] = "禁止访问"
        apiTranslations["http_404"] = "资源未找到"
        apiTranslations["http_409"] = "资源冲突"
        apiTranslations["http_422"] = "数据验证错误"
        apiTranslations["http_429"] = "请求频率过高"
        apiTranslations["http_500"] = "服务器内部错误"
        apiTranslations["http_502"] = "网关错误"
        apiTranslations["http_503"] = "服务不可用"
        apiTranslations["http_504"] = "请求超时"
        
        // API operation messages
        apiTranslations["api.query.start"] = "开始执行查询操作"
        apiTranslations["api.query.complete"] = "查询操作完成，耗时$(0)毫秒"
        apiTranslations["api.insert.start"] = "开始执行插入操作"
        apiTranslations["api.insert.complete"] = "插入操作完成，影响$(0)行，耗时$(1)毫秒"
        apiTranslations["api.update.start"] = "开始执行更新操作"
        apiTranslations["api.update.complete"] = "更新操作完成，影响$(0)行，耗时$(1)毫秒"
        apiTranslations["api.delete.start"] = "开始执行删除操作"
        apiTranslations["api.delete.complete"] = "删除操作完成，影响$(0)行，耗时$(1)毫秒"
        apiTranslations["api.batch.start"] = "开始执行批量操作"
        apiTranslations["api.batch.complete"] = "批量操作完成，处理$(0)项，耗时$(1)毫秒"
        
        // API performance messages
        apiTranslations["api.performance.warning"] = "API性能警告: 操作耗时$(0)毫秒，超过阈值$(1)毫秒"
        apiTranslations["api.performance.critical"] = "API性能严重警告: 操作耗时$(0)毫秒，严重超过目标$(1)毫秒"
        apiTranslations["api.performance.optimized"] = "API操作性能已优化"
        
        return apiTranslations
    }
    
    /// Get CLI specific translations
    public static func getCliTranslations() -> HashMap<String, String> {
        var cliTranslations = HashMap<String, String>()
        
        // CLI command messages
        cliTranslations["cli.command.not_found"] = "未找到命令: $(0)"
        cliTranslations["cli.argument.missing"] = "缺少必需参数: $(0)"
        cliTranslations["cli.argument.invalid"] = "参数无效: $(0)=$(1)"
        cliTranslations["cli.option.invalid"] = "选项无效: $(0)"
        cliTranslations["cli.help.displayed"] = "显示帮助信息"
        cliTranslations["cli.config.loaded"] = "配置已从$(0)加载"
        cliTranslations["cli.config.saved"] = "配置已保存到$(0)"
        cliTranslations["cli.operation.started"] = "启动操作: $(0)"
        cliTranslations["cli.operation.completed"] = "操作完成: $(0)，耗时$(1)毫秒"
        cliTranslations["cli.operation.failed"] = "操作失败: $(0)，原因: $(1)"
        
        // Command-specific messages
        cliTranslations["cli.schema.init.start"] = "正在初始化模式项目..."
        cliTranslations["cli.schema.init.complete"] = "模式项目已成功初始化: $(0)"
        cliTranslations["cli.schema.validate.start"] = "正在验证模式..."
        cliTranslations["cli.schema.validate.success"] = "模式验证通过"
        cliTranslations["cli.schema.validate.failure"] = "模式验证失败，发现$(0)个错误"
        cliTranslations["cli.schema.generate.start"] = "开始生成代码..."
        cliTranslations["cli.schema.generate.complete"] = "代码生成完成，创建$(0)个文件"
        cliTranslations["cli.query.execute.start"] = "开始执行查询..."
        cliTranslations["cli.query.execute.complete"] = "查询执行完成，返回$(0)条记录"
        cliTranslations["cli.sync.start"] = "开始数据同步..."
        cliTranslations["cli.sync.complete"] = "数据同步完成，处理$(0)条记录"
        cliTranslations["cli.sync.failed"] = "数据同步失败: $(0)"
        
        return cliTranslations
    }
    
    /// Get data type translations
    public static func getDataTypeTranslations() -> HashMap<String, String> {
        var typeTranslations = HashMap<String, String>()
        
        typeTranslations["string"] = "字符串"
        typeTranslations["integer"] = "整数"
        typeTranslations["long"] = "长整型"
        typeTranslations["float"] = "浮点数"
        typeTranslations["double"] = "双精度"
        typeTranslations["boolean"] = "布尔值"
        typeTranslations["datetime"] = "日期时间"
        typeTranslations["date"] = "日期"
        typeTranslations["time"] = "时间"
        typeTranslations["uuid"] = "UUID"
        typeTranslations["binary"] = "二进制"
        typeTranslations["json"] = "JSON"
        typeTranslations["array"] = "数组"
        typeTranslations["map"] = "映射"
        typeTranslations["text"] = "文本"
        
        return typeTranslations
    }
    
    /// Get relationship type translations
    public static func getRelationshipTranslations() -> HashMap<String, String> {
        var relTranslations = HashMap<String, String>()
        
        relTranslations["one_to_one"] = "一对一"
        relTranslations["one_to_many"] = "一对多"
        relTranslations["many_to_one"] = "多对一"
        relTranslations["many_to_many"] = "多对多"
        relTranslations["parent_child"] = "父子关系"
        relTranslations["has_one"] = "拥有一条"
        relTranslations["has_many"] = "拥有多条"
        relTranslations["belongs_to"] = "属于"
        
        return relTranslations
    }
    
    /// Get comparison operator translations
    public static func getComparisonOperatorTranslations() -> HashMap<String, String> {
        var opTranslations = HashMap<String, String>()
        
        opTranslations["equals"] = "等于"
        opTranslations["not_equals"] = "不等于"
        opTranslations["greater_than"] = "大于"
        opTranslations["greater_than_or_equal"] = "大于等于"
        opTranslations["less_than"] = "小于"
        opTranslations["less_than_or_equal"] = "小于等于"
        opTranslations["like"] = "相似"
        opTranslations["ilike"] = "忽略大小写相似"
        opTranslations["in"] = "在列表中"
        opTranslations["not_in"] = "不在列表中"
        opTranslations["is_null"] = "为空"
        opTranslations["is_not_null"] = "不为空"
        opTranslations["between"] = "在区间内"
        opTranslations["exists"] = "存在"
        opTranslations["not_exists"] = "不存在"
        
        return opTranslations
    }
}

/// Alert Statistics for tracking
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
            let minutesDiff = max(0.001, timeDiff.seconds / 60.0)  // Avoid division by zero
            return Double(self.totalAlerts) / minutesDiff
        }
        return 0.0
    }
    
    public func getAverageResolutionTime() -> Duration? {
        // Implementation would calculate based on resolved alert timestamps
        return None
    }
}

/// Alert Error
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
private func shouldApplyCooldown(alert: SyncAlert, lastAlertTimes: HashMap<String, DateTime>, cooldown: Duration) -> Bool {
    if case .LatencyExceeded = alert.alertType, let operationId = alert.operationId {
        if let lastTime = lastAlertTimes[operationId] {
            return DateTime.now().timeIntervalSince(lastTime) < cooldown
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