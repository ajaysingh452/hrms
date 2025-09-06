const fs = require('fs').promises;
const path = require('path');
const { sequelize } = require('../config/database');

class DatabaseSetup {
  constructor() {
    this.setupCompleteFile = path.join(__dirname, '../../.db-setup-complete');
    this.scriptsPath = path.join(__dirname, '../../database');
    this.additionalScriptsPath = path.join(__dirname, '../../');
    
    this.scripts = [
      '00_init.sql',
      '01_schema.sql', 
      '02_stored_procedures.sql',
      '03_utility_procedures.sql',
      '04_additional_procedures.sql'
    ];
  }

  /**
   * Check if database setup has been completed
   */
  async isSetupComplete() {
    try {
      await fs.access(this.setupCompleteFile);
      return true;
    } catch (error) {
      return false;
    }
  }

  /**
   * Mark database setup as complete
   */
  async markSetupComplete() {
    const timestamp = new Date().toISOString();
    await fs.writeFile(this.setupCompleteFile, `Database setup completed at: ${timestamp}\n`);
  }

  /**
   * Check if database exists and is accessible
   */
  async checkDatabaseConnection() {
    try {
      await sequelize.authenticate();
      console.log('✅ Database connection established successfully.');
      return true;
    } catch (error) {
      console.error('❌ Unable to connect to the database:', error.message);
      return false;
    }
  }

  /**
   * Check if essential tables exist
   */
  async checkTablesExist() {
    try {
      const [results] = await sequelize.query(`
        SELECT table_name 
        FROM information_schema.tables 
        WHERE table_schema = 'public' 
        AND table_name IN ('employees', 'departments', 'designations', 'attendance', 'leaves')
      `);
      
      return results.length >= 5; // At least 5 core tables
    } catch (error) {
      console.log('⚠️  Tables check failed:', error.message);
      return false;
    }
  }

  /**
   * Read and execute SQL file
   */
  async executeSqlFile(filename) {
    try {
      let filePath;
      
      // Check in database folder first
      if (filename.startsWith('0') && filename.endsWith('.sql')) {
        filePath = path.join(this.scriptsPath, filename);
      } else if (filename === '04_additional_procedures.sql') {
        filePath = path.join(this.additionalScriptsPath, filename);
      } else {
        filePath = path.join(this.scriptsPath, filename);
      }

      console.log(`📄 Reading SQL file: ${filename}`);
      const sqlContent = await fs.readFile(filePath, 'utf8');
      
      // Remove comments and split by semicolon, but be careful with stored procedures
      const statements = this.splitSqlStatements(sqlContent);
      
      console.log(`⚡ Executing ${statements.length} SQL statements from ${filename}`);
      
      for (let i = 0; i < statements.length; i++) {
        const statement = statements[i].trim();
        if (statement && !statement.startsWith('--') && statement !== '') {
          try {
            await sequelize.query(statement);
          } catch (error) {
            // Log warning but continue for non-critical errors
            if (error.message.includes('already exists') || 
                error.message.includes('does not exist') ||
                error.message.includes('duplicate key')) {
              console.log(`⚠️  Warning in ${filename} (statement ${i + 1}): ${error.message}`);
            } else {
              console.error(`❌ Error in ${filename} (statement ${i + 1}): ${error.message}`);
              throw error;
            }
          }
        }
      }
      
      console.log(`✅ Successfully executed ${filename}`);
      return true;
    } catch (error) {
      console.error(`❌ Failed to execute ${filename}:`, error.message);
      throw error;
    }
  }

