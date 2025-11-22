# API Contract: UMI Library Interface

## Overview
This document describes the interface of the UMI ORM library after the renaming from "umi-orm" to "umi". The functionality remains the same, only the naming has changed.

## Import Interface
Instead of importing with `umi`, users now import directly with `umi`:

```cangjie
// OLD (before renaming)
import { ORM } from 'umi';
import { defineModel } from 'umi';

// NEW (after renaming)
import { ORM } from 'umi';
import { defineModel } from 'umi';
```

## Core Interface

### ORM Class
The main ORM class remains functionally the same but is accessible via the new import:

```cangjie
class ORM {
  constructor(config: ORMConfig);
  connect(): Promise<Connection>;
  disconnect(): Promise<void>;
  defineModel(name: string, schema: Schema): Model;
  introspect(): Promise<Schema>;
}
```

### Model Interface
Models defined through the ORM maintain the same interface:

```cangjie
interface Model {
  create(data: Record<string, any>): Promise<any>;
  findMany(query?: Query): Promise<any[]>;
  findOne(query?: Query): Promise<any>;
  update(id: string, data: Record<string, any>): Promise<any>;
  delete(id: string): Promise<boolean>;
}
```

## CLI Commands Contract
The command-line interface command names have changed:

```
// OLD commands
umi-orm generate
umi-orm db push
umi-orm migrate dev
umi-orm --help

// NEW commands
umi generate
umi db push
umi migrate dev
umi --help
```

## Configuration Files
Configuration file names and references in package files (e.g., cjpm.toml) will reference the new naming:

```toml
# OLD in cjpm.toml
dependencies = { "umi-orm" = "1.0.0" }

# NEW in cjpm.toml
dependencies = { "umi" = "1.0.0" }
```