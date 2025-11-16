# AGENTS.md

This file provides guidance to CodeBuddy Code when working with code in this repository.

## Project Overview

This is UMI-ORM, a next-generation AI-driven universal model interface ORM for the Cangjie programming language. It aims to provide convenient access and programming to various types of databases in the Cangjie ecosystem, with integrated efficient data consistency synchronization APIs. The goal is to port the full functionality of Prisma ORM to the Cangjie ecosystem.

## Repository Structure

```
.
├── README.md              # Overall project introduction (in Chinese)
├── cjpm.toml              # Project configuration file
├── AGENTS.md              # This file - guidance for AI agents
├── CHANGELOG.md           # Project changelog
├── cangjie_docs/          # Documentation directory for Cangjie language
├── CangjieCorpus/         # 本仓库为仓颉编程语言语料库，聚焦 仓颉编程语言 核心知识体系，整合官方开发指南、API 文档、典型代码示例及语法规范等多维度资源，经结构化处理与专业标注，构建为支持 RAG（检索增强生成）技术 的高质量知识基座，适配智能编码助手、学习辅助工具等应用开发需求。
├── doc/                   # Documentation directory
│   ├── design.md          # Design documentation (template)
│   └── feature_api.md     # Feature API documentation (template)
├── src/                   # Source code directory
│   └── Template.cj        # Template file (currently empty)
├── test/                  # Test code directory
│   ├── HLT/               # High-level tests (empty)
│   └── LLT/               # Low-level tests (empty)
└── prisma/                # Reference implementation (Node.js Prisma ORM)
    ├── README.md          # Prisma documentation
    ├── packages/           # Prisma packages structure
    ├── examples/           # Usage examples
    └── docs/               # Detailed documentation
```

## Development Commands

### Building the Project
```shell
cjpm update    # Update dependencies
cjpm build     # Build the project
```

### Running Tests
Tests are organized into:
- LLT (Low-Level Tests) in `test/LLT/`
- HLT (High-Level Tests) in `test/HLT/`

Use standard Cangjie testing approach (specific commands to be documented as the project develops).

## Architecture Overview

### Project Goals
UMI-ORM aims to be the Cangjie equivalent of Prisma ORM, implementing all its functionality:
1. **Universal Model Interface**: Support for multiple database types (relational databases like MySQL, PostgreSQL, SQLite, Oracle, MSSQL, and NoSQL databases like MongoDB)
2. **Schema-to-ORM Pipeline**: Complete database development pipeline supporting schema-to-ORM model generation and vice versa
3. **Query Builder**: Simple API interfaces for database operations (query, insert, update, delete)
4. **Data Consistency**: Built-in distributed data consistency synchronization APIs
5. **CLI Tools**: Comprehensive command-line interface for all operations
6. **AI-Friendly Design**: Optimized for AI code generation with accurate and high-quality output

### Key Components
- **ORM Model Definition**: Schema definition language for database models
- **Code Generation**: Automatic generation of type-safe client code from schema
- **Query Engine**: Efficient database query execution
- **Migration System**: Schema evolution and database migrations
- **Data Synchronization**: Cross-platform data consistency APIs

### Reference Implementation
The `prisma/` directory contains the complete Node.js Prisma ORM source code, which serves as the reference implementation. Key areas to study:
- `packages/` for module structure and architecture
- `examples/` for usage patterns and API design
- `docs/` for comprehensive documentation structure

## Dependencies

- Cangjie compiler version 0.53.4
- External dependency: https://gitcode.com/Cangjie-SIG/sql_builder
- Reference implementation: Node.js Prisma ORM (in `prisma/` directory)

## Development Status

According to the roadmap:
- Project architecture design to be completed by 2025.12.31
- Version 0.0.1 implementation planned for Q1 2026
- Version 0.0.2 implementation planned for Q2 2026
- Version 0.0.3 implementation planned for Q3 2026

The project is currently in early development phase with template files ，reference implementation and cangjie documentation.

## Development Guidelines

### When implementing new features:
1. Study the equivalent functionality in the Prisma reference codebase first
2. Follow Cangjie language conventions and patterns
3. Ensure AI-friendly design with clear, predictable APIs
4. Maintain compatibility with the target database systems

### Reference Implementation Usage
The `prisma/` directory should be used as:
- **API Reference**: For understanding expected functionality and interfaces
- **Architecture Guide**: For module organization and design patterns
- **Documentation Model**: For structuring project documentation
- **Testing Examples**: For test structure and coverage approaches

## Code Generation Priority

Since this is an ORM project, prioritize:
1. Schema definition parser and validator
2. Code generation for database models
3. Query builder implementation
4. Database connection management
5. Migration system core