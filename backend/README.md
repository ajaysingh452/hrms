# HRMS Backend

This is the backend API for the HRMS (Human Resource Management System) with **automatic database setup**.

## 🚀 Quick Start

### Automatic Setup (Recommended)
The easiest way to get started:

```bash
# Install dependencies
npm install

# Start server with automatic database setup
npm start
```

The system will automatically:
- ✅ Check database connection
- ✅ Create all tables and stored procedures
- ✅ Insert sample data
- ✅ Start the server

### Manual Setup
If you prefer manual control:

```bash
# Install dependencies
npm install

# Check system requirements  
npm run db:status

# Run database setup manually
npm run db:setup

# Start server
npm run start:direct
```

## 📋 Prerequisites

- **Node.js** 14 or higher
- **PostgreSQL** 12 or higher
- **Database**: Create a PostgreSQL database named `hrms`

```sql
-- Create database
CREATE DATABASE hrms;

-- Create user (optional)
CREATE USER hrms_user WITH PASSWORD 'your_password';
GRANT ALL PRIVILEGES ON DATABASE hrms TO hrms_user;
```

## ⚙️ Configuration

Create a `.env` file in the root directory:
```env
# Database Configuration
DB_HOST=localhost
DB_PORT=5432
DB_NAME=hrms
DB_USER=postgres
DB_PASSWORD=postgres

# Server Configuration
PORT=5000
NODE_ENV=development

# Skip automatic database setup (optional)
SKIP_DB_SETUP=false
```

## API Documentation

Once the server is running, visit:
- API Documentation: http://localhost:5000/api-docs
- Health Check: http://localhost:5000/health

## Authentication

This API uses Basic Authentication. Include the following header in your requests:
```
Authorization: Basic <base64(username:password)>
```

Default credentials (change in production):
- Username: admin
- Password: password

## Project Structure

```
src/
├── config/          # Database and other configurations
├── controllers/     # Route controllers
├── middleware/      # Custom middleware
├── models/         # Database models (Sequelize)
├── routes/         # API routes
├── services/       # Business logic services
└── utils/          # Utility functions
```

## Available Endpoints

- `/api/auth` - Authentication
- `/api/employees` - Employee management
- `/api/attendance` - Attendance tracking
- `/api/leave` - Leave management
- `/api/payroll` - Payroll processing
- `/api/performance` - Performance management
- `/api/recruitment` - Recruitment management
- `/api/training` - Training & development
- `/api/dashboard` - Dashboard & analytics
- `/api/onboarding` - Employee onboarding
- `/api/exit` - Exit process management
