-- Database Initialization Script
-- Run this script to initialize the HRMS database with extensions and basic setup

-- Enable required PostgreSQL extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Display database information for verification
SELECT 'HRMS Database Initialization Started' as status, 
       current_database() as database, 
       current_user as user, 
       now() as timestamp;
