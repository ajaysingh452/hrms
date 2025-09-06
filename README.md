# HRMS (Human Resource Management System)

A comprehensive Human Resource Management System built with Node.js, Express.js, and PostgreSQL. This system provides complete HR functionality including employee management, attendance tracking, leave management, payroll processing, performance reviews, and more.

## 🚀 Features

### Core Modules

1. **Employee Management**
   - Complete employee lifecycle management
   - Department and designation management
   - Employee profiles with documents
   - Bulk employee import/export
   - Employee search and filtering

2. **Attendance Management**
   - Daily attendance tracking
   - Multiple attendance statuses (Present, Absent, Late, Half Day)
   - Bulk attendance upload
   - Attendance reports and analytics
   - GPS-based attendance (configurable)

3. **Leave Management**
   - Multiple leave types (Annual, Sick, Maternity, etc.)
   - Leave application workflow
   - Approval/rejection system
   - Leave balance tracking
   - Leave calendars and reports

4. **Payroll Management**
   - Automated payroll generation
   - Overtime calculation
   - Bonus and deduction management
   - Payslip generation
   - Payroll reports and analytics

5. **Performance Management**
   - Performance review cycles
   - Goal setting and tracking
   - 360-degree feedback
   - Performance analytics
   - Rating systems

6. **Recruitment Management**
   - Job posting management
   - Application tracking system
   - Interview scheduling
   - Candidate evaluation
   - Hiring workflow

7. **Training & Development**
   - Training program management
   - Employee enrollment
   - Progress tracking
   - Certification management

8. **Onboarding & Exit**
   - New employee onboarding
   - Document collection
   - Exit process management
   - Asset return tracking

9. **Dashboard & Analytics**
   - Real-time HR metrics
   - Interactive dashboards
   - Custom reports
   - Data visualization

## 🛠 Technology Stack

- **Backend**: Node.js, Express.js
- **Database**: PostgreSQL
- **ORM**: Sequelize
- **Authentication**: Basic Auth
- **Documentation**: Swagger/OpenAPI
- **Architecture**: RESTful APIs with stored procedures

## 📋 Prerequisites

- Node.js (v14 or higher)
- PostgreSQL (v12 or higher)
- npm or yarn

## ⚙️ Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd HRMS
   ```

2. **Install dependencies**
   ```bash
   cd backend
   npm install
   ```

3. **Database Setup (Automatic)**
   
   The simplest way is to let the system set up the database automatically:
   
   ```bash
   # Create PostgreSQL database first
   createdb hrms
   
   # Update database credentials in src/config/database.js if needed
   # Then start the server - database setup will run automatically
   npm start
   ```
   
   **Alternative: Manual Database Setup**
   ```bash
   # Check database status
   npm run db:status
   
   # Run database setup manually
   npm run db:setup
   
   # Or force setup (ignores previous setup status)
   npm run db:force-setup
   ```

4. **Environment Configuration**
   
   Update `src/config/database.js` with your database credentials:
   ```javascript
   const config = {
     host: 'your-host',        // Default: localhost
     port: 5432,               // Default: 5432
     database: 'hrms',
     username: 'your-username',
     password: 'your-password'
   };
   ```

5. **Start the application**
   ```bash
   # Start with pre-flight checks
   npm start
   
   # Or start directly (skip checks)
   npm run start:direct
   ```

   The server will start on `http://localhost:3000`

## 📖 API Documentation

The API documentation is available via Swagger UI:
- **Local**: `http://localhost:3000/api-docs`
- **Authentication**: Basic Auth (default: admin/password)

### API Endpoints Overview

```
Authentication:
- POST /auth/login          - User login

Employee Management:
- GET    /employees         - Get all employees
- POST   /employees         - Create employee
- GET    /employees/:id     - Get employee by ID
- PUT    /employees/:id     - Update employee
- DELETE /employees/:id     - Delete employee
- POST   /employees/bulk    - Bulk import employees

Attendance:
- GET    /attendance        - Get attendance records
- POST   /attendance        - Mark attendance
- POST   /attendance/bulk   - Bulk attendance upload
- GET    /attendance/report - Attendance reports

Leave Management:
- GET    /leave             - Get leave applications
- POST   /leave/apply       - Apply for leave
- PUT    /leave/:id/approve - Approve leave
- PUT    /leave/:id/reject  - Reject leave
- GET    /leave/balance     - Get leave balance

Payroll:
- POST   /payroll/generate  - Generate payroll
- GET    /payroll           - Get payroll records
- GET    /payroll/:id       - Get payroll by ID
- PUT    /payroll/:id       - Update payroll
- GET    /payroll/summary   - Payroll summary

Performance:
- GET    /performance       - Get reviews
- POST   /performance       - Create review
- PUT    /performance/:id   - Update review
- GET    /performance/analytics - Performance analytics

Dashboard:
- GET    /dashboard/stats   - Dashboard statistics
- GET    /dashboard/attendance-summary - Attendance summary
- GET    /dashboard/leave-summary - Leave summary
```

## 🗃 Database Schema

The system uses PostgreSQL with the following key tables:

- `employees` - Employee master data
- `departments` - Department information
- `designations` - Job designations
- `attendance` - Daily attendance records
- `leaves` - Leave applications and balances
- `payroll` - Payroll records
- `performance_reviews` - Performance evaluations
- `job_postings` - Recruitment job postings
- `training_programs` - Training and development

