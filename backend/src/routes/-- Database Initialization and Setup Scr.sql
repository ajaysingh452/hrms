-- Database Initialization and Setup Script
-- Run this script to set up the complete HRMS database

-- Create database if it doesn't exist (run this separately if needed)
-- CREATE DATABASE hrms;

-- Connect to the database
-- \c hrms;

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Display database information
SELECT 'HRMS Database Setup Started' as status, current_database() as database, current_user as user, now() as timestamp;

-- Source the schema creation script
-- Note: In production, you would run these scripts separately or use a migration tool
/*\echo 'Creating database schema...'
\i 01_schema.sql

\echo 'Creating stored procedures...'
\i 02_stored_procedures.sql

\echo 'Creating utility procedures...'
\i 03_utility_procedures.sql

-- Insert sample data for testing
\echo 'Inserting sample data...'
*/
-- Insert sample admin user
DO $$
DECLARE
    v_dept_id UUID;
    v_designation_id UUID;
    v_admin_id UUID;
BEGIN
    -- Get HR department ID
    SELECT id INTO v_dept_id FROM departments WHERE name = 'Human Resources';
    
    -- Get HR Manager designation ID
    SELECT id INTO v_designation_id FROM designations 
    WHERE title = 'HR Manager' AND department_id = v_dept_id;
    
    -- Insert admin user
    INSERT INTO employees (
        employee_id, first_name, last_name, email, phone,
        department_id, designation_id, joining_date,
        basic_salary, status
    ) VALUES (
        'HRMS001', 'System', 'Administrator', 'admin@hrms.com', '+1234567890',
        v_dept_id, v_designation_id, CURRENT_DATE,
        100000, 'Active'
    ) RETURNING id INTO v_admin_id;
    
    -- Initialize leave balances for admin
    INSERT INTO leave_balances (employee_id, leave_type, year, allocated, balance)
    VALUES 
        (v_admin_id, 'CL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_admin_id, 'SL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_admin_id, 'PL', EXTRACT(YEAR FROM CURRENT_DATE), 21, 21);
    
    RAISE NOTICE 'Admin user created with ID: %', v_admin_id;
END $$;

-- Insert sample departments if not exists
INSERT INTO departments (name, description) VALUES 
('Engineering', 'Software development and technical teams'),
('Quality Assurance', 'Product testing and quality control'),
('Product Management', 'Product strategy and management'),
('Customer Support', 'Customer service and support')
ON CONFLICT (name) DO NOTHING;

-- Insert sample designations for new departments
WITH dept_data AS (
    SELECT id, name FROM departments WHERE name IN ('Engineering', 'Quality Assurance', 'Product Management', 'Customer Support')
)
INSERT INTO designations (title, department_id, level, min_salary, max_salary) 
SELECT 
    designation.title,
    dept_data.id,
    designation.level,
    designation.min_salary,
    designation.max_salary
FROM dept_data
CROSS JOIN (VALUES 
    ('Senior Software Engineer', 4, 80000, 120000),
    ('Software Engineer', 3, 60000, 90000),
    ('QA Lead', 4, 70000, 100000),
    ('QA Engineer', 3, 50000, 75000),
    ('Product Manager', 4, 90000, 130000),
    ('Product Owner', 3, 70000, 100000),
    ('Support Manager', 4, 60000, 90000),
    ('Support Executive', 2, 35000, 55000)
) AS designation(title, level, min_salary, max_salary)
ON CONFLICT DO NOTHING;

-- Create sample training programs
INSERT INTO training_programs (title, description, trainer_name, training_type, duration_hours, start_date, end_date, max_participants, status)
VALUES 
('New Employee Orientation', 'Complete orientation program for new joiners', 'HR Team', 'Internal', 8, CURRENT_DATE + INTERVAL '7 days', CURRENT_DATE + INTERVAL '7 days', 20, 'Open'),
('Technical Skills Enhancement', 'Advanced technical training for developers', 'External Trainer', 'External', 40, CURRENT_DATE + INTERVAL '30 days', CURRENT_DATE + INTERVAL '35 days', 15, 'Open'),
('Leadership Development', 'Leadership skills for managers', 'Leadership Coach', 'Internal', 16, CURRENT_DATE + INTERVAL '14 days', CURRENT_DATE + INTERVAL '16 days', 10, 'Open');

