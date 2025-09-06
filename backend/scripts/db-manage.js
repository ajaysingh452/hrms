#!/usr/bin/env node

const databaseSetup = require('../src/utils/databaseSetup');
const { program } = require('commander');

program
  .name('hrms-db')
  .description('HRMS Database Management CLI')
  .version('1.0.0');

program
  .command('setup')
  .description('Run database setup (creates tables, procedures, and sample data)')
  .action(async () => {
    console.log('🚀 Running HRMS database setup...\n');
    
    try {
      const success = await databaseSetup.runSetup();
      
      if (success) {
        console.log('\n🎉 Database setup completed successfully!');
        process.exit(0);
      } else {
        console.log('\n❌ Database setup failed!');
        process.exit(1);
      }
    } catch (error) {
      console.error('\n💥 Error during database setup:', error.message);
      process.exit(1);
    }
  });

program
  .command('status')
  .description('Check database setup status')
  .action(async () => {
    console.log('🔍 Checking database status...\n');
    
    try {
      const status = await databaseSetup.getSetupStatus();
      
      console.log('📊 Database Status:');
      console.log(`   Setup Complete: ${status.setupComplete ? '✅' : '❌'}`);
      console.log(`   Database Connected: ${status.databaseConnected ? '✅' : '❌'}`);
      console.log(`   Tables Exist: ${status.tablesExist ? '✅' : '❌'}`);
      console.log(`   Scripts Path: ${status.scriptsPath}`);
      console.log(`   Scripts Found: ${status.scripts.length}`);
      
      if (status.scripts.length > 0) {
        console.log('\n📄 Available Scripts:');
        status.scripts.forEach((script, index) => {
          console.log(`   ${index + 1}. ${script}`);
        });
      }
      
    } catch (error) {
      console.error('\n💥 Error checking database status:', error.message);
      process.exit(1);
    }
  });

program
  .command('reset')
  .description('Reset database setup (removes setup marker)')
  .action(async () => {
    console.log('🔄 Resetting database setup...\n');
    
    try {
      await databaseSetup.resetSetup();
      console.log('✅ Database setup reset successfully!');
      console.log('💡 Restart the server or run "npm run db:setup" to run setup again.');
    } catch (error) {
      console.error('\n💥 Error resetting database setup:', error.message);
      process.exit(1);
    }
  });

program
  .command('force-setup')
  .description('Force run database setup (ignores previous setup status)')
  .action(async () => {
    console.log('🔧 Force running database setup...\n');
    
    try {
      // Reset first, then setup
      await databaseSetup.resetSetup();
      const success = await databaseSetup.runSetup();
      
      if (success) {
        console.log('\n🎉 Force database setup completed successfully!');
        process.exit(0);
      } else {
        console.log('\n❌ Force database setup failed!');
        process.exit(1);
      }
    } catch (error) {
      console.error('\n💥 Error during force database setup:', error.message);
      process.exit(1);
    }
  });

// Handle unknown commands
program.on('command:*', function (operands) {
  console.error(`❌ Unknown command: ${operands[0]}`);
  console.log('💡 Use --help to see available commands');
  process.exit(1);
});

// Show help if no command provided
if (!process.argv.slice(2).length) {
  program.outputHelp();
  console.log('\n💡 Examples:');
  console.log('  npm run db:setup     # Run database setup');
  console.log('  npm run db:status    # Check database status');
  console.log('  npm run db:reset     # Reset database setup');
}

program.parse();
