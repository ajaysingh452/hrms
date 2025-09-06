# Database Auto-Setup Utility

The HRMS backend includes an automated database setup utility that runs on the first server startup. This utility ensures that your database is properly initialized with all required tables, stored procedures, and sample data.

## How It Works

### Automatic Setup on First Run
When you start the server for the first time:

1. **Connection Check**: Verifies database connectivity
2. **Setup Status**: Checks if setup was previously completed
3. **Table Detection**: Scans for existing database tables
4. **Auto-Setup**: Automatically runs setup if needed
5. **Completion Marker**: Creates a marker file to prevent duplicate runs

### Setup Process
The utility executes the following SQL scripts in order:

1. `00_init.sql` - Database initialization
2. `01_schema.sql` - Tables, indexes, types, and triggers
3. `02_stored_procedures.sql` - Core business logic procedures
4. `03_utility_procedures.sql` - Utility and helper procedures
5. `04_additional_procedures.sql` - Additional business procedures

## Usage

### Automatic Setup (Recommended)
```bash
# Just start the server - setup runs automatically
npm start
```

### Manual Setup Commands
```bash
# Run database setup manually
npm run db:setup

# Check setup status
npm run db:status

# Reset setup (allows re-running)
npm run db:reset

# Force run setup (ignores completion marker)
npm run db:force-setup
```

### Skip Automatic Setup
```bash
# Start server without auto-setup
npm run start:direct --skip-setup

# Or set environment variable
SKIP_DB_SETUP=true npm start
```

## Configuration

### Database Connection
The utility uses the same database configuration as the main application:

```javascript
// src/config/database.js
const sequelize = new Sequelize({
  host: process.env.DB_HOST || 'localhost',
  port: process.env.DB_PORT || 5432,
  database: process.env.DB_NAME || 'hrms',
  username: process.env.DB_USER || 'postgres',
  password: process.env.DB_PASSWORD || 'postgres',
  dialect: 'postgres'
});
```

### Environment Variables
```env
DB_HOST=localhost
DB_PORT=5432
DB_NAME=hrms
DB_USER=postgres
DB_PASSWORD=postgres
SKIP_DB_SETUP=false
```

## Monitoring

### Health Check Endpoint
Check database and setup status via HTTP:
```bash
GET /health
```

Response:
```json
{
  "status": "OK",
  "timestamp": "2025-08-06T10:30:00.000Z",
  "uptime": 123.456,
  "environment": "development",
  "database": {
    "connected": true,
    "setupComplete": true,
    "tablesExist": true,
    "error": null
  }
}
```

### Setup Status Endpoint
Detailed setup information:
```bash
GET /api/setup/status
```

### Manual Setup Trigger
Force run setup via HTTP:
```bash
POST /api/setup/run
```

## Troubleshooting

### Common Issues

1. **Database Connection Failed**
   - Check PostgreSQL is running
   - Verify connection credentials
   - Ensure database exists (`createdb hrms`)

2. **Permission Denied**
   - Ensure database user has CREATE privileges
   - Check if tables already exist with different owner

3. **Setup Already Complete**
   - Use `npm run db:reset` to clear completion marker
   - Or use `npm run db:force-setup` to ignore marker

### Manual Recovery

If automatic setup fails, you can run the SQL scripts manually:

```bash
# Connect to database
psql -h localhost -U postgres -d hrms

# Run scripts in order
\i database/00_init.sql
\i database/01_schema.sql
\i database/02_stored_procedures.sql
\i database/03_utility_procedures.sql
\i database/04_additional_procedures.sql
```

### Logs and Debugging

Setup progress is logged to the console with emoji indicators:
- 🔍 Checking status
- 🚀 Running setup
- ✅ Success
- ❌ Error
- ⚠️ Warning
- 💡 Helpful tips

For detailed SQL execution logs, check the database query logs.

## Files and Structure

### Core Files
- `utils/autoSetup.js` - Main auto-setup utility
- `src/utils/databaseSetup.js` - Database setup implementation
- `scripts/db-manage.js` - CLI management tool
- `scripts/start.js` - Pre-flight system checks

### SQL Scripts
- `database/00_init.sql` - Database initialization
- `database/01_schema.sql` - Schema creation
- `database/02_stored_procedures.sql` - Core procedures
- `database/03_utility_procedures.sql` - Utility procedures
- `database/04_additional_procedures.sql` - Additional procedures

### Markers
- `.db-setup-complete` - Setup completion marker file

## Development

### Adding New SQL Scripts

1. Create SQL file in `database/` directory
2. Add filename to scripts array in `src/utils/databaseSetup.js`
3. Ensure proper SQL syntax and error handling

### Modifying Setup Logic

The setup utility is modular and can be extended:
- `autoSetup.js` - High-level orchestration
- `databaseSetup.js` - Low-level database operations
- `db-manage.js` - CLI interface

### Testing Setup

```bash
# Reset and test setup
npm run db:reset
npm run db:setup

# Check status
npm run db:status

# Test server startup
npm start
```

## Production Deployment

### First Deployment
1. Ensure PostgreSQL is installed and running
2. Create database: `createdb hrms`
3. Set environment variables
4. Run: `npm start` (auto-setup will run)

### Updates and Migrations
For schema updates, create new migration scripts and update the setup utility to handle version checks and incremental updates.

### Security Considerations
- Use environment variables for database credentials
- Restrict database user permissions in production
- Consider using connection pooling for high-traffic environments
- Monitor setup logs for security issues
