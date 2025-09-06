#!/usr/bin/env node

const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

console.log('🚀 HRMS Startup Script\n');

// Check Node.js version
function checkNodeVersion() {
  const version = process.version;
  const major = parseInt(version.slice(1).split('.')[0]);
  
  console.log(`📦 Node.js version: ${version}`);
  
  if (major < 14) {
    console.error('❌ Node.js version 14 or higher is required');
    process.exit(1);
  }
  
  console.log('✅ Node.js version check passed');
}

// Check if PostgreSQL is available
function checkPostgreSQL() {
  try {
    const result = execSync('psql --version', { encoding: 'utf8', stdio: 'pipe' });
    console.log(`🐘 PostgreSQL: ${result.trim()}`);
    console.log('✅ PostgreSQL is available');
    return true;
  } catch (error) {
    console.log('⚠️  PostgreSQL not found in PATH');
    console.log('💡 Make sure PostgreSQL is installed and added to PATH');
    return false;
  }
}

// Check if database exists
function checkDatabase() {
  try {
    const dbName = process.env.DB_NAME || 'hrms';
    const result = execSync(`psql -lqt | cut -d \\| -f 1 | grep -qw ${dbName}`, { 
      encoding: 'utf8', 
      stdio: 'pipe' 
    });
    console.log(`✅ Database '${dbName}' exists`);
    return true;
  } catch (error) {
    console.log(`⚠️  Database 'hrms' might not exist`);
    console.log('💡 Create database with: createdb hrms');
    return false;
  }
}

// Check required files
function checkRequiredFiles() {
  const requiredFiles = [
    'src/server.js',
    'src/config/database.js',
    'src/utils/databaseSetup.js',
    'database/00_init.sql',
    'database/01_schema.sql',
    'database/02_stored_procedures.sql',
    'database/03_utility_procedures.sql',
    '04_additional_procedures.sql'
  ];
  
  console.log('📂 Checking required files...');
  
  let allFilesExist = true;
  
  for (const file of requiredFiles) {
    const filePath = path.join(__dirname, '..', file);
    if (fs.existsSync(filePath)) {
      console.log(`   ✅ ${file}`);
    } else {
      console.log(`   ❌ ${file} - MISSING`);
      allFilesExist = false;
    }
  }
  
  return allFilesExist;
}

// Check npm dependencies
function checkDependencies() {
  console.log('📦 Checking npm dependencies...');
  
  try {
    const packageJson = require('../package.json');
    const nodeModulesPath = path.join(__dirname, '..', 'node_modules');
    
    if (!fs.existsSync(nodeModulesPath)) {
      console.log('❌ node_modules not found');
      console.log('💡 Run: npm install');
      return false;
    }
    
    const criticalDeps = ['express', 'sequelize', 'pg', 'commander'];
    let allDepsExist = true;
    
    for (const dep of criticalDeps) {
      const depPath = path.join(nodeModulesPath, dep);
      if (fs.existsSync(depPath)) {
        console.log(`   ✅ ${dep}`);
      } else {
        console.log(`   ❌ ${dep} - MISSING`);
        allDepsExist = false;
      }
    }
    
    return allDepsExist;
  } catch (error) {
    console.log('❌ Error checking dependencies:', error.message);
    return false;
  }
}

// Display environment info
function displayEnvironment() {
  console.log('\n🌍 Environment Information:');
  console.log(`   NODE_ENV: ${process.env.NODE_ENV || 'not set'}`);
  console.log(`   PORT: ${process.env.PORT || '5000'}`);
  console.log(`   DATABASE_URL: ${process.env.DATABASE_URL ? '***configured***' : 'not set'}`);
  console.log(`   BASIC_AUTH_USERNAME: ${process.env.BASIC_AUTH_USERNAME || 'admin'}`);
}

// Main startup check
async function main() {
  let canStart = true;
  
  try {
    // Run all checks
    checkNodeVersion();
    
    if (!checkPostgreSQL()) {
      canStart = false;
    }
    
    if (!checkDatabase()) {
      canStart = false;
    }
    
    if (!checkRequiredFiles()) {
      console.log('\n❌ Some required files are missing');
      canStart = false;
    }
    
    if (!checkDependencies()) {
      console.log('\n❌ Some npm dependencies are missing');
      canStart = false;
    }
    
    displayEnvironment();
    
    if (canStart) {
      console.log('\n🎉 All checks passed! Starting HRMS server...\n');
      
      // Start the server
      require('../src/server.js');
      
    } else {
      console.log('\n❌ Pre-startup checks failed. Please fix the issues above before starting the server.');
      console.log('\n💡 Quick Fix Commands:');
      console.log('   npm install                    # Install dependencies');
      console.log('   createdb hrms                  # Create database');
      console.log('   npm run db:setup               # Setup database');
      console.log('   npm start                      # Start server');
      process.exit(1);
    }
    
  } catch (error) {
    console.error('💥 Startup error:', error.message);
    process.exit(1);
  }
}

// Handle command line arguments
if (process.argv.includes('--skip-checks')) {
  console.log('⚠️  Skipping pre-startup checks...\n');
  require('../src/server.js');
} else {
  main();
}
