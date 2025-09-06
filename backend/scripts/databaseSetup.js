const fs = require('fs');
const path = require('path');
const sequelize = require('../src/config/database');

class DatabaseSetup {
    constructor() {
        this.setupMarkerFile = path.join(__dirname, '..', '.database-setup-complete');
        this.sqlFiles = [
            '../database/00_init.sql',
            '../database/01_schema.sql',
            '../database/02_stored_procedures.sql',
            '../database/03_utility_procedures.sql',
            '../database/04_additional_procedures.sql'
        ];
    }

    async isSetupComplete() {
        return fs.existsSync(this.setupMarkerFile);
    }

    async markSetupComplete() {
        const timestamp = new Date().toISOString();
        fs.writeFileSync(this.setupMarkerFile, `Database setup completed at: ${timestamp}\n`);
    }

    async clearSetupMarker() {
        if (fs.existsSync(this.setupMarkerFile)) {
            fs.unlinkSync(this.setupMarkerFile);
        }
    }

    parseSQLStatements(sqlContent) {
        const statements = [];
        let currentStatement = '';
        let inDollarQuote = false;
        let dollarTag = '';
        let inComment = false;
        let inStringLiteral = false;
        
        const lines = sqlContent.split('\n');
        
        for (let line of lines) {
            let trimmedLine = line.trim();
            
            // Skip empty lines and comments when not in a statement
            if (!currentStatement && (trimmedLine === '' || trimmedLine.startsWith('--'))) {
                continue;
            }
            
            let i = 0;
            while (i < line.length) {
                const char = line[i];
                const nextChar = line[i + 1];
                
                // Handle comments
                if (!inDollarQuote && !inStringLiteral && char === '-' && nextChar === '-') {
                    inComment = true;
                    break;
                }
                
                // Handle string literals
                if (!inDollarQuote && !inComment && char === "'") {
                    inStringLiteral = !inStringLiteral;
                }
                
                // Handle dollar quoting
                if (!inStringLiteral && !inComment && char === '$') {
                    if (!inDollarQuote) {
                        // Start of dollar quote
                        let tagEnd = line.indexOf('$', i + 1);
                        if (tagEnd !== -1) {
                            dollarTag = line.substring(i, tagEnd + 1);
                            inDollarQuote = true;
                            i = tagEnd;
                        }
                    } else {
                        // Check if this is the end of the current dollar quote
                        if (line.substring(i).startsWith(dollarTag)) {
                            inDollarQuote = false;
                            dollarTag = '';
                            i += dollarTag.length - 1;
                        }
                    }
                }
                
                i++;
            }
            
            currentStatement += line + '\n';
            inComment = false; // Reset comment flag for next line
            
            // Check for statement terminator (semicolon not in quotes)
            if (!inDollarQuote && !inStringLiteral) {
                if (trimmedLine.endsWith(';')) {
                    let statement = currentStatement.trim();
                    if (statement && statement !== ';') {
                        statements.push(statement);
                    }
                    currentStatement = '';
                }
            }
        }
        
        // Add any remaining statement
        if (currentStatement.trim() && currentStatement.trim() !== ';') {
            statements.push(currentStatement.trim());
        }
        
        return statements.filter(stmt => stmt.length > 0);
    }

    async executeSQLFile(filePath) {
        const fullPath = path.join(__dirname, filePath);
        
        if (!fs.existsSync(fullPath)) {
            console.warn(`⚠️  SQL file not found: ${fullPath}`);
            return false;
        }

        console.log(`📄 Executing: ${path.basename(fullPath)}`);
        
        try {
            const sqlContent = fs.readFileSync(fullPath, 'utf8');
            const statements = this.parseSQLStatements(sqlContent);
            
            console.log(`   Found ${statements.length} SQL statements`);
            
            let executedCount = 0;
            let skippedCount = 0;
            
            for (let i = 0; i < statements.length; i++) {
                const statement = statements[i];
                
                try {
                    await sequelize.query(statement);
                    executedCount++;
                } catch (error) {
                    // Check if it's a "already exists" error and skip
                    const errorMsg = error.message.toLowerCase();
                    if (errorMsg.includes('already exists') || 
                        errorMsg.includes('duplicate key') ||
                        errorMsg.includes('relation') && errorMsg.includes('already exists')) {
                        console.log(`   ⏭️  Skipping existing object (statement ${i + 1})`);
                        skippedCount++;
                        continue;
                    }
                    
                    console.error(`   ❌ Error in statement ${i + 1}:`);
                    console.error(`      ${error.message}`);
                    console.error(`      Statement: ${statement.substring(0, 100)}...`);
                    throw error;
                }
            }
            
            console.log(`   ✅ Completed: ${executedCount} executed, ${skippedCount} skipped`);
            return true;
            
        } catch (error) {
            console.error(`❌ Failed to execute ${path.basename(fullPath)}:`);
            console.error(`   ${error.message}`);
            return false;
        }
    }

    async setupDatabase() {
        console.log('🚀 Starting database setup...\n');
        
        try {
            // Test database connection
            await sequelize.authenticate();
            console.log('✅ Database connection successful\n');
            
            // Execute SQL files in order
            for (const sqlFile of this.sqlFiles) {
                const success = await this.executeSQLFile(sqlFile);
                if (!success) {
                    throw new Error(`Failed to execute ${sqlFile}`);
                }
                console.log(); // Add spacing between files
            }
            
            // Mark setup as complete
            await this.markSetupComplete();
            
            console.log('✅ Database setup completed successfully!\n');
            return true;
            
        } catch (error) {
            console.error('❌ Database setup failed:');
            console.error(`   ${error.message}\n`);
            return false;
        }
    }

    async getSetupStatus() {
        const isComplete = await this.isSetupComplete();
        
        const status = {
            setupComplete: isComplete,
            marker: this.setupMarkerFile,
            sqlFiles: this.sqlFiles.map(file => ({
                file: path.basename(file),
                path: path.join(__dirname, file),
                exists: fs.existsSync(path.join(__dirname, file))
            }))
        };
        
        if (isComplete) {
            try {
                const markerContent = fs.readFileSync(this.setupMarkerFile, 'utf8');
                status.setupTime = markerContent.trim();
            } catch (error) {
                status.setupTime = 'Unknown';
            }
        }
        
        return status;
    }

    async resetSetup() {
        console.log('🔄 Resetting database setup...\n');
        
        try {
            await this.clearSetupMarker();
            console.log('✅ Setup marker cleared\n');
            console.log('ℹ️  Run database setup again to reinitialize\n');
            return true;
        } catch (error) {
            console.error('❌ Failed to reset setup:');
            console.error(`   ${error.message}\n`);
            return false;
        }
    }
}

module.exports = DatabaseSetup;
