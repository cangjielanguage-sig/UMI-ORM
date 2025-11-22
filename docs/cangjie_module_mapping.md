# Cangjie Standard Library Module Mapping

This document maps the correct import paths for Cangjie standard library modules.

## Core Modules (std.core)
- String: `import std.core.String`
- Int32, Int64: `import std.core.{Int32, Int64}`
- Float32, Float64: `import std.core.{Float32, Float64}`
- Bool: `import std.core.Bool`
- Option<T>: `import std.core.Option`
- Array<T>: `import std.core.Array`
- HashMap<K,V>: `import std.collection.HashMap` (Note: in collection module)

## Collection Modules (std.collection)
- Array<T>: `import std.collection.Array`
- HashMap<K,V>: `import std.collection.HashMap`
- HashSet<T>: `import std.collection.HashSet`
- LinkedList<T>: `import std.collection.LinkedList`
- Dictionary<K,V>: `import std.collection.Dictionary`

## Time Modules (std.time)
- DateTime: `import std.time.DateTime`
- Duration: `import std.time.Duration`
- Time: `import std.time.Time`

## Convert Modules (std.convert)
- Int32, Int64, Float32, Float64 conversion functions: `import std.convert`

## I/O Modules (std.io)
- File operations: `import std.io`
- Print functions: `import std.io`

## File System Modules (std.fs)
- File system operations: `import std.fs`

## Cryptography Modules (std.crypto)
- Hash functions: `import std.crypto.Hash`
- Secure string: `import std.crypto.SecureString`
- Sha256, HmacSha256: `import std.crypto.{Sha256, HmacSha256}`

## Base64 Module (std.base64)
- Base64 encoding: `import std.base64.encode`

## Regex Module (std.regex)
- Regular expressions: `import std.regex.Regex`

## Network Module (std.net)
- URI handling: `import std.net.Uri`

## Unsafe Module (std.unsafe)
- Pointer operations: `import std.unsafe.Pointer`
- Size operations: `import std.unsafe.Size`

## Async Module (std.async)
- Future: `import std.async.Future`

## Concurrent Module (std.concurrent)
- Mutex: `import std.concurrent.Mutex`
- Map: `import std.concurrent.Map`
- ConditionVariable: `import std.concurrent.ConditionVariable`

## Thread Module (std.thread)
- Thread operations: `import std.thread`
- Random number generation: `import std.thread.Random`

## Unit Testing Module (std.unittest)
- TestCase, TestResult: `import std.unittest.{TestCase, TestResult}`

## Extended Library (stdx)
- JSON operations: `import stdx.encoding.json.{JsonValue, JsonObject, JsonArray}`
- HTTP client: `import stdx.net.http`
- Logging: `import stdx.log.*`
- Compression: `import stdx.compress`
- Crypto: `import stdx.crypto`

## Common Incorrect Mappings to Fix
- `import std.string.String` → `import std.core.String` (or use String which is built-in)
- `import std.convert.Int64` → `import std.convert` (then use conversion functions)
- `import std.types.Any` → `import std.core.Any`
- `import datetime.DateTime` → `import std.time.DateTime`