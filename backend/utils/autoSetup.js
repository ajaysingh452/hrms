const databaseSetup = require('../src/utils/databaseSetup');

/**
 * Database Auto-Setup Utility
 * Automatically runs database setup on first server start
 */
class DatabaseAutoSetup {
    constructor() {
        this.setupPromise = null;
    }

    /**
     * Initialize database setup if needed
     * Returns a promise that resolves when setup is complete or not needed
     */
    async initialize() {
        // Prevent multiple simultaneous setup attempts
        if (this.setupPromise) {
            return this.setupPromise;
        }

        this.setupPromise = this._performSetup();
        return this.setupPromise;
    }

    async _performSetup() {
        try {
            console.log('🔍 Checking database setup status...');
            
            const status = await databaseSetup.getSetupStatus();
            
            if (status.setupComplete) {
                console.log('✅ Database setup already completed');
                return { success: true, alreadySetup: true };
            }

            if (!status.databaseConnected) {
                console.log('❌ Cannot connect to database');
                console.log('💡 Please check your database configuration in config/database.js');
                return { success: false, reason: 'Database connection failed' };
            }

            if (status.tablesExist) {
                console.log('📊 Database tables already exist, marking setup as complete...');
                await databaseSetup.markSetupComplete();
                return { success: true, tablesExisted: true };
            }

            console.log('🚀 Running automatic database setup...');
            const setupSuccess = await databaseSetup.runSetup();
            
            if (setupSuccess) {
                console.log('🎉 Automatic database setup completed successfully!');
                return { success: true, autoSetup: true };
            } else {
                console.log('❌ Automatic database setup failed');
                console.log('💡 Run "npm run db:setup" manually for detailed error information');
                return { success: false, reason: 'Setup script failed' };
            }

        } catch (error) {
            console.error('💥 Error during database auto-setup:', error.message);
            console.log('💡 Run "npm run db:setup" manually to diagnose the issue');
            return { success: false, reason: error.message };
        }
    }

    /**
     * Check if auto-setup should be skipped
     */
    shouldSkipSetup() {
        return process.argv.includes('--skip-setup') || 
               process.argv.includes('--skip-db-setup') ||
               process.env.SKIP_DB_SETUP === 'true';
    }

    /**
     * Get setup status for health checks
     */
    async getStatus() {
        try {
            return await databaseSetup.getSetupStatus();
        } catch (error) {
            return {
                setupComplete: false,
                databaseConnected: false,
                tablesExist: false,
                error: error.message
            };
        }
    }
}

module.exports = new DatabaseAutoSetup();
