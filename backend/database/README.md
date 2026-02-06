# Praachurjo Database

PostgreSQL database schema for the Praachurjo e-commerce platform.

## Prerequisites

- PostgreSQL 14 or higher
- `psql` command-line tool
- Superuser access for initial setup

## Quick Start

### 1. Create Database

```bash
# Connect to PostgreSQL as superuser
psql -U postgres

# Create database
CREATE DATABASE praachurjo_db;

# Exit psql
\q
```

### 2. Initialize Schema

```bash
# Run schema creation
psql -U postgres -d praachurjo_db -f database/schema.sql
```

### 3. Load Seed Data (Optional)

```bash
# Load sample data for development
psql -U postgres -d praachurjo_db -f database/seed.sql
```

## Database Structure

### Core Tables

#### User Management
- `users` - Base user table for authentication
- `customers` - Customer-specific data
- `smes` - Small & Medium Enterprise profiles
- `suppliers` - Supplier profiles
- `riders` - Delivery rider profiles

#### Product Catalog
- `sme_products` - Products from SMEs
- `supplier_products` - Products from Suppliers
- `sme_product_offers` - SME pricing & inventory
- `supplier_product_offers` - Supplier pricing & inventory
- `sme_product_reviews` - Reviews for SME products
- `supplier_product_reviews` - Reviews for Supplier products

#### Orders & Transactions
- `orders` - Customer orders
- `order_items` - Individual order line items
- `payments` - Payment transactions
- `deliveries` - Delivery tracking

#### System
- `notifications` - User notifications
- `ml_features` - ML model feature storage

### Custom Types (ENUMs)

- `user_status` - User account states
- `verification_status` - Verification workflow states
- `order_status` - Order lifecycle states
- `payment_status` - Payment states
- `payment_method` - Payment methods
- `delivery_status` - Delivery tracking states
- `payout_status` - Payout states
- `seller_type` - SME or Supplier
- `product_status` - Product availability states
- `vehicle_type` - Rider vehicle types
- `notification_type` - Notification categories

### Views

- `all_products` - Unified view of SME + Supplier products
- `all_product_offers` - Unified view of all offers
- `order_details` - Orders with joined customer/seller/rider info

## Features

### Automatic Timestamps
All tables have `created_at` and `updated_at` columns that are automatically managed via triggers.

### Data Integrity
- Foreign key constraints with appropriate CASCADE/RESTRICT rules
- CHECK constraints for data validation
- UNIQUE constraints for business logic
- NOT NULL constraints for required fields

### Performance
- Comprehensive indexes on foreign keys
- Indexes on frequently queried columns
- Composite indexes for common query patterns

### Data Types
- UUID primary keys for distributed systems
- DECIMAL for precise monetary values
- JSONB for flexible metadata storage
- Timestamps with timezone support

## Maintenance

### Backup Database

```bash
pg_dump -U postgres praachurjo_db > backup_$(date +%Y%m%d).sql
```

### Restore Database

```bash
psql -U postgres praachurjo_db < backup_20260205.sql
```

### Check Database Size

```sql
SELECT 
    pg_size_pretty(pg_database_size('praachurjo_db')) AS database_size;
```

### Vacuum and Analyze

```sql
-- Run maintenance
VACUUM ANALYZE;

-- For specific table
VACUUM ANALYZE orders;
```

## Common Queries

### Get all products (SME + Supplier)

```sql
SELECT * FROM all_products 
WHERE status = 'active'
ORDER BY created_at DESC;
```

### Get order details with seller info

```sql
SELECT * FROM order_details 
WHERE order_id = 'your-order-id';
```

### Get seller's active products

```sql
-- For SME
SELECT * FROM sme_products 
WHERE sme_id = 'your-sme-id' AND status = 'active';

-- For Supplier
SELECT * FROM supplier_products 
WHERE supplier_id = 'your-supplier-id' AND status = 'active';
```

### Get user's order history

```sql
SELECT * FROM orders 
WHERE customer_user_id = 'your-user-id'
ORDER BY created_at DESC;
```

## Migration Strategy

For production, consider using a migration tool:

1. **node-pg-migrate** (Node.js)
```bash
npm install -g node-pg-migrate
node-pg-migrate create initial-schema
```

2. **Flyway** (Java-based, language agnostic)
```bash
flyway migrate
```

3. **Liquibase** (Java-based, XML/YAML/SQL)
```bash
liquibase update
```

## Environment Variables

```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=praachurjo_db
DB_USER=postgres
DB_PASSWORD=your_password
DB_SSL=false
DB_POOL_MIN=2
DB_POOL_MAX=10
```

## Connection String

```
postgresql://postgres:password@localhost:5432/praachurjo_db
```

## Security Notes

1. **Never commit passwords** - Use environment variables
2. **Use SSL in production** - Enable `DB_SSL=true`
3. **Create application user** - Don't use superuser in app
4. **Hash passwords** - Use bcrypt with salt rounds ≥ 10
5. **Sanitize inputs** - Use parameterized queries
6. **Regular backups** - Automate daily backups
7. **Monitor queries** - Use pg_stat_statements

## Troubleshooting

### Connection refused
```bash
# Check if PostgreSQL is running
sudo systemctl status postgresql

# Start PostgreSQL
sudo systemctl start postgresql
```

### Permission denied
```sql
-- Grant privileges
GRANT ALL PRIVILEGES ON DATABASE praachurjo_db TO your_user;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO your_user;
```

### Reset database
```bash
# Drop and recreate
psql -U postgres -c "DROP DATABASE IF EXISTS praachurjo_db;"
psql -U postgres -c "CREATE DATABASE praachurjo_db;"
psql -U postgres -d praachurjo_db -f database/schema.sql
```

## Support

For issues or questions, please refer to:
- PostgreSQL documentation: https://www.postgresql.org/docs/
- Project repository issues