-- Create sample job postings
DO $$
DECLARE
    v_it_dept_id UUID;
    v_dev_designation_id UUID;
    v_admin_id UUID;
BEGIN
    SELECT id INTO v_it_dept_id FROM departments WHERE name = 'Information Technology';
    SELECT id INTO v_dev_designation_id FROM designations WHERE title = 'Software Developer';
    SELECT id INTO v_admin_id FROM employees WHERE employee_id = 'HRMS001';
    
    INSERT INTO job_postings (
        title, department_id, designation_id, description,
        requirements, min_experience, max_experience,
        min_salary, max_salary, location, posted_by, closing_date
    ) VALUES (
        'Senior Software Developer',
        v_it_dept_id,
        v_dev_designation_id,
        'We are looking for an experienced software developer to join our team.',
        'Bachelor''s degree in Computer Science, 3+ years experience, JavaScript, React, Node.js',
        3, 8, 80000, 120000, 'New York', v_admin_id,
        CURRENT_DATE + INTERVAL '30 days'
    );
END $$;

-- Create views for common queries
CREATE OR REPLACE VIEW vw_employee_summary AS
SELECT 
    e.id,
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    e.email,
    e.phone,
    e.joining_date,
    e.status,
    d.name as department_name,
    des.title as designation_title,
    e.basic_salary,
    rm.first_name || ' ' || rm.last_name as reporting_manager_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.id
LEFT JOIN designations des ON e.designation_id = des.id
LEFT JOIN employees rm ON e.reporting_manager_id = rm.id;

CREATE OR REPLACE VIEW vw_attendance_summary AS
SELECT 
    a.employee_id,
    e.employee_id as emp_id,
    e.first_name || ' ' || e.last_name as employee_name,
    a.date,
    a.check_in_time,
    a.check_out_time,
    a.total_hours,
    a.status,
    a.attendance_type
FROM attendance a
JOIN employees e ON a.employee_id = e.id;

CREATE OR REPLACE VIEW vw_leave_summary AS
SELECT 
    l.id,
    l.employee_id,
    e.employee_id as emp_id,
    e.first_name || ' ' || e.last_name as employee_name,
    l.leave_type,
    l.start_date,
    l.end_date,
    l.total_days,
    l.status,
    l.reason,
    am.first_name || ' ' || am.last_name as approved_by_name
FROM leaves l
JOIN employees e ON l.employee_id = e.id
LEFT JOIN employees am ON l.approved_by = am.id;

