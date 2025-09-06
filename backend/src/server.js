const express = require('express');
const { Sequelize } = require('sequelize');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const compression = require('compression');
const rateLimit = require('express-rate-limit');
const basicAuth = require('express-basic-auth');
const swaggerJsdoc = require('swagger-jsdoc');
const swaggerUi = require('swagger-ui-express');
require('dotenv').config();

// Import database setup utilities
const databaseSetup = require('./utils/databaseSetup');
const autoSetup = require('../utils/autoSetup');

// Import routes
const authRoutes = require('./routes/auth');
const employeeRoutes = require('./routes/employee');
const attendanceRoutes = require('./routes/attendance');
const leaveRoutes = require('./routes/leave');
const payrollRoutes = require('./routes/payroll');
const performanceRoutes = require('./routes/performance');
const recruitmentRoutes = require('./routes/recruitment');
const trainingRoutes = require('./routes/training');
const dashboardRoutes = require('./routes/dashboard');
const onboardingRoutes = require('./routes/onboarding');
const exitRoutes = require('./routes/exit');

// Import middleware
const errorHandler = require('./middleware/errorHandler');
const { notFound } = require('./middleware/notFound');

const app = express();
const PORT = process.env.PORT || 5000;

// Security middleware
app.use(helmet());
app.use(compression());

// Rate limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
  message: 'Too many requests from this IP, please try again later.'
});
app.use('/api', limiter);

// CORS configuration
app.use(cors({
  origin: process.env.FRONTEND_URL || 'http://localhost:3000',
  credentials: true
}));

// Body parsing middleware
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Logging
app.use(morgan('combined'));

// Basic Authentication middleware
const basicAuthMiddleware = basicAuth({
  users: { 
    [process.env.BASIC_AUTH_USERNAME || 'admin']: process.env.BASIC_AUTH_PASSWORD || 'password'
  },
  challenge: true,
  realm: 'HRMS System'
});

// Apply basic auth to all API routes except health check
app.use('/api', basicAuthMiddleware);

// Static files
app.use('/uploads', express.static('uploads'));

// Swagger configuration
const swaggerOptions = {
  definition: {
    openapi: '3.0.0',
    info: {
      title: 'HRMS API',
      version: '1.0.0',
      description: 'Human Resource Management System API',
    },
    servers: [
      {
        url: `http://localhost:${PORT}/api`,
        description: 'Development server',
      },
    ],
    components: {
      securitySchemes: {
        basicAuth: {
          type: 'http',
          scheme: 'basic',
        },
      },
    },
    security: [
      {
        basicAuth: [],
      },
    ],
  },
  apis: ['./src/routes/*.js'], // Path to the API docs
};

const swaggerSpecs = swaggerJsdoc(swaggerOptions);
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(swaggerSpecs));

// Health check endpoint with database status
app.get('/health', async (req, res) => {
  try {
    const setupStatus = await autoSetup.getStatus();
    res.status(200).json({
      status: 'OK',
      timestamp: new Date().toISOString(),
      uptime: process.uptime(),
      environment: process.env.NODE_ENV || 'development',
      database: {
        connected: setupStatus.databaseConnected,
        setupComplete: setupStatus.setupComplete,
        tablesExist: setupStatus.tablesExist,
        error: setupStatus.error || null
      }
    });
  } catch (error) {
    res.status(500).json({
      status: 'ERROR',
      timestamp: new Date().toISOString(),
      error: error.message,
      database: {
        connected: false,
        setupComplete: false,
        tablesExist: false,
        error: error.message
      }
    });
  }
});

// Database setup endpoint (for manual setup)
app.get('/api/setup', basicAuthMiddleware, async (req, res) => {
  try {
    const setupStatus = await databaseSetup.getSetupStatus();
    res.json({
      success: true,
      status: setupStatus,
      message: 'Database setup status retrieved successfully'
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Failed to get database setup status',
      error: error.message
    });
  }
});

