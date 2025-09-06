const { Sequelize, QueryTypes } = require('sequelize');
require('dotenv').config();

const sequelize = new Sequelize(process.env.DATABASE_URL || 'postgresql://postgres:postgres@172.17.63.32:5432/hrms', {
  dialect: 'postgres',
  logging: process.env.NODE_ENV === 'development' ? console.log : false,
  pool: {
    max: 10,
    min: 0,
    acquire: 60000,
    idle: 10000
  },
  dialectOptions: {
    ssl: process.env.NODE_ENV === 'production' ? {
      require: true,
      rejectUnauthorized: false
    } : false
  },
  define: {
    timestamps: true,
    underscored: true,
    freezeTableName: true
  }
});

// Database utility functions
const dbUtils = {
  // Execute stored procedure with JSON response
  async callProcedure(procedureName, params = []) {
    try {
      const paramPlaceholders = params.map((_, index) => `$${index + 1}`).join(', ');
      const query = `SELECT ${procedureName}(${paramPlaceholders}) as result`;
      
      const result = await sequelize.query(query, {
        bind: params,
        type: QueryTypes.SELECT
      });
      
      return result[0]?.result || null;
    } catch (error) {
      console.error(`Error calling procedure ${procedureName}:`, error);
      throw error;
    }
  },

  // Execute custom query with JSON response
  async executeQuery(query, params = [], options = {}) {
    try {
      return await sequelize.query(query, {
        bind: params,
        type: options.type || QueryTypes.SELECT,
        ...options
      });
    } catch (error) {
      console.error('Database query error:', error);
      throw error;
    }
  },

  // Transaction wrapper
  async withTransaction(callback) {
    const transaction = await sequelize.transaction();
    try {
      const result = await callback(transaction);
      await transaction.commit();
      return result;
    } catch (error) {
      await transaction.rollback();
      throw error;
    }
  }
};

// Test database connection
const testConnection = async () => {
  try {
    await sequelize.authenticate();
    console.log('✅ Database connection established successfully.');
  } catch (error) {
    console.error('❌ Unable to connect to the database:', error);
    throw error;
  }
};

// Initialize database
const initializeDatabase = async () => {
  try {
    await testConnection();
    
    // Create database extensions if needed
    await sequelize.query(`
      CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
      CREATE EXTENSION IF NOT EXISTS "pg_trgm";
    `);
    
    console.log('✅ Database extensions created successfully.');
  } catch (error) {
    console.error('❌ Database initialization failed:', error);
    throw error;
  }
};

module.exports = {
  sequelize,
  dbUtils,
  testConnection,
  initializeDatabase,
  QueryTypes
};
