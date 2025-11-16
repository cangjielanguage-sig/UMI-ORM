<!-- 
Sync Impact Report:
Version change: 1.0.0 → 2.0.0
Modified principles: 
  - "Schema-First Design" → "代码质量优先"
  - "AI-First Interface" → "测试标准驱动"
  - "Database-Agnostic Architecture" → "用户体验一致性"
  - "CLI-Driven Workflow" → "性能要求约束"
  - "Distributed Data Consistency" → Removed (integrated into performance requirements)
Added sections: 
  - 技术选型原则 (Technical Selection Principles)
  - 质量保障体系 (Quality Assurance System)
Removed sections: None (content reorganized)
Templates requiring updates:
  ✅ .specify/templates/plan-template.md - Updated Constitution Check section
  ✅ .specify/templates/spec-template.md - Updated compliance note with Chinese
  ✅ .specify/templates/tasks-template.md - Updated constitutional principles guidance
Follow-up TODOs: None
-->
# UMI-ORM 宪章

## 核心原则

### 一、代码质量优先(必须)
所有数据库访问必须通过显式模式定义进行。模式文件作为数据模型的单一真实来源，支持自动生成类型安全的客户端代码，确保数据库结构和应用代码之间的一致性。数据库模式变更必须首先通过模式定义文件进行。

**具体要求**：
- 代码审查必须验证可读性、可维护性和可扩展性
- **类型安全**：所有公共API必须有完整的文档和类型注解
- 禁止使用魔术数字、未初始化变量和全局状态
- 采用一致的命名约定和代码格式化标准
- 复杂逻辑必须附有详细的注释和设计文档
- **错误处理**：所有操作都必须返回带有可操作消息的结构化错误类型
- **文档**：所有公共接口都必须有全面的文档示例
- **测试**：最低代码覆盖率为90%，关键路径为100%


**技术决策指导**：
- 选择支持类型安全的Cangjie语言特性
- 优先使用不可变数据结构减少副作用
- 采用依赖注入提高代码可测试性
- 实施静态代码分析工具确保质量标准

### 二、测试标准驱动
所有功能必须先有测试，再进行实现。测试是功能规格的权威表达，必须覆盖单元、集成和端到端场景。测试失败是开发过程的自然起点，只有通过所有测试的代码才能合并。

**具体要求**：
- 新功能必须先编写失败的测试用例（TDD方法）
- 测试覆盖率必须达到90%以上，关键路径100%覆盖
- 所有数据库集成测试必须使用独立的测试数据库和隔离模式
- 性能关键代码必须有基准测试和性能回归检测
- 错误处理逻辑必须通过异常场景测试验证

**技术决策指导**：
- 选择支持测试隔离的测试框架
- 设计可注入的依赖以方便模拟和测试
- 建立持续集成流水线自动运行测试套件
- 采用契约测试确保组件间接口稳定性

### 三、用户体验一致性
所有API必须提供一致的用户体验，无论底层使用何种数据库。接口设计应遵循最小惊喜原则，相似功能应有相似的接口模式。错误信息必须清晰、可操作，帮助用户快速定位和解决问题。

**具体要求**：
- 所有数据库操作必须使用统一的接口和命名约定
- API响应格式在不同数据库间保持一致
- 错误消息必须包含错误代码、详细描述和解决建议
- 提供多语言支持，至少包含中文和英文
- 文档必须包含代码示例和常见用例

**技术决策指导**：
- 实施适配器模式抽象不同数据库的特定行为
- 建立统一的错误处理和本地化机制
- 设计一致的配置和初始化流程
- 提供标准化的日志和调试工具

### 四、性能要求约束（必须）
所有操作必须满足性能基准，确保在各种规模的应用中都能提供可靠的响应时间。性能要求不仅是技术指标，更是用户体验的关键组成部分。

**具体要求**：
- **延迟**：负载下查询操作p95<200ms（资源利用率50-80%）
- **内存**：ORM客户端典型操作内存使用必须保持在100MB以下
- **吞吐量**：批处理操作必须处理企业级数据量
- 必须支持连接池、查询缓存等性能优化机制
- 提供性能分析工具和详细指标收集
- **并发**：支持1000+并发数据库连接


**技术决策指导**：
- 优先选择延迟低、吞吐量高的算法和数据结构
- 实施基于成本的查询优化器
- 设计异步非阻塞的API接口
- 建立性能监控和自动报警机制

### 五、安全原则（必须）
1.**身份验证**：基于JWT的身份验证，具有可配置的令牌生命周期
2.**授权**：具有细粒度权限的基于角色的访问控制（RBAC）
3.**数据保护**：静态和传输中的加密
4.**审计**：全面记录所有数据操作

## Development Principles (SHOULD)
1. **Test-Driven**: Tests written before implementation
2. **Incremental**: Features delivered in independently testable increments
3. **Documented**: Every decision recorded with rationale
4. **Measured**: All performance claims backed by benchmarks

## 技术选型原则（应该）

### 语言和平台
主要实现语言为仓颉（编译器版本0.53.4）。项目支持HarmonyOS NEXT、Linux、Windows和macOS平台。所有核心功能必须在不依赖平台特定依赖的情况下实现。

### 依赖管理
外部依赖限制为：sql_builder（https://gitcode.com/Cangjie-SIG/sql_builder）用于SQL查询构造。所有其他功能应优先使用仓颉原生实现，以保持生态一致性。

### 架构决策
- 采用模块化设计，各组件职责单一且高内聚
- 使用接口隔离原则，降低组件间耦合
- 实施插件化架构，支持第三方扩展
- 确保向前兼容性，避免破坏性变更
- **Database Agnostic**: Single API surface for all supported database types
- **Extensible**: Plugin architecture for new database adapters
- **AI-Friendly**: Consistent, predictable API patterns optimized for code generation
- **Backward Compatible**: Schema migrations must preserve existing functionality

## 质量保障体系

### 代码审查
所有代码变更必须经过同行审查，重点验证：
- 是否符合代码质量标准
- 是否满足测试覆盖率要求
- 是否保持用户体验一致性
- 是否满足性能基准要求

### 持续集成
建立完整的CI/CD流水线，包括：
- 静态代码分析检查
- 自动化测试执行
- 性能基准测试
- 安全漏洞扫描
- 文档更新验证

### 发布管理
版本管理遵循语义化版本规则（MAJOR.MINOR.PATCH）：
- 模式定义或公共API的破坏性变更需要主版本号递增
- 无破坏性变更的新功能需要次版本号递增
- 错误修复和文档更新需要修订版本号递增

## 治理机制

### 宪章至上
本宪章超越所有其他开发实践和指南。所有开发决策必须与这些原则保持一致。在宪章与其他文档发生冲突时，以本宪章为准。

### 修订流程
修订需要：
1. 记录建议变更及其理由
2. 项目维护者审查和批准
3. 根据语义化版本规则更新版本号
4. 向所有利益相关者传达变更

### 合规性审查
所有代码审查必须验证是否符合宪章原则。CI/CD流水线必须尽可能包含自动化合规性检查。违规问题必须在合并到主分支之前得到解决。

### 技术决策框架
在面临技术选择时，必须通过以下框架评估：
1. 是否符合代码质量标准
2. 是否能通过测试标准验证
3. 是否保持用户体验一致性
4. 是否满足性能要求约束

**版本**: 2.0.0 | **批准日期**: 2025-11-16 | **最后修订**: 2025-11-16