// Force database setup endpoint (for development)
app.post('/api/setup/run', basicAuthMiddleware, async (req, res) => {
  try {
    console.log('🔧 Manual database setup requested...');
    const success = await databaseSetup.runSetup();
    
    if (success) {
      res.json({
        success: true,
        message: 'Database setup completed successfully!'
      });
    } else {
      res.status(500).json({
        success: false,
        message: 'Database setup failed. Check server logs for details.'
      });
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Database setup failed',
      error: error.message
    });
  }
});

// Reset database setup endpoint (for development)
app.post('/api/setup/reset', basicAuthMiddleware, async (req, res) => {
  try {
    await databaseSetup.resetSetup();
    res.json({
      success: true,
      message: 'Database setup reset successfully. Restart server to run setup again.'
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Failed to reset database setup',
      error: error.message
    });
  }
});

// API routes
app.use('/api/auth', authRoutes);
app.use('/api/employees', employeeRoutes);
app.use('/api/attendance', attendanceRoutes);
app.use('/api/leave', leaveRoutes);
app.use('/api/payroll', payrollRoutes);
app.use('/api/performance', performanceRoutes);
app.use('/api/recruitment', recruitmentRoutes);
app.use('/api/training', trainingRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/onboarding', onboardingRoutes);
app.use('/api/exit', exitRoutes);

// 404 handler
app.use(notFound);

// Error handling middleware
app.use(errorHandler);

// PostgreSQL connection
const sequelize = new Sequelize(process.env.DATABASE_URL || 'postgresql://username:password@localhost:5432/hrms', {
  dialect: 'postgres',
  logging: process.env.NODE_ENV === 'development' ? console.log : false,
  pool: {
    max: 5,
    min: 0,
    acquire: 30000,
    idle: 10000
  }
});

// Database initialization and server startup
async function startServer() {
  try {
    console.log('🔍 Checking database connection...');
    
    // Test database connection
    await sequelize.authenticate();
    console.log('✅ Connected to PostgreSQL');
    
    // Run automatic database setup if needed (unless skipped)
    if (!autoSetup.shouldSkipSetup()) {
      console.log('🔧 Running automatic database setup check...');
      const setupResult = await autoSetup.initialize();
      
      if (setupResult.success) {
        if (setupResult.alreadySetup) {
          console.log('✅ Database setup already completed');
        } else if (setupResult.tablesExisted) {
          console.log('✅ Database tables found and setup marked complete');
        } else if (setupResult.autoSetup) {
          console.log('✅ Automatic database setup completed successfully');
        }
      } else {
        console.error('❌ Automatic database setup failed:', setupResult.reason);
        console.log('💡 Server will start but may not function properly');
        console.log('💡 Run "npm run db:setup" manually or access /api/setup/run');
      }
    } else {
      console.log('⏭️  Database setup skipped (--skip-setup flag detected)');
    }
    
    // Start the server
    const server = app.listen(PORT, () => {
      console.log(`🚀 Server running on port ${PORT}`);
      console.log(`📚 API Documentation: http://localhost:${PORT}/api-docs`);
      console.log(`🏥 Health Check: http://localhost:${PORT}/health`);
      console.log(`🔧 Database Setup: http://localhost:${PORT}/api/setup`);
      console.log('✅ HRMS system is ready to use!');
    });

    // Graceful shutdown
    process.on('SIGTERM', () => {
      console.log('SIGTERM received. Shutting down gracefully...');
      server.close(() => {
        sequelize.close().then(() => {
          console.log('PostgreSQL connection closed.');
          process.exit(0);
        });
      });
    });

    process.on('SIGINT', () => {
      console.log('SIGINT received. Shutting down gracefully...');
      server.close(() => {
        sequelize.close().then(() => {
          console.log('PostgreSQL connection closed.');
          process.exit(0);
        });
      });
    });

  } catch (error) {
    console.error('❌ Failed to start server:', error);
    console.error('💡 Please check your database configuration and try again.');
    process.exit(1);
  }
}

// Start the application
startServer();

module.exports = app;
