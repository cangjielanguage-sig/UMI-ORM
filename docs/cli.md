# UMI-ORM 命令行工具 (CLI) 文档

## 目录
1. [概述](#概述)
2. [安装](#安装)
3. [基本用法](#基本用法)
4. [命令参考](#命令参考)
   - [Schema 命令](#schema-命令)
   - [Query 命令](#query-命令)
   - [Sync 命令](#sync-命令)
   - [Admin 命令](#admin-命令)
   - [Config 命令](#config-命令)
5. [使用示例](#使用示例)
6. [Prisma 兼容性](#prisma-兼容性)
7. [故障排除](#故障排除)

## 概述

UMI-ORM CLI 是一个功能强大的命令行工具，提供了对 UMI-ORM 所有功能的完整访问。通过 CLI，您可以管理数据库模式、执行查询操作、同步数据、配置系统设置等。

主要特性：
- 模式定义和代码生成
- 直接数据库操作（SELECT, INSERT, UPDATE, DELETE）
- 数据同步和一致性保证
- 系统管理和监控
- 配置管理

## 安装

UMI-ORM CLI 作为 UMI-ORM 包的一部分自动安装：

```bash
# 使用 cjpm 安装
cjpm add umi-orm
```

安装后，可以通过以下命令访问 CLI：

```bash
umi-orm <command> [subcommand] [options]
```

## 基本用法

```bash
# 显示帮助信息
umi-orm --help
umi-orm help

# 显示版本信息
umi-orm --version

# 执行特定命令
umi-orm <command> <subcommand> [options]
```

## 命令参考

### Schema 命令

Schema 命令用于管理数据库模式定义和代码生成。

#### 子命令

1. **init** - 初始化新的模式项目
   ```bash
   umi-orm schema init [OPTIONS]
   ```
   选项：
   - `--name, -n NAME` - 项目名称
   - `--database, --db TYPE` - 数据库类型（默认：postgresql）
   - `--output, -o PATH` - 输出目录（默认：./schemas）
   - `--overwrite, -f` - 覆盖现有文件

2. **validate** - 验证模式定义
   ```bash
   umi-orm schema validate [OPTIONS] --file SCHEMA_FILE
   ```
   选项：
   - `--file, -f FILE` - 要验证的模式文件
   - `--strict, -s` - 启用严格验证模式
   - `--quiet, -q` - 抑制警告消息

3. **pull** - 从数据库拉取模式定义（Prisma 兼容）
   ```bash
   umi-orm pull [OPTIONS]
   ```
   选项：
   - `--schema, -s PATH` - 模式文件路径（默认：schema.prisma）
   - `--url DATABASE_URL` - 数据库连接字符串
   - `--force` - 忽略当前模式，强制拉取
   - `--print` - 打印模式差异到标准输出而不是写入文件
   - `--composite-type-depth NUMBER` - 设置复合类型的内省深度（0 表示禁用）（默认：无限制）
   - `--verbose, -v` - 启用详细日志记录
   - `--help, -h` - 显示帮助信息

3. **generate** - 从模式生成客户端代码
   ```bash
   umi-orm schema generate [OPTIONS] --schema SCHEMA_FILE
   ```
   选项：
   - `--schema, -s FILE` - 用于生成的模式文件
   - `--lang, -l LANGUAGE` - 目标语言（cangjie, typescript, python, java）
   - `--output, -o PATH` - 输出目录（默认：./generated）
   - `--templates, -t PATH` - 自定义模板目录
   - `--overwrite, -f` - 覆盖现有文件

4. **list** - 列出模式、表、字段、索引或约束
   ```bash
   umi-orm schema list [OPTIONS]
   ```
   选项：
   - `--type, -t TYPE` - 要列出的类型（schemas, tables, fields, indexes, constraints）
   - `--filter, -f FILTER` - 过滤结果

5. **show** - 显示详细的模式信息
   ```bash
   umi-orm schema show [OPTIONS]
   ```
   选项：
   - `--type, -t TYPE` - 要显示的类型（schema, table, field）
   - `--name, -n NAME` - 标识符名称

6. **import** - 从文件导入模式
   ```bash
   umi-orm schema import [OPTIONS]
   ```
   选项：
   - `--file, -f FILE` - 源文件
   - `--format FORMAT` - 文件格式
   - `--schema, -s SCHEMA` - 目标模式
   - `--merge, -m` - 合并模式

7. **export** - 将模式导出到文件
   ```bash
   umi-orm schema export [OPTIONS]
   ```
   选项：
   - `--schema, -s SCHEMA` - 要导出的模式名称
   - `--output, -o FILE` - 输出文件
   - `--format, -f FORMAT` - 输出格式
   - `--include-data, -d` - 包含数据

8. **diff** - 比较两个模式
   ```bash
   umi-orm schema diff [OPTIONS]
   ```
   选项：
   - `--source, -s SCHEMA` - 源模式
   - `--target, -t SCHEMA` - 目标模式
   - `--output, -o FILE` - 输出文件
   - `--format, -f FORMAT` - 输出格式

9. **migrate** - 执行模式迁移
   ```bash
   umi-orm schema migrate [OPTIONS]
   ```
   选项：
   - `--from, -f VERSION` - 源版本
   - `--to, -t VERSION` - 目标版本
   - `--schema, -s FILE` - 模式文件
   - `--dry-run, -n` - 仅显示将要执行的操作
   - `--no-backup` - 不创建备份

10. **push** - 将模式定义推送到数据库（Prisma 兼容）
    ```bash
    umi-orm push [OPTIONS]
    ```
    选项：
    - `--schema, -s PATH` - 模式文件路径（默认：schema.prisma）
    - `--url DATABASE_URL` - 数据库连接字符串
    - `--force` - 忽略数据丢失警告
    - `--skip-generate` - 跳过触发生成器
    - `--accept-data-loss` - 确认非破坏性迁移丢失
    - `--verbose, -v` - 启用详细日志记录
    - `--help, -h` - 显示帮助信息

### Query 命令

Query 命令提供对数据库的直接访问操作。

#### 子命令

1. **select/query** - 执行 SELECT 查询
   ```bash
   umi-orm query select [OPTIONS]
   ```
   选项：
   - `--table, -t TABLE` - 目标表名
   - `--fields, -f FIELDS` - 字段列表（默认：*）
   - `--where, -w CONDITION` - WHERE 条件
   - `--order, -o ORDER` - ORDER BY 子句（字段 方向）
   - `--limit, -l COUNT` - 限制结果数量
   - `--offset, -s OFFSET` - 跳过结果数量
   - `--format, -F FORMAT` - 输出格式（json, table, csv）

2. **insert** - 插入新记录
   ```bash
   umi-orm query insert [OPTIONS]
   ```
   选项：
   - `--table, -t TABLE` - 目标表名
   - `--data, -d DATA` - 以 key=value 格式插入的数据
   - `--json` - 以 JSON 格式提供数据
   - `--format, -F FORMAT` - 输出格式

3. **update** - 更新现有记录
   ```bash
   umi-orm query update [OPTIONS]
   ```
   选项：
   - `--table, -t TABLE` - 目标表名
   - `--set, -s SET` - 以 key=value 格式设置的值
   - `--where, -w CONDITION` - WHERE 条件
   - `--json` - 以 JSON 格式提供数据
   - `--format, -F FORMAT` - 输出格式

4. **delete** - 删除记录
   ```bash
   umi-orm query delete [OPTIONS]
   ```
   选项：
   - `--table, -t TABLE` - 目标表名
   - `--where, -w CONDITION` - WHERE 条件
   - `--force, -f` - 确认删除操作

5. **count** - 计算匹配条件的记录数
   ```bash
   umi-orm query count [OPTIONS]
   ```
   选项：
   - `--table, -t TABLE` - 目标表名
   - `--where, -w CONDITION` - WHERE 条件

6. **raw** - 执行原始 SQL 查询
   ```bash
   umi-orm query raw [OPTIONS]
   ```
   选项：
   - `--query, -q QUERY` - 原始 SQL 查询字符串
   - `--format, -F FORMAT` - 输出格式

### Sync 命令

Sync 命令管理不同数据源之间的数据同步。

#### 子命令

1. **start** - 启动连续同步
   ```bash
   umi-orm sync start [OPTIONS]
   ```
   选项：
   - `--source, -s SOURCE` - 源数据库连接字符串
   - `--target, -t TARGET` - 目标数据库连接字符串
   - `--type, -T TYPE` - 同步类型（full, incremental, realtime）
   - `--tables, -l TABLES` - 要同步的表列表
   - `--conflict, -c STRATEGY` - 冲突解决策略
   - `--interval, -i SECONDS` - 同步间隔（秒）

2. **stop** - 停止连续同步
   ```bash
   umi-orm sync stop
   ```

3. **status** - 显示同步状态
   ```bash
   umi-orm sync status [OPTIONS]
   ```
   选项：
   - `--operation, -o ID` - 特定操作 ID

4. **run** - 执行一次性同步
   ```bash
   umi-orm sync run [OPTIONS]
   ```
   选项：
   - `--source, -s SOURCE` - 源数据库连接字符串
   - `--target, -t TARGET` - 目标数据库连接字符串
   - `--type, -T TYPE` - 同步类型
   - `--tables, -l TABLES` - 要同步的表列表
   - `--conflict, -c STRATEGY` - 冲突解决策略
   - `--batch-size, -b SIZE` - 批处理大小

5. **list** - 列出同步操作
   ```bash
   umi-orm sync list [OPTIONS]
   ```
   选项：
   - `--status, -S STATUS` - 状态过滤器
   - `--source, -s SOURCE` - 源过滤器
   - `--target, -t TARGET` - 目标过滤器

6. **create** - 创建同步配置
   ```bash
   umi-orm sync create [OPTIONS]
   ```
   选项：
   - `--config, -c FILE` - 配置文件路径
   - `--source, -s SOURCE` - 源数据库
   - `--target, -t TARGET` - 目标数据库
   - `--tables, -l TABLES` - 表列表
   - `--conflict, -C STRATEGY` - 冲突解决策略
   - `--interval, -i SECONDS` - 同步间隔
   - `--type, -T TYPE` - 同步类型

7. **delete** - 删除同步操作
   ```bash
   umi-orm sync delete [OPTIONS]
   ```
   选项：
   - `--operation, -o ID` - 操作 ID

8. **config** - 显示或修改同步配置
   ```bash
   umi-orm sync config [OPTIONS]
   ```
   选项：
   - `--show, -s` - 显示配置

9. **monitor** - 监控同步操作
   ```bash
   umi-orm sync monitor [OPTIONS]
   ```
   选项：
   - `--operation, -o ID` - 特定操作 ID
   - `--interval, -i SECONDS` - 刷新间隔（秒）
   - `--continuous, -c` - 连续监控

#### 冲突解决策略

- `lastWriteWins` - 使用最新时间戳
- `manual` - 标记冲突以手动解决
- `merge` - 尝试智能合并更改
- `sourceWins` - 总是优先使用源值
- `targetWins` - 总是优先使用目标值

#### 同步类型

- `full` - 完整数据复制
- `incremental` - 仅同步自上次同步以来的更改
- `realtime` - 实时同步，低延迟

### Admin 命令

Admin 命令提供系统管理和监控工具。

#### 子命令

1. **config** - 管理配置设置
   ```bash
   umi-orm admin config [OPTIONS]
   ```
   选项：
   - `--get KEY` - 获取配置值
   - `--set KEY VALUE` - 设置配置值
   - `--file, -f FILE` - 指定配置文件
   - `--validate` - 验证配置
   - `--reset` - 重置为默认值

2. **monitor** - 监控系统状态
   ```bash
   umi-orm admin monitor [OPTIONS]
   ```
   选项：
   - `--continuous, -c` - 连续运行
   - `--interval, -i SECONDS` - 刷新间隔（秒）

3. **stats** - 显示系统统计信息
   ```bash
   umi-orm admin stats [OPTIONS]
   ```
   选项：
   - `--component, -c COMPONENT` - 特定组件（all, connection, query, cache, sync）

4. **health** - 检查系统健康状况
   ```bash
   umi-orm admin health [OPTIONS]
   ```
   选项：
   - `--detailed, -d` - 显示详细信息

5. **cache** - 管理缓存操作
   ```bash
   umi-orm admin cache [OPTIONS]
   ```
   选项：
   - `--action, -a ACTION` - 操作（status, clear, info）
   - `--type, -t TYPE` - 缓存类型（all, schema, query, result）

6. **log** - 管理日志文件
   ```bash
   umi-orm admin log [OPTIONS]
   ```
   选项：
   - `--action, -a ACTION` - 操作（show, clear, rotate）
   - `--level, -l LEVEL` - 日志级别
   - `--file, -f FILE` - 日志文件
   - `--lines, -n COUNT` - 行数

7. **perf** - 运行性能测试
   ```bash
   umi-orm admin perf [OPTIONS]
   ```
   选项：
   - `--type, -t TYPE` - 测试类型（basic, insert, update, delete, stress）
   - `--iterations, -i COUNT` - 测试迭代次数
   - `--concurrency, -c LEVEL` - 并发级别
   - `--table, -T TABLE` - 测试表

8. **migrate** - 数据库迁移操作
   ```bash
   umi-orm admin migrate [OPTIONS]
   ```
   选项：
   - `--action, -a ACTION` - 操作（up, down, status, create）
   - `--path, -p PATH` - 迁移路径
   - `--version, -v VERSION` - 版本
   - `--dry-run, -n` - 仅显示将要执行的操作

9. **backup** - 创建数据库备份
   ```bash
   umi-orm admin backup [OPTIONS]
   ```
   选项：
   - `--path, -p PATH` - 备份路径
   - `--database, -d DATABASE` - 特定数据库
   - `--format, -f FORMAT` - 备份格式
   - `--compress, -c` - 启用压缩

10. **restore** - 从备份恢复
    ```bash
    umi-orm admin restore [OPTIONS]
    ```
    选项：
    - `--file, -f FILE` - 备份文件
    - `--database, -d DATABASE` - 目标数据库
    - `--dry-run, -n` - 仅显示将要执行的操作

11. **cleanup** - 清理系统文件
    ```bash
    umi-orm admin cleanup [OPTIONS]
    ```
    选项：
    - `--older-than, -o DAYS` - 清理操作的天数
    - `--type, -t TYPE` - 清理类型（temp, logs, cache, old_backups, all）

12. **version** - 显示版本信息
    ```bash
    umi-orm admin version
    ```

### Config 命令

Config 命令用于管理配置设置。

#### 子命令

1. **get** - 获取配置值
   ```bash
   umi-orm config get [OPTIONS] [KEY]
   ```
   选项：
   - `--key, -k KEY` - 配置键
   - `--format, -f FORMAT` - 输出格式（text, json, env）

2. **set** - 设置配置值
   ```bash
   umi-orm config set [OPTIONS] [KEY] [VALUE]
   ```
   选项：
   - `--key, -k KEY` - 配置键
   - `--value, -v VALUE` - 配置值
   - `--config, -c FILE` - 配置文件

3. **list/ls** - 列出配置键
   ```bash
   umi-orm config list [OPTIONS]
   ```
   选项：
   - `--filter, -f FILTER` - 过滤器
   - `--format, -F FORMAT` - 输出格式（text, json, tree）

4. **show** - 显示详细配置
   ```bash
   umi-orm config show [OPTIONS]
   ```
   选项：
   - `--format, -f FORMAT` - 输出格式（text, json, yaml）
   - `--config, -c FILE` - 配置文件

5. **validate** - 验证配置
   ```bash
   umi-orm config validate [OPTIONS]
   ```
   选项：
   - `--config, -c FILE` - 配置文件
   - `--quiet, -q` - 抑制警告

6. **export** - 导出配置
   ```bash
   umi-orm config export [OPTIONS]
   ```
   选项：
   - `--output, -o FILE` - 输出文件
   - `--format, -f FORMAT` - 输出格式（json, env, yaml）
   - `--include-sensitive, -s` - 包含敏感信息

7. **import** - 导入配置
   ```bash
   umi-orm config import [OPTIONS]
   ```
   选项：
   - `--input, -i FILE` - 输入文件
   - `--config, -c FILE` - 配置文件
   - `--replace, -r` - 替换整个配置

8. **reset** - 重置为默认配置
   ```bash
   umi-orm config reset [OPTIONS]
   ```
   选项：
   - `--config, -c FILE` - 配置文件
   - `--confirm, -y` - 确认操作

9. **diff** - 比较两个配置
   ```bash
   umi-orm config diff [OPTIONS]
   ```
   选项：
   - `--config1, -1 FILE` - 第一个配置文件
   - `--config2, -2 FILE` - 第二个配置文件
   - `--format, -f FORMAT` - 输出格式（text, json）

10. **templates** - 管理配置模板
    ```bash
    umi-orm config templates [OPTIONS]
    ```
    选项：
    - `--action, -a ACTION` - 操作（list, show, create, delete）
    - `--name, -n NAME` - 模板名称

11. **apply** - 应用配置到环境
    ```bash
    umi-orm config apply [OPTIONS]
    ```
    选项：
    - `--config, -c FILE` - 配置文件
    - `--env, -e ENV` - 环境
    - `--dry-run, -n` - 仅显示将要执行的操作

## 使用示例

### 模式管理示例

```bash
# 初始化新项目
umi-orm schema init --name myapp --database postgresql

# 验证模式文件
umi-orm schema validate --file ./schemas/myapp.json --strict

# 生成客户端代码
umi-orm schema generate --schema ./schemas/myapp.json --lang cangjie --output ./src/models

# 列出所有表
umi-orm schema list --type tables

# 显示特定表的详细信息
umi-orm schema show --type table --name users

# 从数据库拉取模式（Prisma 兼容）
umi-orm pull --url postgresql://user:pass@localhost:5432/mydb

# 将模式推送到数据库（Prisma 兼容）
umi-orm push --schema ./schema.prisma --url postgresql://user:pass@localhost:5432/mydb
```

### 查询操作示例

```bash
# 查询用户表中的活跃用户
umi-orm query select --table users --where "active = true" --limit 10 --format json

# 插入新用户
umi-orm query insert --table users --data "name=John Doe,email=john@example.com,active=true"

# 更新用户状态
umi-orm query update --table users --set "active=false" --where "id = 123"

# 删除用户
umi-orm query delete --table users --where "id = 123" --force

# 计算用户总数
umi-orm query count --table users --where "active = true"
```

### 数据同步示例

```bash
# 启动连续同步
umi-orm sync start --source mysql://user:pass@localhost/source_db --target postgresql://user:pass@localhost/target_db --type incremental --interval 30

# 执行一次性同步
umi-orm sync run --source ./source.db --target ./target.db --tables users,orders --conflict last_write_wins

# 查看同步状态
umi-orm sync status --operation sync_12345

# 监控同步操作
umi-orm sync monitor --continuous --interval 5
```

### 系统管理示例

```bash
# 查看配置
umi-orm admin config --get database.host

# 设置配置值
umi-orm admin config --set database.poolSize 20

# 监控系统状态
umi-orm admin monitor --continuous --interval 10

# 查看连接池统计信息
umi-orm admin stats --component connection

# 检查系统健康状况
umi-orm admin health --detailed

# 运行性能测试
umi-orm admin perf --type insert --iterations 1000 --concurrency 10

# 创建数据库备份
umi-orm admin backup --path ./backups --compress

# 清理旧日志
umi-orm admin cleanup --type logs --older-than 7
```

### 配置管理示例

```bash
# 获取配置值
umi-orm config get database.host

# 设置配置值
umi-orm config set database.poolSize 20

# 列出所有配置键
umi-orm config list --filter database

# 验证配置
umi-orm config validate

# 导出配置
umi-orm config export --output production-config.json

# 导入配置
umi-orm config import --input staging-config.json

# 比较两个配置
umi-orm config diff --config1 dev.json --config2 prod.json
```

## Prisma 兼容性

UMI-ORM 提供与 Prisma ORM 命令行工具兼容的接口，使熟悉 Prisma 的开发人员能够轻松过渡到 UMI-ORM。

### Pull 命令兼容性

`umi-orm pull` 命令与 `npx prisma db pull` 功能相同：

- 支持相同的命令行参数和行为
- 生成与 Prisma 兼容的模式定义文件
- 支持常见的数据库类型（PostgreSQL、MySQL、SQLite、SQL Server、Oracle）

### Push 命令兼容性

`umi-orm push` 命令与 `npx prisma db push` 功能相同：

- 支持相同的命令行参数和行为
- 从 Prisma 兼容的模式定义文件应用数据库结构更改
- 提供数据丢失保护和确认机制
- 支持常见的数据库类型（PostgreSQL、MySQL、SQLite、SQL Server、Oracle）

### 数据库支持

UMI-ORM 支持与 Prisma 相同的数据库，具有等效的连接字符串格式：

- **PostgreSQL**: `postgresql://user:pass@host:port/database`
- **MySQL**: `mysql://user:pass@host:port/database`
- **SQLite**: `file:./path/to/database.db`
- **SQL Server**: `sqlserver://server:port;database=database`
- **Oracle**: `oracle://user:pass@host:port/service`

### 类型映射

UMI-ORM 维护与 Prisma 兼容的类型映射：

| Prisma Type | Description |
|-------------|-------------|
| String | 可变长度字符串 |
| Int | 32位有符号整数 |
| BigInt | 64位有符号整数 |
| Float | 双精度浮点数 |
| Decimal | 精确的十进制值 |
| Boolean | 真或假值 |
| DateTime | 带时区的时间戳 |
| Json | JSON 数据 |
| Bytes | 二进制数据 |

### 属性和注解

UMI-ORM 支持常见的 Prisma 属性：

- `@id` - 主键指示器
- `@unique` - 唯一约束
- `@default` - 默认值
- `@relation` - 关系定义
- `@@index` - 模型级索引注解
- `@@unique` - 模型级唯一约束注解

## 故障排除

### 常见问题

1. **连接问题**
   - 检查主机、端口、用户名、密码和数据库名称
   - 验证数据库服务器是否正在运行
   - 检查网络连接

2. **认证问题**
   - 验证凭据是否正确
   - 检查用户是否具有所需权限
   - 确保密码不包含需要转义的特殊字符

3. **模式验证错误**
   - 确保所有必需字段都存在
   - 检查数据类型是否与数据库要求匹配
   - 验证外键关系是否正确

4. **性能问题**
   - 检查是否缺少索引
   - 优化查询条件
   - 如有必要，增加连接池大小

5. **同步冲突**
   - 查看冲突解决策略
   - 考虑对关键数据使用"manual"策略
   - 确保存在适当的时间戳字段

### 调试命令

```bash
# 启用详细日志记录：在任何命令中添加 --verbose 或 -v 标志
umi-orm schema generate --schema schema.json --verbose

# 检查系统健康状况
umi-orm admin health --detailed

# 查看最近的日志
umi-orm admin log --lines 50

# 检查配置
umi-orm admin config --get database.host
```

### 获取更多帮助

- 查看在线文档
- 查看配置和模式示例
- 在任何命令中使用 --help 标志
- 如有具体错误信息，请联系支持团队