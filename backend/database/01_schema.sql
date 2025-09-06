-- HRMS Database Schema Creation Script
-- This script creates all tables, indexes, and constraints for the HRMS system

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";

-- Create custom data types
DO $$ 
BEGIN
    -- Employment status enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'employment_status') THEN
        CREATE TYPE employment_status AS ENUM ('Active', 'Inactive', 'Terminated', 'On Leave', 'Suspended');
    END IF;
    
    -- Employment type enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'employment_type') THEN
        CREATE TYPE employment_type AS ENUM ('Full-time', 'Part-time', 'Contract', 'Intern', 'Consultant');
    END IF;
    
    -- Gender enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'gender_type') THEN
        CREATE TYPE gender_type AS ENUM ('Male', 'Female', 'Other', 'Prefer not to say');
    END IF;
    
    -- Marital status enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'marital_status') THEN
        CREATE TYPE marital_status AS ENUM ('Single', 'Married', 'Divorced', 'Widowed', 'Separated');
    END IF;
    
    -- Leave type enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'leave_type') THEN
        CREATE TYPE leave_type AS ENUM ('CL', 'SL', 'PL', 'ML', 'LWP', 'Other');
    END IF;
    
    -- Leave status enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'leave_status') THEN
        CREATE TYPE leave_status AS ENUM ('Pending', 'Approved', 'Rejected', 'Cancelled');
    END IF;
    
    -- Attendance status enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'attendance_status') THEN
        CREATE TYPE attendance_status AS ENUM ('Present', 'Absent', 'Half Day', 'Late', 'Early Exit');
    END IF;
    
    -- Attendance type enum
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'attendance_type') THEN
        CREATE TYPE attendance_type AS ENUM ('Biometric', 'Manual', 'Remote');
    END IF;
END $$;

-- Create departments table
CREATE TABLE IF NOT EXISTS departments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    head_id UUID,
    budget DECIMAL(15,2),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create designations table
CREATE TABLE IF NOT EXISTS designations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title VARCHAR(100) NOT NULL,
    department_id UUID NOT NULL,
    level INTEGER DEFAULT 1,
    min_salary DECIMAL(12,2),
    max_salary DECIMAL(12,2),
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE CASCADE
);

-- Create employees table
CREATE TABLE IF NOT EXISTS employees (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id VARCHAR(20) NOT NULL UNIQUE,
    
    -- Personal Information
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20),
    date_of_birth DATE,
    gender gender_type,
    marital_status marital_status,
    
    -- Address Information
    address TEXT,
    city VARCHAR(50),
    state VARCHAR(50),
    country VARCHAR(50) DEFAULT 'India',
    postal_code VARCHAR(10),
    
    -- Employment Information
    department_id UUID NOT NULL,
    designation_id UUID NOT NULL,
    joining_date DATE NOT NULL,
    employment_type employment_type DEFAULT 'Full-time',
    work_location VARCHAR(100),
    reporting_manager_id UUID,
    
    -- Salary Information
    basic_salary DECIMAL(12,2),
    currency VARCHAR(3) DEFAULT 'INR',
    
    -- Bank Details
    bank_account_number VARCHAR(30),
    bank_name VARCHAR(100),
    bank_branch VARCHAR(100),
    ifsc_code VARCHAR(15),
    
    -- Status and Profile
    status employment_status DEFAULT 'Active',
    profile_picture VARCHAR(255),
    
    -- Emergency Contact
    emergency_contact_name VARCHAR(100),
    emergency_contact_phone VARCHAR(20),
    emergency_contact_relation VARCHAR(50),
    
    -- Documents (JSON field for flexible document storage)
    documents JSONB DEFAULT '{}',
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    -- Foreign key constraints
    FOREIGN KEY (department_id) REFERENCES departments(id),
    FOREIGN KEY (designation_id) REFERENCES designations(id),
    FOREIGN KEY (reporting_manager_id) REFERENCES employees(id)
);

-- Create attendance table
CREATE TABLE IF NOT EXISTS attendance (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    date DATE NOT NULL,
    check_in_time TIME,
    check_out_time TIME,
    total_hours DECIMAL(4,2),
    overtime_hours DECIMAL(4,2) DEFAULT 0.00,
    break_hours DECIMAL(4,2) DEFAULT 0.00,
    status attendance_status DEFAULT 'Present',
    attendance_type attendance_type DEFAULT 'Manual',
    location VARCHAR(255),
    latitude DECIMAL(10,8),
    longitude DECIMAL(11,8),
    selfie_url VARCHAR(255),
    notes TEXT,
    approved_by UUID,
    approved_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (approved_by) REFERENCES employees(id),
    UNIQUE(employee_id, date)
);

