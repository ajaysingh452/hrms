# HRMS Database Setup Guide

This guide explains how to set up the HRMS database using the automated database setup utility.

## Overview

The HRMS system includes an automated database setup utility that:
- Creates all necessary database tables and relationships
- Installs required PostgreSQL extensions
- Creates stored procedures for business logic
- Inserts sample data for testing
- Sets up database triggers and views
- Configures audit logging

## Setup Methods

### Method 1: Automatic Setup (Recommended)

The database setup runs automatically when you start the server for the first time:

```bash
# Install dependencies
npm install

# Start the server (database setup will run automatically)
npm start
```

The server will:
1. Check if database setup is already complete
2. Test database connection
3. Run all SQL scripts in order if needed
4. Insert sample data
5. Mark setup as complete

### Method 2: Manual Setup Using CLI

You can also run database setup manually using the CLI commands:

```bash
# Check database status
npm run db:status

# Run database setup
npm run db:setup

# Force setup (ignores previous setup status)
npm run db:force-setup

# Reset setup status
npm run db:reset
```

### Method 3: Manual Setup Using SQL Files

If you prefer to run SQL scripts manually:

```bash
# Create database
createdb hrms

# Run scripts in order
psql -d hrms -f database/00_init.sql
psql -d hrms -f database/01_schema.sql
psql -d hrms -f database/02_stored_procedures.sql
psql -d hrms -f database/03_utility_procedures.sql
psql -d hrms -f 04_additional_procedures.sql
```

## Database Scripts

The setup process runs these SQL scripts in order:

1. **00_init.sql** - Database initialization and extensions
2. **01_schema.sql** - Tables, indexes, and constraints
3. **02_stored_procedures.sql** - Core business logic procedures
4. **03_utility_procedures.sql** - Helper and utility procedures
5. **04_additional_procedures.sql** - Performance and payroll procedures

## API Endpoints for Database Management

The server provides API endpoints for database management:

### Check Setup Status
```http
GET /api/setup
Authorization: Basic YWRtaW46cGFzc3dvcmQ=
```

Response:
```json
{
  "success": true,
  "status": {
    "setupComplete": true,
    "databaseConnected": true,
    "tablesExist": true,
    "scriptsPath": "/path/to/database",
    "scripts": ["00_init.sql", "01_schema.sql", ...]
  }
}
```

### Run Database Setup
```http
POST /api/setup/run
Authorization: Basic YWRtaW46cGFzc3dvcmQ=
```

### Reset Database Setup
```http
POST /api/setup/reset
Authorization: Basic YWRtaW46cGFzc3dvcmQ=
```

## Configuration

### Database Connection

Update `src/config/database.js` with your PostgreSQL credentials:

```javascript
const config = {
  host: 'localhost',        // Your PostgreSQL host
  port: 5432,              // Your PostgreSQL port
  database: 'hrms',        // Database name
  username: 'postgres',    // Your username
  password: 'password'     // Your password
};
```

### Environment Variables

You can also use environment variables:

```env
DATABASE_URL=postgresql://username:password@localhost:5432/hrms
NODE_ENV=development
BASIC_AUTH_USERNAME=admin
BASIC_AUTH_PASSWORD=password
```

## Sample Data

The setup process creates sample data including:

- **System Administrator** (employee_code: HRMS001)
- **Departments**: HR, IT, Finance, Marketing, Operations  
- **Designations**: Various roles for each department
- **Training Programs**: Sample training courses
- **Job Postings**: Sample job openings

### Default Admin Credentials
- **Employee Code**: HRMS001
- **Email**: admin@hrms.com
- **Name**: System Administrator

## Health Check

After setup, you can check the system health:

```http
GET /health
```

Response includes database status:
```json
{
  "status": "OK",
  "timestamp": "2025-08-04T10:30:00.000Z",
  "uptime": 120.5,
  "environment": "development",
  "database": {
    "connected": true,
    "setupComplete": true,
    "tablesExist": true
  }
}
```

## Troubleshooting

### Common Issues

1. **Database Connection Failed**
   - Verify PostgreSQL is running
   - Check connection credentials
   - Ensure database exists

2. **Permission Denied**
   - Check PostgreSQL user permissions
   - Ensure user can create tables and functions

3. **Scripts Not Found**
   - Verify all SQL files exist in the database folder
   - Check file paths in the setup utility

4. **Setup Already Complete**
   - Use `npm run db:reset` to reset setup status
   - Or use `npm run db:force-setup` to force re-run

### Logs

The setup process provides detailed logging:
- ✅ Success messages in green
- ⚠️  Warning messages in yellow  
- ❌ Error messages in red
- 📄 File operations
- ⚡ SQL execution progress

### Manual Verification

After setup, verify tables were created:

```sql
-- Check tables
SELECT tablename FROM pg_tables WHERE schemaname = 'public';

-- Check sample data
SELECT COUNT(*) FROM employees;
SELECT COUNT(*) FROM departments;

-- Check stored procedures
SELECT routine_name FROM information_schema.routines 
WHERE routine_schema = 'public' AND routine_type = 'FUNCTION';
```

## File Structure

```
backend/
├── database/
│   ├── 00_init.sql              # Database initialization
│   ├── 01_schema.sql            # Table schema
│   ├── 02_stored_procedures.sql # Core procedures  
│   └── 03_utility_procedures.sql # Utility procedures
├── src/
│   ├── utils/
│   │   └── databaseSetup.js     # Setup utility
│   └── server.js                # Server with auto-setup
├── scripts/
│   └── db-manage.js             # CLI management tool
└── 04_additional_procedures.sql # Additional procedures
```

## Production Deployment

For production environments:

1. **Use environment variables** for database credentials
2. **Run setup once** during deployment
3. **Backup database** before running setup
4. **Monitor setup logs** for any issues
5. **Verify all tables and procedures** are created

```bash
# Production setup example
export DATABASE_URL="postgresql://user:pass@prod-host:5432/hrms"
export NODE_ENV="production"
npm install --production
npm run db:setup
npm start
```

## Maintenance

The system includes a maintenance procedure:

```sql
-- Run maintenance (cleans logs, updates balances)
SELECT sp_database_maintenance();
```

This can be scheduled to run periodically to:
- Clean up old audit logs
- Update leave balances for new year
- Analyze database statistics

---

**Need Help?**
- Check server logs for detailed error messages
- Use `npm run db:status` to diagnose issues
- Verify PostgreSQL is running and accessible
- Check the API documentation at `/api-docs`
