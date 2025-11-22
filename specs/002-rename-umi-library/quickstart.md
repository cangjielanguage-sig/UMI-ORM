# Quickstart: UMI (UMI-ORM Renamed)

## Installation

To install the UMI library (formerly umi-orm):

```bash
# Using the Cangjie package manager
cjpm add umi
```

## Basic Usage

### Import the Library

```cangjie
import umi from 'umi'  // Previously: import umi from 'umi.orm'
```

### Initialize the ORM

```cangjie
// Initialize UMI ORM with database connection
const orm = new umi.ORM({
  database: 'your_database',
  host: 'localhost',
  port: 5432,
  username: 'your_username',
  password: 'your_password'
});
```

### Define a Model

```cangjie
// Define a user model
const User = umi.defineModel({
  name: 'User',
  fields: {
    id: { type: 'ID', isId: true },
    name: { type: 'String', isRequired: true },
    email: { type: 'String', isRequired: true, isUnique: true }
  }
});
```

### Perform Operations

```cangjie
// Create a user
const newUser = await User.create({
  name: 'John Doe',
  email: 'john@example.com'
});

// Query users
const users = await User.findMany({
  where: {
    name: { contains: 'John' }
  }
});
```

## CLI Usage

The command-line tools are now accessed with the `umi` command:

```bash
# Generate code from schema
umi generate

# Synchronize database schema
umi db push

# Create a new migration
umi migrate dev

# View help
umi --help
```

## Next Steps

1. Check out our full documentation in the `docs/` directory
2. Look at more examples in the `examples/` directory
3. Run the tests to verify the installation: `cjpm test`