-- Create leaves table
CREATE TABLE IF NOT EXISTS leaves (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    leave_type leave_type NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    total_days INTEGER NOT NULL,
    reason TEXT NOT NULL,
    status leave_status DEFAULT 'Pending',
    applied_date DATE DEFAULT CURRENT_DATE,
    approved_by UUID,
    approved_date DATE,
    rejection_reason TEXT,
    is_half_day BOOLEAN DEFAULT FALSE,
    half_day_session VARCHAR(20),
    attachments JSONB DEFAULT '[]',
    contact_number VARCHAR(20),
    emergency_contact VARCHAR(20),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (approved_by) REFERENCES employees(id)
);

-- Create leave balances table
CREATE TABLE IF NOT EXISTS leave_balances (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    leave_type leave_type NOT NULL,
    year INTEGER NOT NULL,
    allocated DECIMAL(4,1) DEFAULT 0,
    used DECIMAL(4,1) DEFAULT 0,
    balance DECIMAL(4,1) DEFAULT 0,
    carry_forward DECIMAL(4,1) DEFAULT 0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    UNIQUE(employee_id, leave_type, year)
);

-- Create payroll table
CREATE TABLE IF NOT EXISTS payroll (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    pay_period_start DATE NOT NULL,
    pay_period_end DATE NOT NULL,
    basic_salary DECIMAL(12,2) NOT NULL,
    allowances JSONB DEFAULT '{}',
    deductions JSONB DEFAULT '{}',
    overtime_amount DECIMAL(10,2) DEFAULT 0,
    bonus DECIMAL(10,2) DEFAULT 0,
    gross_salary DECIMAL(12,2) NOT NULL,
    tax_deduction DECIMAL(10,2) DEFAULT 0,
    pf_deduction DECIMAL(10,2) DEFAULT 0,
    esi_deduction DECIMAL(10,2) DEFAULT 0,
    other_deductions DECIMAL(10,2) DEFAULT 0,
    net_salary DECIMAL(12,2) NOT NULL,
    payment_date DATE,
    payment_status VARCHAR(20) DEFAULT 'Pending',
    payslip_url VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE
);

-- Create performance reviews table
CREATE TABLE IF NOT EXISTS performance_reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    reviewer_id UUID NOT NULL,
    review_period_start DATE NOT NULL,
    review_period_end DATE NOT NULL,
    self_assessment JSONB DEFAULT '{}',
    manager_assessment JSONB DEFAULT '{}',
    goals JSONB DEFAULT '[]',
    achievements JSONB DEFAULT '[]',
    areas_of_improvement TEXT,
    overall_rating DECIMAL(3,2),
    status VARCHAR(20) DEFAULT 'Draft',
    submitted_date DATE,
    completed_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (reviewer_id) REFERENCES employees(id)
);

-- Create training programs table
CREATE TABLE IF NOT EXISTS training_programs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title VARCHAR(200) NOT NULL,
    description TEXT,
    trainer_name VARCHAR(100),
    training_type VARCHAR(50), -- Internal, External, Online
    duration_hours INTEGER,
    max_participants INTEGER,
    start_date DATE,
    end_date DATE,
    location VARCHAR(200),
    cost DECIMAL(10,2) DEFAULT 0,
    status VARCHAR(20) DEFAULT 'Planned',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create training enrollments table
CREATE TABLE IF NOT EXISTS training_enrollments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    training_program_id UUID NOT NULL,
    enrollment_date DATE DEFAULT CURRENT_DATE,
    completion_date DATE,
    status VARCHAR(20) DEFAULT 'Enrolled',
    feedback TEXT,
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    certificate_url VARCHAR(255),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (training_program_id) REFERENCES training_programs(id) ON DELETE CASCADE,
    UNIQUE(employee_id, training_program_id)
);

-- Create job postings table
CREATE TABLE IF NOT EXISTS job_postings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title VARCHAR(200) NOT NULL,
    department_id UUID NOT NULL,
    designation_id UUID NOT NULL,
    description TEXT NOT NULL,
    requirements TEXT,
    min_experience INTEGER DEFAULT 0,
    max_experience INTEGER,
    min_salary DECIMAL(12,2),
    max_salary DECIMAL(12,2),
    location VARCHAR(100),
    employment_type employment_type DEFAULT 'Full-time',
    posted_by UUID NOT NULL,
    posted_date DATE DEFAULT CURRENT_DATE,
    closing_date DATE,
    status VARCHAR(20) DEFAULT 'Open',
    no_of_positions INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (department_id) REFERENCES departments(id),
    FOREIGN KEY (designation_id) REFERENCES designations(id),
    FOREIGN KEY (posted_by) REFERENCES employees(id)
);

-- Create job applications table
CREATE TABLE IF NOT EXISTS job_applications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    job_posting_id UUID NOT NULL,
    applicant_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    resume_url VARCHAR(255),
    cover_letter TEXT,
    experience_years DECIMAL(3,1),
    current_salary DECIMAL(12,2),
    expected_salary DECIMAL(12,2),
    notice_period INTEGER, -- in days
    application_date DATE DEFAULT CURRENT_DATE,
    status VARCHAR(30) DEFAULT 'Applied',
    interview_scheduled_date TIMESTAMP WITH TIME ZONE,
    interview_feedback TEXT,
    hr_notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (job_posting_id) REFERENCES job_postings(id) ON DELETE CASCADE
);

