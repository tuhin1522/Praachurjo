-- ============================================
-- Database Initialization Script
-- ============================================

-- Create database (run this separately as superuser)
-- CREATE DATABASE praachurjo_db;

-- Connect to database
\c praachurjo_db;

-- Import main schema
\i schema.sql

-- Import seed data (if exists)
-- \i seed.sql

-- Display summary
SELECT 'Database initialized successfully!' AS status;

-- Display table count
SELECT COUNT(*) AS table_count 
FROM information_schema.tables 
WHERE table_schema = 'public' AND table_type = 'BASE TABLE';

-- Display enum types
SELECT COUNT(*) AS enum_count 
FROM pg_type 
WHERE typtype = 'e';