  /**
   * Smart SQL statement splitting that handles stored procedures
   */
  splitSqlStatements(sqlContent) {
    // Remove single-line comments
    sqlContent = sqlContent.replace(/--.*$/gm, '');
    
    // Remove multi-line comments but preserve /* in stored procedures
    sqlContent = sqlContent.replace(/\/\*[\s\S]*?\*\//g, '');
    
    const statements = [];
    let currentStatement = '';
    let inFunction = false;
    let dollarQuoteTag = null;
    let parenLevel = 0;
    
    const lines = sqlContent.split('\n');
    
    for (const line of lines) {
      const trimmedLine = line.trim();
      
      // Skip empty lines and comments
      if (!trimmedLine || trimmedLine.startsWith('--')) {
        continue;
      }
      
      // Handle PostgreSQL dollar quoting for functions
      const dollarMatch = trimmedLine.match(/\$([^$]*)\$/);
      if (dollarMatch) {
        if (!dollarQuoteTag) {
          dollarQuoteTag = dollarMatch[0];
          inFunction = true;
        } else if (dollarMatch[0] === dollarQuoteTag) {
          dollarQuoteTag = null;
          inFunction = false;
        }
      }
      
      // Track function/procedure blocks
      if (trimmedLine.toUpperCase().includes('CREATE OR REPLACE FUNCTION') ||
          trimmedLine.toUpperCase().includes('CREATE FUNCTION') ||
          trimmedLine.toUpperCase().includes('DO $$')) {
        inFunction = true;
      }
      
      // Track parentheses for complex statements
      parenLevel += (line.match(/\(/g) || []).length;
      parenLevel -= (line.match(/\)/g) || []).length;
      
      currentStatement += line + '\n';
      
      // Check for statement end
      if (trimmedLine.endsWith(';') && !inFunction && parenLevel === 0) {
        statements.push(currentStatement.trim());
        currentStatement = '';
      }
    }
    
    // Add any remaining statement
    if (currentStatement.trim()) {
      statements.push(currentStatement.trim());
    }
    
    return statements;
  }

  /**
   * Insert sample data after schema creation
   */
  async insertSampleData() {
    try {
      console.log('📊 Inserting sample data...');
      
      // Check if admin user already exists
      const [adminExists] = await sequelize.query(`
        SELECT id FROM employees WHERE employee_code = 'HRMS001' LIMIT 1
      `);
      
      if (adminExists.length > 0) {
        console.log('ℹ️  Sample data already exists, skipping insertion');
        return;
      }

      // Insert sample departments
      await sequelize.query(`
        INSERT INTO departments (name, description) VALUES 
        ('Human Resources', 'HR operations and employee management'),
        ('Information Technology', 'IT infrastructure and software development'),
        ('Finance', 'Financial operations and accounting'),
        ('Marketing', 'Marketing and brand management'),
        ('Operations', 'Business operations and logistics')
        ON CONFLICT (name) DO NOTHING
      `);

      // Get department IDs
      const [deptResults] = await sequelize.query(`
        SELECT id, name FROM departments WHERE name IN ('Human Resources', 'Information Technology')
      `);
      
      const hrDept = deptResults.find(d => d.name === 'Human Resources');
      const itDept = deptResults.find(d => d.name === 'Information Technology');

      // Insert sample designations
      if (hrDept && itDept) {
        await sequelize.query(`
          INSERT INTO designations (title, department_id, level, min_salary, max_salary) VALUES 
          ('HR Manager', '${hrDept.id}', 4, 80000, 120000),
          ('HR Executive', '${hrDept.id}', 3, 50000, 75000),
          ('IT Manager', '${itDept.id}', 4, 90000, 140000),
          ('Software Developer', '${itDept.id}', 3, 60000, 100000),
          ('Senior Developer', '${itDept.id}', 4, 80000, 130000)
          ON CONFLICT DO NOTHING
        `);

        // Get designation ID for HR Manager
        const [desigResults] = await sequelize.query(`
          SELECT id FROM designations WHERE title = 'HR Manager' AND department_id = '${hrDept.id}' LIMIT 1
        `);

        if (desigResults.length > 0) {
          const hrManagerDesig = desigResults[0];

          // Insert admin user
          await sequelize.query(`
            INSERT INTO employees (
              employee_code, first_name, last_name, email, phone,
              department_id, designation_id, joining_date, basic_salary, status
            ) VALUES (
              'HRMS001', 'System', 'Administrator', 'admin@hrms.com', '+1234567890',
              '${hrDept.id}', '${hrManagerDesig.id}', CURRENT_DATE, 100000, 'Active'
            )
            ON CONFLICT (employee_code) DO NOTHING
          `);

          console.log('✅ Sample data inserted successfully');
        }
      }
    } catch (error) {
      console.error('❌ Failed to insert sample data:', error.message);
      // Don't throw error as sample data is not critical
    }
  }

  /**
   * Run the complete database setup
   */
  async runSetup() {
    try {
      console.log('🚀 Starting database setup...');
      
      // Check if setup is already complete
      if (await this.isSetupComplete()) {
        console.log('ℹ️  Database setup already completed. Skipping...');
        return true;
      }

      // Check database connection
      const isConnected = await this.checkDatabaseConnection();
      if (!isConnected) {
        throw new Error('Database connection failed');
      }

      // Check if tables already exist
      const tablesExist = await this.checkTablesExist();
      if (tablesExist) {
        console.log('ℹ️  Database tables already exist. Marking setup as complete...');
        await this.markSetupComplete();
        return true;
      }

      // Execute all SQL scripts in order
      for (const script of this.scripts) {
        await this.executeSqlFile(script);
        
        // Add a small delay between scripts
        await new Promise(resolve => setTimeout(resolve, 500));
      }

      // Insert sample data
      await this.insertSampleData();

      // Mark setup as complete
      await this.markSetupComplete();
      
      console.log('🎉 Database setup completed successfully!');
      return true;
      
    } catch (error) {
      console.error('💥 Database setup failed:', error.message);
      console.error('Please check your database configuration and try again.');
      return false;
    }
  }

  /**
   * Force reset database setup (for development)
   */
  async resetSetup() {
    try {
      await fs.unlink(this.setupCompleteFile);
      console.log('🔄 Database setup reset. Will run on next startup.');
    } catch (error) {
      console.log('ℹ️  No previous setup found to reset.');
    }
  }

  /**
   * Get setup status information
   */
  async getSetupStatus() {
    const isComplete = await this.isSetupComplete();
    const isConnected = await this.checkDatabaseConnection();
    const tablesExist = await this.checkTablesExist();

    return {
      setupComplete: isComplete,
      databaseConnected: isConnected,
      tablesExist: tablesExist,
      scriptsPath: this.scriptsPath,
      scripts: this.scripts
    };
  }
}

module.exports = new DatabaseSetup();