-- Create onboarding checklist table
CREATE TABLE IF NOT EXISTS onboarding_checklist (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    checklist_item VARCHAR(200) NOT NULL,
    category VARCHAR(50), -- Documentation, IT Setup, HR Process, etc.
    is_completed BOOLEAN DEFAULT FALSE,
    completed_by UUID,
    completed_date DATE,
    due_date DATE,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (completed_by) REFERENCES employees(id)
);

-- Create exit process table
CREATE TABLE IF NOT EXISTS exit_process (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL,
    resignation_date DATE NOT NULL,
    last_working_date DATE,
    reason_for_leaving TEXT,
    exit_interview_date DATE,
    exit_interview_feedback TEXT,
    clearance_status JSONB DEFAULT '{}', -- IT, Finance, HR clearances
    final_settlement_amount DECIMAL(12,2),
    settlement_date DATE,
    experience_letter_issued BOOLEAN DEFAULT FALSE,
    status VARCHAR(30) DEFAULT 'In Process',
    processed_by UUID,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
    FOREIGN KEY (processed_by) REFERENCES employees(id)
);

-- Create audit log table for tracking changes
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    table_name VARCHAR(50) NOT NULL,
    record_id UUID NOT NULL,
    action VARCHAR(20) NOT NULL, -- INSERT, UPDATE, DELETE
    old_values JSONB,
    new_values JSONB,
    changed_by UUID,
    changed_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    
    FOREIGN KEY (changed_by) REFERENCES employees(id)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_employees_email ON employees(email);
CREATE INDEX IF NOT EXISTS idx_employees_employee_id ON employees(employee_id);
CREATE INDEX IF NOT EXISTS idx_employees_department ON employees(department_id);
CREATE INDEX IF NOT EXISTS idx_employees_status ON employees(status);
CREATE INDEX IF NOT EXISTS idx_attendance_employee_date ON attendance(employee_id, date);
CREATE INDEX IF NOT EXISTS idx_attendance_date ON attendance(date);
CREATE INDEX IF NOT EXISTS idx_leaves_employee ON leaves(employee_id);
CREATE INDEX IF NOT EXISTS idx_leaves_status ON leaves(status);
CREATE INDEX IF NOT EXISTS idx_leaves_dates ON leaves(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_payroll_employee ON payroll(employee_id);
CREATE INDEX IF NOT EXISTS idx_payroll_period ON payroll(pay_period_start, pay_period_end);

-- Create search indexes
CREATE INDEX IF NOT EXISTS idx_employees_search ON employees USING gin((first_name || ' ' || last_name) gin_trgm_ops);
CREATE INDEX IF NOT EXISTS idx_employees_email_search ON employees USING gin(email gin_trgm_ops);

-- Add update timestamp triggers
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply triggers to all tables with updated_at column
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN (SELECT table_name FROM information_schema.columns 
              WHERE column_name = 'updated_at' AND table_schema = 'public')
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS update_%s_updated_at ON %s', r.table_name, r.table_name);
        EXECUTE format('CREATE TRIGGER update_%s_updated_at 
                       BEFORE UPDATE ON %s 
                       FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column()', 
                       r.table_name, r.table_name);
    END LOOP;
END $$;

-- Insert default departments
INSERT INTO departments (name, description) VALUES 
('Human Resources', 'Manages employee relations, recruitment, and HR policies'),
('Information Technology', 'Manages technology infrastructure and software development'),
('Finance', 'Handles financial planning, accounting, and budget management'),
('Operations', 'Oversees daily operations and process management'),
('Sales', 'Manages sales activities and customer relationships'),
('Marketing', 'Handles marketing strategies and brand management')
ON CONFLICT (name) DO NOTHING;

-- Insert default designations
WITH dept_data AS (
    SELECT id, name FROM departments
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
    ('HR Manager', 4, 80000, 120000),
    ('HR Executive', 2, 40000, 60000),
    ('Technical Lead', 5, 100000, 150000),
    ('Software Developer', 3, 60000, 100000),
    ('Finance Manager', 4, 90000, 130000),
    ('Accountant', 2, 35000, 55000),
    ('Operations Manager', 4, 85000, 125000),
    ('Operations Executive', 2, 40000, 65000),
    ('Sales Manager', 4, 80000, 120000),
    ('Sales Executive', 2, 35000, 60000),
    ('Marketing Manager', 4, 85000, 125000),
    ('Marketing Executive', 2, 40000, 65000)
) AS designation(title, level, min_salary, max_salary)
WHERE dept_data.name IN ('Human Resources', 'Information Technology', 'Finance', 'Operations', 'Sales', 'Marketing')
ON CONFLICT DO NOTHING;

COMMIT;