### Key Features:
- **Stored Procedures**: All business logic implemented as PostgreSQL stored procedures
- **JSON Responses**: Consistent JSON format for all API responses
- **Triggers**: Automated data management with database triggers
- **Indexes**: Optimized queries with proper indexing
- **Constraints**: Data integrity with foreign keys and constraints

## 🔧 Configuration

### Database Configuration
Located in `src/config/database.js`:
- Connection settings
- Pool configuration  
- Stored procedure utilities
- Query execution helpers

### Authentication
Basic Authentication middleware:
- Default credentials: `admin/password`
- Configurable in `src/middleware/auth.js`
- Applied to all protected routes

### Logging
- Request/response logging
- Error tracking
- Debug information
- Configurable log levels

## 🚀 Deployment

### Quick Start
```bash
# Install dependencies and start with automatic setup
npm install
npm start
```

### Manual Setup
```bash
# Check system requirements
npm run db:status

# Setup database manually
npm run db:setup

# Start server
npm run start:direct
```

### Development
```bash
npm run dev
```

### Production
```bash
npm run start:direct
```

### Available Scripts
```bash
npm start                  # Start with pre-flight checks and auto-setup
npm run start:direct       # Start server directly (no checks)
npm run start:skip-checks  # Start with checks skipped
npm run dev               # Development mode with nodemon
npm run db:setup          # Run database setup
npm run db:status         # Check database status
npm run db:reset          # Reset database setup
npm run db:force-setup    # Force run database setup
```

### Environment Variables
Create a `.env` file for environment-specific configuration:
```env
NODE_ENV=production
PORT=3000
DB_HOST=your-db-host
DB_PORT=5432
DB_NAME=hrms
DB_USER=your-username
DB_PASS=your-password
```

## 📊 Business Logic

### Stored Procedures Architecture
All business logic is implemented using PostgreSQL stored procedures that return JSON responses:

1. **Consistency**: Uniform JSON response format across all APIs
2. **Performance**: Database-level processing for complex operations
3. **Maintainability**: Business logic centralized in database
4. **Flexibility**: Easy to modify business rules without API changes

### Key Business Rules
- **Attendance**: Automatic late marking based on configurable time
- **Leave**: Balance validation and approval workflow
- **Payroll**: Automated calculations with overtime and deductions
- **Performance**: Rating validations and review cycles
- **Employee**: Hierarchical department structure

## 🔐 Security Features

- Basic Authentication for API access
- Input validation and sanitization
- SQL injection prevention through parameterized queries
- Error handling without sensitive data exposure
- CORS configuration for cross-origin requests

## 📈 Performance Optimization

- Database connection pooling
- Optimized SQL queries with proper indexing
- Pagination for large datasets
- Efficient JSON aggregation in stored procedures
- Minimal data transfer with selective field returns

## 🧪 Testing

Run tests with:
```bash
npm test
```

Test coverage includes:
- API endpoint testing
- Database stored procedure testing
- Authentication testing
- Business logic validation

## � Development Guidelines

### Adding New Features
1. Create database schema changes in appropriate SQL files
2. Implement stored procedures with JSON responses
3. Create controller functions using `dbUtils.callProcedure`
4. Add route definitions with Swagger documentation
5. Update tests and documentation

### Code Structure
```
backend/
├── src/
│   ├── config/          # Database and app configuration
│   ├── controllers/     # API controllers
│   ├── middleware/      # Authentication and error handling
│   ├── models/          # Sequelize models (reference only)
│   └── routes/          # API route definitions
├── database/            # Database scripts
├── templates/           # Document templates
└── uploads/            # File uploads
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -am 'Add new feature'`)
4. Push to the branch (`git push origin feature/new-feature`)
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support

For support and questions:
- Create an issue in the repository
- Check the API documentation at `/api-docs`
- Review the database schema and stored procedures

## 🔄 Version History

- **v1.0.0** - Initial release with core HR modules
- **v1.1.0** - Added performance management and advanced reporting
- **v1.2.0** - Enhanced payroll processing and dashboard analytics

---

**Built with ❤️ for efficient Human Resource Management**
│   │   └── utils/
│   ├── uploads/
│   └── templates/
├── frontend/
│   ├── src/
│   │   ├── components/
│   │   ├── pages/
│   │   ├── services/
│   │   ├── store/
│   │   └── utils/
│   └── public/
└── docs/
```

## 🚀 Getting Started

### Prerequisites
- Node.js (v14 or higher)
- PostgreSQL (v12 or higher)
- npm or yarn

### Installation

1. Clone the repository
```bash
git clone <repository-url>
cd HRMS
```

2. Install backend dependencies
```bash
cd backend
npm install
```

3. Install frontend dependencies
```bash
cd ../frontend
npm install
```

4. Set up environment variables
```bash
# Backend .env
PORT=5000
DATABASE_URL=postgresql://postgres:postgres@172.17.63.32:5432/hrms
BASIC_AUTH_USERNAME=admin
BASIC_AUTH_PASSWORD=your_secure_password
EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USER=your_email@gmail.com
EMAIL_PASS=your_app_password
```

5. Start the development servers
```bash
# Terminal 1 - Backend
cd backend
npm run dev

# Terminal 2 - Frontend
cd frontend
npm start
```

## 📝 API Documentation

The API documentation will be available at `http://localhost:5000/api-docs` when the server is running.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## 📄 License

This project is licensed under the MIT License.