-- Create audit trigger function
CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_logs (table_name, record_id, action, new_values, changed_at)
        VALUES (TG_TABLE_NAME, NEW.id, 'INSERT', to_jsonb(NEW), CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_logs (table_name, record_id, action, old_values, new_values, changed_at)
        VALUES (TG_TABLE_NAME, NEW.id, 'UPDATE', to_jsonb(OLD), to_jsonb(NEW), CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_logs (table_name, record_id, action, old_values, changed_at)
        VALUES (TG_TABLE_NAME, OLD.id, 'DELETE', to_jsonb(OLD), CURRENT_TIMESTAMP);
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Apply audit triggers to important tables
DO $$
DECLARE
    tables_to_audit TEXT[] := ARRAY['employees', 'attendance', 'leaves', 'payroll', 'performance_reviews'];
    table_name TEXT;
BEGIN
    FOREACH table_name IN ARRAY tables_to_audit
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS audit_trigger_%s ON %s', table_name, table_name);
        EXECUTE format('CREATE TRIGGER audit_trigger_%s 
                       AFTER INSERT OR UPDATE OR DELETE ON %s 
                       FOR EACH ROW EXECUTE FUNCTION audit_trigger_function()', 
                       table_name, table_name);
    END LOOP;
END $$;

-- Create backup and maintenance procedures
CREATE OR REPLACE FUNCTION sp_database_maintenance()
RETURNS JSON AS $$
BEGIN
    -- Update statistics
    ANALYZE;
    
    -- Clean up old audit logs (keep last 1 year)
    DELETE FROM audit_logs WHERE changed_at < CURRENT_DATE - INTERVAL '1 year';
    
    -- Update leave balances for current year
    INSERT INTO leave_balances (employee_id, leave_type, year, allocated, balance)
    SELECT DISTINCT 
        e.id,
        lt.leave_type,
        EXTRACT(YEAR FROM CURRENT_DATE),
        CASE lt.leave_type
            WHEN 'CL' THEN 12
            WHEN 'SL' THEN 12
            WHEN 'PL' THEN 21
            ELSE 10
        END,
        CASE lt.leave_type
            WHEN 'CL' THEN 12
            WHEN 'SL' THEN 12
            WHEN 'PL' THEN 21
            ELSE 10
        END
    FROM employees e
    CROSS JOIN (VALUES ('CL'), ('SL'), ('PL')) as lt(leave_type)
    WHERE e.status = 'Active'
      AND NOT EXISTS (
          SELECT 1 FROM leave_balances lb 
          WHERE lb.employee_id = e.id 
            AND lb.leave_type = lt.leave_type::leave_type
            AND lb.year = EXTRACT(YEAR FROM CURRENT_DATE)
      );
    
    RETURN json_build_object(
        'success', true,
        'message', 'Database maintenance completed successfully',
        'timestamp', CURRENT_TIMESTAMP
    );
END;
$$ LANGUAGE plpgsql;

-- Display setup completion message
SELECT 
    'HRMS Database Setup Completed Successfully!' as status,
    (SELECT COUNT(*) FROM employees) as total_employees,
    (SELECT COUNT(*) FROM departments) as total_departments,
    (SELECT COUNT(*) FROM designations) as total_designations,
    (SELECT COUNT(*) FROM training_programs) as total_training_programs,
    current_timestamp as completed_at;

-- Show database size
SELECT 
    pg_size_pretty(pg_database_size(current_database())) as database_size;

-- Show table information
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

\echo 'HRMS Database initialization completed successfully!'
CREATE DATABASE hrms;-- Database Initialization and Setup Script
-- Run this script to set up the complete HRMS database

-- Create database if it doesn't exist (run this separately if needed)
-- CREATE DATABASE hrms;

-- Connect to the database
-- \c hrms;

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Display database information
SELECT 'HRMS Database Setup Started' as status, current_database() as database, current_user as user, now() as timestamp;

-- Source the schema creation script
-- Note: In production, you would run these scripts separately or use a migration tool
\echo 'Creating database schema...'
\i 01_schema.sql

\echo 'Creating stored procedures...'
\i 02_stored_procedures.sql

\echo 'Creating utility procedures...'
\i 03_utility_procedures.sql

-- Insert sample data for testing
\echo 'Inserting sample data...'

-- Insert sample admin user
DO $$
DECLARE
    v_dept_id UUID;
    v_designation_id UUID;
    v_admin_id UUID;
BEGIN
    -- Get HR department ID
    SELECT id INTO v_dept_id FROM departments WHERE name = 'Human Resources';
    
    -- Get HR Manager designation ID
    SELECT id INTO v_designation_id FROM designations 
    WHERE title = 'HR Manager' AND department_id = v_dept_id;
    
    -- Insert admin user
    INSERT INTO employees (
        employee_id, first_name, last_name, email, phone,
        department_id, designation_id, joining_date,
        basic_salary, status
    ) VALUES (
        'HRMS001', 'System', 'Administrator', 'admin@hrms.com', '+1234567890',
        v_dept_id, v_designation_id, CURRENT_DATE,
        100000, 'Active'
    ) RETURNING id INTO v_admin_id;
    
    -- Initialize leave balances for admin
    INSERT INTO leave_balances (employee_id, leave_type, year, allocated, balance)
    VALUES 
        (v_admin_id, 'CL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_admin_id, 'SL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_admin_id, 'PL', EXTRACT(YEAR FROM CURRENT_DATE), 21, 21);
    
    RAISE NOTICE 'Admin user created with ID: %', v_admin_id;
END $$;

-- Insert sample departments if not exists
INSERT INTO departments (name, description) VALUES 
('Engineering', 'Software development and technical teams'),
('Quality Assurance', 'Product testing and quality control'),
('Product Management', 'Product strategy and management'),
('Customer Support', 'Customer service and support')
ON CONFLICT (name) DO NOTHING;

-- Insert sample designations for new departments
WITH dept_data AS (
    SELECT id, name FROM departments WHERE name IN ('Engineering', 'Quality Assurance', 'Product Management', 'Customer Support')
)
INSERT INTO designations (title, department_id, level, min_salary, max_salary) 
SELECT 
    designation.title,
    dept_data.id,
    designation.level,
    designation.min_salary,
    designation.max_salary
FROM dept_data
CROSS JOIN (VALUES 
    ('Senior Software Engineer', 4, 80000, 120000),
    ('Software Engineer', 3, 60000, 90000),
    ('QA Lead', 4, 70000, 100000),
    ('QA Engineer', 3, 50000, 75000),
    ('Product Manager', 4, 90000, 130000),
    ('Product Owner', 3, 70000, 100000),
    ('Support Manager', 4, 60000, 90000),
    ('Support Executive', 2, 35000, 55000)
) AS designation(title, level, min_salary, max_salary)
ON CONFLICT DO NOTHING;

-- Create sample training programs
INSERT INTO training_programs (title, description, trainer_name, training_type, duration_hours, start_date, end_date, max_participants, status)
VALUES 
('New Employee Orientation', 'Complete orientation program for new joiners', 'HR Team', 'Internal', 8, CURRENT_DATE + INTERVAL '7 days', CURRENT_DATE + INTERVAL '7 days', 20, 'Open'),
('Technical Skills Enhancement', 'Advanced technical training for developers', 'External Trainer', 'External', 40, CURRENT_DATE + INTERVAL '30 days', CURRENT_DATE + INTERVAL '35 days', 15, 'Open'),
('Leadership Development', 'Leadership skills for managers', 'Leadership Coach', 'Internal', 16, CURRENT_DATE + INTERVAL '14 days', CURRENT_DATE + INTERVAL '16 days', 10, 'Open');

-- Create sample job postings
DO $$
DECLARE
    v_it_dept_id UUID;
    v_dev_designation_id UUID;
    v_admin_id UUID;
BEGIN
    SELECT id INTO v_it_dept_id FROM departments WHERE name = 'Information Technology';
    SELECT id INTO v_dev_designation_id FROM designations WHERE title = 'Software Developer';
    SELECT id INTO v_admin_id FROM employees WHERE employee_id = 'HRMS001';
    
    INSERT INTO job_postings (
        title, department_id, designation_id, description,
        requirements, min_experience, max_experience,
        min_salary, max_salary, location, posted_by, closing_date
    ) VALUES (
        'Senior Software Developer',
        v_it_dept_id,
        v_dev_designation_id,
        'We are looking for an experienced software developer to join our team.',
        'Bachelor''s degree in Computer Science, 3+ years experience, JavaScript, React, Node.js',
        3, 8, 80000, 120000, 'New York', v_admin_id,
        CURRENT_DATE + INTERVAL '30 days'
    );
END $$;

-- Create views for common queries
CREATE OR REPLACE VIEW vw_employee_summary AS
SELECT 
    e.id,
    e.employee_id,
    e.first_name || ' ' || e.last_name as full_name,
    e.email,
    e.phone,
    e.joining_date,
    e.status,
    d.name as department_name,
    des.title as designation_title,
    e.basic_salary,
    rm.first_name || ' ' || rm.last_name as reporting_manager_name
FROM employees e
LEFT JOIN departments d ON e.department_id = d.id
LEFT JOIN designations des ON e.designation_id = des.id
LEFT JOIN employees rm ON e.reporting_manager_id = rm.id;

CREATE OR REPLACE VIEW vw_attendance_summary AS
SELECT 
    a.employee_id,
    e.employee_id as emp_id,
    e.first_name || ' ' || e.last_name as employee_name,
    a.date,
    a.check_in_time,
    a.check_out_time,
    a.total_hours,
    a.status,
    a.attendance_type
FROM attendance a
JOIN employees e ON a.employee_id = e.id;

CREATE OR REPLACE VIEW vw_leave_summary AS
SELECT 
    l.id,
    l.employee_id,
    e.employee_id as emp_id,
    e.first_name || ' ' || e.last_name as employee_name,
    l.leave_type,
    l.start_date,
    l.end_date,
    l.total_days,
    l.status,
    l.reason,
    am.first_name || ' ' || am.last_name as approved_by_name
FROM leaves l
JOIN employees e ON l.employee_id = e.id
LEFT JOIN employees am ON l.approved_by = am.id;

-- Create audit trigger function
CREATE OR REPLACE FUNCTION audit_trigger_function()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_logs (table_name, record_id, action, new_values, changed_at)
        VALUES (TG_TABLE_NAME, NEW.id, 'INSERT', to_jsonb(NEW), CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_logs (table_name, record_id, action, old_values, new_values, changed_at)
        VALUES (TG_TABLE_NAME, NEW.id, 'UPDATE', to_jsonb(OLD), to_jsonb(NEW), CURRENT_TIMESTAMP);
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_logs (table_name, record_id, action, old_values, changed_at)
        VALUES (TG_TABLE_NAME, OLD.id, 'DELETE', to_jsonb(OLD), CURRENT_TIMESTAMP);
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Apply audit triggers to important tables
DO $$
DECLARE
    tables_to_audit TEXT[] := ARRAY['employees', 'attendance', 'leaves', 'payroll', 'performance_reviews'];
    table_name TEXT;
BEGIN
    FOREACH table_name IN ARRAY tables_to_audit
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS audit_trigger_%s ON %s', table_name, table_name);
        EXECUTE format('CREATE TRIGGER audit_trigger_%s 
                       AFTER INSERT OR UPDATE OR DELETE ON %s 
                       FOR EACH ROW EXECUTE FUNCTION audit_trigger_function()', 
                       table_name, table_name);
    END LOOP;
END $$;

-- Create backup and maintenance procedures
CREATE OR REPLACE FUNCTION sp_database_maintenance()
RETURNS JSON AS $$
BEGIN
    -- Update statistics
    ANALYZE;
    
    -- Clean up old audit logs (keep last 1 year)
    DELETE FROM audit_logs WHERE changed_at < CURRENT_DATE - INTERVAL '1 year';
    
    -- Update leave balances for current year
    INSERT INTO leave_balances (employee_id, leave_type, year, allocated, balance)
    SELECT DISTINCT 
        e.id,
        lt.leave_type,
        EXTRACT(YEAR FROM CURRENT_DATE),
        CASE lt.leave_type
            WHEN 'CL' THEN 12
            WHEN 'SL' THEN 12
            WHEN 'PL' THEN 21
            ELSE 10
        END,
        CASE lt.leave_type
            WHEN 'CL' THEN 12
            WHEN 'SL' THEN 12
            WHEN 'PL' THEN 21
            ELSE 10
        END
    FROM employees e
    CROSS JOIN (VALUES ('CL'), ('SL'), ('PL')) as lt(leave_type)
    WHERE e.status = 'Active'
      AND NOT EXISTS (
          SELECT 1 FROM leave_balances lb 
          WHERE lb.employee_id = e.id 
            AND lb.leave_type = lt.leave_type::leave_type
            AND lb.year = EXTRACT(YEAR FROM CURRENT_DATE)
      );
    
    RETURN json_build_object(
        'success', true,
        'message', 'Database maintenance completed successfully',
        'timestamp', CURRENT_TIMESTAMP
    );
END;
$$ LANGUAGE plpgsql;

-- Display setup completion message
SELECT 
    'HRMS Database Setup Completed Successfully!' as status,
    (SELECT COUNT(*) FROM employees) as total_employees,
    (SELECT COUNT(*) FROM departments) as total_departments,
    (SELECT COUNT(*) FROM designations) as total_designations,
    (SELECT COUNT(*) FROM training_programs) as total_training_programs,
    current_timestamp as completed_at;

-- Show database size
SELECT 
    pg_size_pretty(pg_database_size(current_database())) as database_size;

-- Show table information
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) as size
FROM pg_tables 
WHERE schemaname = 'public'
ORDER BY pg_total_relation_size(schemaname||'.'||tablename) DESC;

--\echo 'HRMS Database initialization completed successfully!'