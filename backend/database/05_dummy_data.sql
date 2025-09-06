-- HRMS Dummy Data Script
-- This script inserts sample data into all tables for API validation

-- Clear existing data (in correct order to handle foreign key constraints)
DELETE FROM performance_reviews;
DELETE FROM payroll;
DELETE FROM leave_balances;
DELETE FROM leaves;
DELETE FROM attendance;
DELETE FROM onboarding_checklist;
DELETE FROM exit_processes;
DELETE FROM training_enrollments;
DELETE FROM training_programs;
DELETE FROM job_applications;
DELETE FROM job_postings;
DELETE FROM employees;
DELETE FROM designations;
DELETE FROM departments;

-- Insert Departments
INSERT INTO departments (id, name, description, budget) VALUES
    ('550e8400-e29b-41d4-a716-446655440001', 'Human Resources', 'Manages employee relations, recruitment, and organizational development', 50000.00),
    ('550e8400-e29b-41d4-a716-446655440002', 'Information Technology', 'Handles software development, infrastructure, and technical support', 150000.00),
    ('550e8400-e29b-41d4-a716-446655440003', 'Finance & Accounting', 'Manages financial operations, budgeting, and accounting functions', 75000.00),
    ('550e8400-e29b-41d4-a716-446655440004', 'Sales & Marketing', 'Drives revenue generation and market expansion initiatives', 100000.00),
    ('550e8400-e29b-41d4-a716-446655440005', 'Operations', 'Oversees day-to-day business operations and process optimization', 80000.00);

-- Insert Designations
INSERT INTO designations (id, title, department_id, level, min_salary, max_salary, description) VALUES
    -- HR Department
    ('660e8400-e29b-41d4-a716-446655440001', 'HR Manager', '550e8400-e29b-41d4-a716-446655440001', 4, 60000.00, 80000.00, 'Senior HR leadership role'),
    ('660e8400-e29b-41d4-a716-446655440002', 'HR Executive', '550e8400-e29b-41d4-a716-446655440001', 2, 30000.00, 45000.00, 'Entry to mid-level HR position'),
    -- IT Department
    ('660e8400-e29b-41d4-a716-446655440003', 'Senior Software Engineer', '550e8400-e29b-41d4-a716-446655440002', 4, 80000.00, 120000.00, 'Senior development role'),
    ('660e8400-e29b-41d4-a716-446655440004', 'Software Engineer', '550e8400-e29b-41d4-a716-446655440002', 3, 50000.00, 75000.00, 'Mid-level development role'),
    ('660e8400-e29b-41d4-a716-446655440005', 'Junior Developer', '550e8400-e29b-41d4-a716-446655440002', 2, 25000.00, 40000.00, 'Entry-level development role'),
    -- Finance Department
    ('660e8400-e29b-41d4-a716-446655440006', 'Finance Manager', '550e8400-e29b-41d4-a716-446655440003', 4, 70000.00, 90000.00, 'Senior finance leadership'),
    ('660e8400-e29b-41d4-a716-446655440007', 'Accountant', '550e8400-e29b-41d4-a716-446655440003', 3, 35000.00, 50000.00, 'Mid-level accounting role'),
    -- Sales Department
    ('660e8400-e29b-41d4-a716-446655440008', 'Sales Manager', '550e8400-e29b-41d4-a716-446655440004', 4, 65000.00, 85000.00, 'Senior sales leadership'),
    ('660e8400-e29b-41d4-a716-446655440009', 'Sales Executive', '550e8400-e29b-41d4-a716-446655440004', 3, 30000.00, 50000.00, 'Sales representative role'),
    -- Operations Department
    ('660e8400-e29b-41d4-a716-446655440010', 'Operations Manager', '550e8400-e29b-41d4-a716-446655440005', 4, 60000.00, 80000.00, 'Operations leadership role');

-- Insert Employees
INSERT INTO employees (
    id, employee_id, first_name, last_name, email, phone, date_of_birth, gender, marital_status,
    address, city, state, country, postal_code, department_id, designation_id, joining_date,
    employment_type, work_location, basic_salary, currency, bank_account_number, bank_name,
    bank_branch, ifsc_code, status, emergency_contact_name, emergency_contact_phone,
    emergency_contact_relation
) VALUES
    ('770e8400-e29b-41d4-a716-446655440001', 'EMP001', 'John', 'Doe', 'john.doe@company.com', '+91-9876543210', '1990-05-15', 'Male', 'Married',
     '123 Main Street, Sector 1', 'Noida', 'Uttar Pradesh', 'India', '201301', '550e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440001', '2023-01-15',
     'Full-time', 'Noida Office', 75000.00, 'INR', '1234567890123456', 'HDFC Bank', 'Noida Branch', 'HDFC0001234', 'Active', 'Jane Doe', '+91-9876543211', 'Spouse'),

    ('770e8400-e29b-41d4-a716-446655440002', 'EMP002', 'Sarah', 'Smith', 'sarah.smith@company.com', '+91-9876543220', '1992-08-22', 'Female', 'Single',
     '456 Park Avenue, Sector 2', 'Gurgaon', 'Haryana', 'India', '122001', '550e8400-e29b-41d4-a716-446655440001', '660e8400-e29b-41d4-a716-446655440002', '2023-02-20',
     'Full-time', 'Gurgaon Office', 42000.00, 'INR', '2345678901234567', 'ICICI Bank', 'Gurgaon Branch', 'ICIC0002345', 'Active', 'Robert Smith', '+91-9876543221', 'Father'),

    ('770e8400-e29b-41d4-a716-446655440003', 'EMP003', 'Michael', 'Johnson', 'michael.johnson@company.com', '+91-9876543230', '1988-12-10', 'Male', 'Married',
     '789 Tech Tower, Sector 3', 'Bangalore', 'Karnataka', 'India', '560001', '550e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440003', '2022-11-01',
     'Full-time', 'Bangalore Office', 95000.00, 'INR', '3456789012345678', 'SBI Bank', 'Bangalore Branch', 'SBIN0003456', 'Active', 'Emily Johnson', '+91-9876543231', 'Spouse'),

    ('770e8400-e29b-41d4-a716-446655440004', 'EMP004', 'Emily', 'Davis', 'emily.davis@company.com', '+91-9876543240', '1993-03-18', 'Female', 'Single',
     '321 Innovation Hub, Sector 4', 'Pune', 'Maharashtra', 'India', '411001', '550e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440004', '2023-06-15',
     'Full-time', 'Pune Office', 62000.00, 'INR', '4567890123456789', 'Axis Bank', 'Pune Branch', 'UTIB0004567', 'Active', 'David Davis', '+91-9876543241', 'Brother'),

    ('770e8400-e29b-41d4-a716-446655440005', 'EMP005', 'David', 'Wilson', 'david.wilson@company.com', '+91-9876543250', '1995-07-25', 'Male', 'Single',
     '654 StartUp Street, Sector 5', 'Hyderabad', 'Telangana', 'India', '500001', '550e8400-e29b-41d4-a716-446655440002', '660e8400-e29b-41d4-a716-446655440005', '2024-01-10',
     'Full-time', 'Hyderabad Office', 35000.00, 'INR', '5678901234567890', 'PNB Bank', 'Hyderabad Branch', 'PUNB0005678', 'Active', 'Mary Wilson', '+91-9876543251', 'Mother');

-- Update reporting manager for HR Executive (Sarah reports to John)
UPDATE employees SET reporting_manager_id = '770e8400-e29b-41d4-a716-446655440001' WHERE id = '770e8400-e29b-41d4-a716-446655440002';

-- Insert Attendance Records (Last 30 days sample data)
INSERT INTO attendance (employee_id, date, check_in_time, check_out_time, total_hours, status, attendance_type, location) VALUES
    -- John Doe attendance
    ('770e8400-e29b-41d4-a716-446655440001', '2025-08-01', '09:00:00', '18:00:00', 8.0, 'Present', 'Biometric', 'Noida Office'),
    ('770e8400-e29b-41d4-a716-446655440001', '2025-08-02', '09:15:00', '18:15:00', 8.0, 'Present', 'Biometric', 'Noida Office'),
    ('770e8400-e29b-41d4-a716-446655440001', '2025-08-05', '09:00:00', '18:30:00', 8.5, 'Present', 'Biometric', 'Noida Office'),
    ('770e8400-e29b-41d4-a716-446655440001', '2025-08-06', '09:00:00', '13:00:00', 4.0, 'Half Day', 'Biometric', 'Noida Office'),
    
    -- Sarah Smith attendance
    ('770e8400-e29b-41d4-a716-446655440002', '2025-08-01', '09:30:00', '18:30:00', 8.0, 'Present', 'Manual', 'Gurgaon Office'),
    ('770e8400-e29b-41d4-a716-446655440002', '2025-08-02', '10:00:00', '19:00:00', 8.0, 'Late', 'Manual', 'Gurgaon Office'),
    ('770e8400-e29b-41d4-a716-446655440002', '2025-08-05', '09:00:00', '18:00:00', 8.0, 'Present', 'Manual', 'Gurgaon Office'),
    ('770e8400-e29b-41d4-a716-446655440002', '2025-08-06', NULL, NULL, 0.0, 'Absent', 'Manual', NULL),
    
    -- Michael Johnson attendance
    ('770e8400-e29b-41d4-a716-446655440003', '2025-08-01', '08:45:00', '17:45:00', 8.0, 'Present', 'Remote', 'Work From Home'),
    ('770e8400-e29b-41d4-a716-446655440003', '2025-08-02', '09:00:00', '19:00:00', 9.0, 'Present', 'Remote', 'Work From Home'),
    ('770e8400-e29b-41d4-a716-446655440003', '2025-08-05', '09:00:00', '18:00:00', 8.0, 'Present', 'Biometric', 'Bangalore Office'),
    ('770e8400-e29b-41d4-a716-446655440003', '2025-08-06', '09:15:00', '18:15:00', 8.0, 'Present', 'Biometric', 'Bangalore Office'),
    
    -- Emily Davis attendance
    ('770e8400-e29b-41d4-a716-446655440004', '2025-08-01', '09:00:00', '18:00:00', 8.0, 'Present', 'Biometric', 'Pune Office'),
    ('770e8400-e29b-41d4-a716-446655440004', '2025-08-02', '09:00:00', '18:00:00', 8.0, 'Present', 'Biometric', 'Pune Office'),
    ('770e8400-e29b-41d4-a716-446655440004', '2025-08-05', '09:30:00', '17:30:00', 7.0, 'Early Exit', 'Biometric', 'Pune Office'),
    ('770e8400-e29b-41d4-a716-446655440004', '2025-08-06', '09:00:00', '18:00:00', 8.0, 'Present', 'Biometric', 'Pune Office'),
    
    -- David Wilson attendance
    ('770e8400-e29b-41d4-a716-446655440005', '2025-08-01', '09:00:00', '18:00:00', 8.0, 'Present', 'Manual', 'Hyderabad Office'),
    ('770e8400-e29b-41d4-a716-446655440005', '2025-08-02', '09:00:00', '18:00:00', 8.0, 'Present', 'Manual', 'Hyderabad Office'),
    ('770e8400-e29b-41d4-a716-446655440005', '2025-08-05', '09:00:00', '18:00:00', 8.0, 'Present', 'Manual', 'Hyderabad Office'),
    ('770e8400-e29b-41d4-a716-446655440005', '2025-08-06', '10:30:00', '19:30:00', 8.0, 'Late', 'Manual', 'Hyderabad Office');

-- Insert Leave Balances
INSERT INTO leave_balances (employee_id, leave_type, year, allocated, used, balance) VALUES
    -- John Doe leave balances
    ('770e8400-e29b-41d4-a716-446655440001', 'CL', 2025, 12.0, 2.0, 10.0),
    ('770e8400-e29b-41d4-a716-446655440001', 'SL', 2025, 12.0, 1.0, 11.0),
    ('770e8400-e29b-41d4-a716-446655440001', 'PL', 2025, 21.0, 5.0, 16.0),
    
    -- Sarah Smith leave balances
    ('770e8400-e29b-41d4-a716-446655440002', 'CL', 2025, 12.0, 3.0, 9.0),
    ('770e8400-e29b-41d4-a716-446655440002', 'SL', 2025, 12.0, 0.0, 12.0),
    ('770e8400-e29b-41d4-a716-446655440002', 'PL', 2025, 21.0, 2.0, 19.0),
    
    -- Michael Johnson leave balances
    ('770e8400-e29b-41d4-a716-446655440003', 'CL', 2025, 12.0, 1.0, 11.0),
    ('770e8400-e29b-41d4-a716-446655440003', 'SL', 2025, 12.0, 2.0, 10.0),
    ('770e8400-e29b-41d4-a716-446655440003', 'PL', 2025, 21.0, 8.0, 13.0),
    
    -- Emily Davis leave balances
    ('770e8400-e29b-41d4-a716-446655440004', 'CL', 2025, 12.0, 0.0, 12.0),
    ('770e8400-e29b-41d4-a716-446655440004', 'SL', 2025, 12.0, 1.0, 11.0),
    ('770e8400-e29b-41d4-a716-446655440004', 'PL', 2025, 21.0, 3.0, 18.0),
    
    -- David Wilson leave balances
    ('770e8400-e29b-41d4-a716-446655440005', 'CL', 2025, 12.0, 1.0, 11.0),
    ('770e8400-e29b-41d4-a716-446655440005', 'SL', 2025, 12.0, 0.0, 12.0),
    ('770e8400-e29b-41d4-a716-446655440005', 'PL', 2025, 21.0, 0.0, 21.0);

-- Insert Leave Applications
INSERT INTO leaves (employee_id, leave_type, start_date, end_date, total_days, reason, status, applied_date, approved_by, approved_date) VALUES
    ('770e8400-e29b-41d4-a716-446655440002', 'CL', '2025-08-10', '2025-08-11', 2, 'Personal work', 'Approved', '2025-08-05', '770e8400-e29b-41d4-a716-446655440001', '2025-08-06'),
    ('770e8400-e29b-41d4-a716-446655440003', 'PL', '2025-08-15', '2025-08-20', 6, 'Family vacation', 'Pending', '2025-08-06', NULL, NULL),
    ('770e8400-e29b-41d4-a716-446655440004', 'SL', '2025-08-08', '2025-08-08', 1, 'Medical checkup', 'Approved', '2025-08-07', '770e8400-e29b-41d4-a716-446655440001', '2025-08-07'),
    ('770e8400-e29b-41d4-a716-446655440005', 'CL', '2025-08-12', '2025-08-12', 1, 'Personal work', 'Pending', '2025-08-06', NULL, NULL),
    ('770e8400-e29b-41d4-a716-446655440001', 'PL', '2025-08-25', '2025-08-30', 6, 'Annual leave', 'Approved', '2025-08-01', NULL, '2025-08-02');

-- Insert Payroll Records
INSERT INTO payroll (
    employee_id, pay_period_start, pay_period_end, basic_salary, allowances, deductions,
    overtime_amount, bonus, gross_salary, tax_deduction, pf_deduction, esi_deduction,
    net_salary, payment_date, payment_status
) VALUES
    ('770e8400-e29b-41d4-a716-446655440001', '2025-07-01', '2025-07-31', 75000.00, '{"hra": 15000, "transport": 3000}', '{"professional_tax": 200}', 2000.00, 5000.00, 95000.00, 8500.00, 9000.00, 475.00, 77025.00, '2025-08-01', 'Paid'),
    ('770e8400-e29b-41d4-a716-446655440002', '2025-07-01', '2025-07-31', 42000.00, '{"hra": 8400, "transport": 1500}', '{"professional_tax": 200}', 0.00, 2000.00, 51700.00, 3100.00, 5040.00, 259.00, 43301.00, '2025-08-01', 'Paid'),
    ('770e8400-e29b-41d4-a716-446655440003', '2025-07-01', '2025-07-31', 95000.00, '{"hra": 19000, "transport": 3000, "tech_allowance": 5000}', '{"professional_tax": 200}', 3000.00, 10000.00, 122000.00, 15000.00, 11400.00, 610.00, 94990.00, '2025-08-01', 'Paid'),
    ('770e8400-e29b-41d4-a716-446655440004', '2025-07-01', '2025-07-31', 62000.00, '{"hra": 12400, "transport": 2000}', '{"professional_tax": 200}', 1000.00, 3000.00, 76400.00, 6000.00, 7440.00, 382.00, 62578.00, '2025-08-01', 'Paid'),
    ('770e8400-e29b-41d4-a716-446655440005', '2025-07-01', '2025-07-31', 35000.00, '{"hra": 7000, "transport": 1500}', '{"professional_tax": 200}', 500.00, 1000.00, 43500.00, 2000.00, 4200.00, 218.00, 37082.00, '2025-08-01', 'Paid');

-- Insert Performance Reviews
INSERT INTO performance_reviews (
    employee_id, reviewer_id, review_period_start, review_period_end,
    self_assessment, manager_assessment, goals, achievements,
    areas_of_improvement, overall_rating, status, submitted_date, completed_date
) VALUES
    ('770e8400-e29b-41d4-a716-446655440002', '770e8400-e29b-41d4-a716-446655440001', '2025-01-01', '2025-06-30',
     '{"communication": 4, "teamwork": 5, "initiative": 4}', '{"communication": 4, "teamwork": 4, "initiative": 4, "quality": 4}',
     '["Improve technical skills", "Lead a project team", "Complete certification"]', '["Successfully completed onboarding program", "Handled 50+ employee queries"]',
     'Needs to work on time management and project leadership skills', 4.0, 'Completed', '2025-07-01', '2025-07-15'),

    ('770e8400-e29b-41d4-a716-446655440003', '770e8400-e29b-41d4-a716-446655440001', '2025-01-01', '2025-06-30',
     '{"technical_skills": 5, "problem_solving": 5, "mentoring": 4}', '{"technical_skills": 5, "problem_solving": 4, "mentoring": 4, "delivery": 5}',
     '["Mentor junior developers", "Optimize system performance", "Learn new technology stack"]', '["Delivered 3 major features", "Reduced system latency by 30%", "Mentored 2 junior developers"]',
     'Continue building leadership skills and cross-functional collaboration', 4.6, 'Completed', '2025-07-01', '2025-07-20'),

    ('770e8400-e29b-41d4-a716-446655440004', '770e8400-e29b-41d4-a716-446655440001', '2025-01-01', '2025-06-30',
     '{"coding": 4, "learning": 5, "collaboration": 4}', '{"coding": 4, "learning": 5, "collaboration": 4, "reliability": 4}',
     '["Master React framework", "Contribute to open source", "Improve testing skills"]', '["Completed 15+ user stories", "Fixed 25+ bugs", "Participated in code reviews"]',
     'Focus on writing more efficient code and improving debugging skills', 4.2, 'Completed', '2025-07-01', '2025-07-18'),

    ('770e8400-e29b-41d4-a716-446655440005', '770e8400-e29b-41d4-a716-446655440001', '2025-01-01', '2025-06-30',
     '{"enthusiasm": 5, "learning": 5, "communication": 3}', '{"enthusiasm": 5, "learning": 4, "communication": 3, "potential": 4}',
     '["Learn development best practices", "Complete assigned tasks on time", "Improve communication skills"]', '["Successfully completed training program", "Delivered first feature", "Showed great learning attitude"]',
     'Need to improve communication skills and gain more confidence in technical discussions', 4.0, 'Completed', '2025-07-01', '2025-07-25'),

    ('770e8400-e29b-41d4-a716-446655440001', '770e8400-e29b-41d4-a716-446655440001', '2025-01-01', '2025-06-30',
     '{"leadership": 4, "strategic_thinking": 4, "team_development": 5}', '{"leadership": 4, "strategic_thinking": 4, "team_development": 5, "results": 4}',
     '["Build high-performing team", "Implement new HR processes", "Improve employee satisfaction"]', '["Hired 5 new employees", "Implemented performance review system", "Achieved 90% employee satisfaction"]',
     'Continue focusing on strategic initiatives and cross-departmental collaboration', 4.4, 'Completed', '2025-07-01', '2025-07-10');

-- Insert Job Postings
INSERT INTO job_postings (
    id, job_title, department_id, job_description, requirements, location, employment_type,
    experience_level, salary_range, application_deadline, posted_by, status
) VALUES
    ('880e8400-e29b-41d4-a716-446655440001', 'Senior Frontend Developer', '550e8400-e29b-41d4-a716-446655440002',
     'We are looking for a Senior Frontend Developer to join our dynamic IT team. You will be responsible for developing user-facing web applications using modern JavaScript frameworks.',
     'Bachelor''s degree in Computer Science or related field, 5+ years of experience in frontend development, expertise in React/Angular/Vue.js, strong knowledge of HTML5, CSS3, JavaScript ES6+',
     'Bangalore', 'Full-time', 'senior', '80,000 - 120,000 INR', '2025-08-31', '770e8400-e29b-41d4-a716-446655440001', 'active'),

    ('880e8400-e29b-41d4-a716-446655440002', 'HR Business Partner', '550e8400-e29b-41d4-a716-446655440001',
     'Join our HR team as a Business Partner to support our growing organization. You will work closely with business leaders to develop HR strategies and solutions.',
     'MBA in HR or related field, 3+ years of HR business partnering experience, strong knowledge of employment law, excellent communication and interpersonal skills',
     'Noida', 'Full-time', 'mid', '60,000 - 80,000 INR', '2025-08-25', '770e8400-e29b-41d4-a716-446655440001', 'active'),

    ('880e8400-e29b-41d4-a716-446655440003', 'Financial Analyst', '550e8400-e29b-41d4-a716-446655440003',
     'We are seeking a detail-oriented Financial Analyst to join our Finance team. You will be responsible for financial planning, analysis, and reporting.',
     'Bachelor''s degree in Finance, Accounting, or Economics, 2+ years of financial analysis experience, proficiency in Excel and financial modeling, CFA or similar certification preferred',
     'Mumbai', 'Full-time', 'mid', '50,000 - 70,000 INR', '2025-09-15', '770e8400-e29b-41d4-a716-446655440001', 'active'),

    ('880e8400-e29b-41d4-a716-446655440004', 'DevOps Engineer', '550e8400-e29b-41d4-a716-446655440002',
     'Looking for an experienced DevOps Engineer to help build and maintain our cloud infrastructure and deployment pipelines.',
     'Bachelor''s degree in Computer Science or related field, 3+ years of DevOps experience, expertise in AWS/Azure, Docker, Kubernetes, CI/CD pipelines, scripting languages',
     'Pune', 'Full-time', 'mid', '70,000 - 100,000 INR', '2025-08-20', '770e8400-e29b-41d4-a716-446655440003', 'active'),

    ('880e8400-e29b-41d4-a716-446655440005', 'Marketing Specialist', '550e8400-e29b-41d4-a716-446655440004',
     'Join our Marketing team to drive brand awareness and lead generation initiatives. You will work on digital marketing campaigns and content strategy.',
     'Bachelor''s degree in Marketing, Communications, or related field, 2+ years of digital marketing experience, knowledge of SEO, SEM, social media marketing, Google Analytics',
     'Gurgaon', 'Full-time', 'entry', '40,000 - 60,000 INR', '2025-09-10', '770e8400-e29b-41d4-a716-446655440001', 'active');

-- Insert Job Applications
INSERT INTO job_applications (
    id, job_posting_id, candidate_name, candidate_email, candidate_phone, resume_url,
    cover_letter, experience_years, current_salary, expected_salary, status, applied_date
) VALUES
    ('990e8400-e29b-41d4-a716-446655440001', '880e8400-e29b-41d4-a716-446655440001', 'Alex Thompson', 'alex.thompson@email.com', '+91-9987654321', '/uploads/resumes/alex_thompson_resume.pdf',
     'I am excited to apply for the Senior Frontend Developer position. With 6 years of experience in React and modern web technologies, I am confident I can contribute significantly to your team.',
     6, 75000.00, 95000.00, 'applied', '2025-08-01'),

    ('990e8400-e29b-41d4-a716-446655440002', '880e8400-e29b-41d4-a716-446655440001', 'Priya Sharma', 'priya.sharma@email.com', '+91-9876543890', '/uploads/resumes/priya_sharma_resume.pdf',
     'As a passionate frontend developer with expertise in React and Vue.js, I am eager to join your innovative team and contribute to building exceptional user experiences.',
     5, 70000.00, 85000.00, 'shortlisted', '2025-08-02'),

    ('990e8400-e29b-41d4-a716-446655440003', '880e8400-e29b-41d4-a716-446655440002', 'Rahul Gupta', 'rahul.gupta@email.com', '+91-9765432109', '/uploads/resumes/rahul_gupta_resume.pdf',
     'With my MBA in HR and 4 years of business partnering experience, I am well-positioned to support your organization''s strategic HR initiatives.',
     4, 65000.00, 75000.00, 'under-review', '2025-08-03'),

    ('990e8400-e29b-41d4-a716-446655440004', '880e8400-e29b-41d4-a716-446655440003', 'Sneha Patel', 'sneha.patel@email.com', '+91-9654321098', '/uploads/resumes/sneha_patel_resume.pdf',
     'I am interested in the Financial Analyst position and believe my analytical skills and finance background make me a strong candidate for this role.',
     3, 45000.00, 55000.00, 'interviewed', '2025-08-04'),

    ('990e8400-e29b-41d4-a716-446655440005', '880e8400-e29b-41d4-a716-446655440004', 'Amit Kumar', 'amit.kumar@email.com', '+91-9543210987', '/uploads/resumes/amit_kumar_resume.pdf',
     'As a DevOps engineer with extensive experience in AWS and Kubernetes, I am excited about the opportunity to help scale your infrastructure.',
     4, 80000.00, 90000.00, 'selected', '2025-08-05');

-- Insert Training Programs
INSERT INTO training_programs (
    id, program_name, description, category, start_date, end_date, max_participants,
    trainer_name, location, prerequisites, objectives, status, created_by
) VALUES
    ('aa0e8400-e29b-41d4-a716-446655440001', 'Leadership Development Program', 'Comprehensive leadership training for mid-level managers focusing on team management, strategic thinking, and communication skills.',
     'Leadership', '2025-08-15', '2025-08-17', 20, 'Dr. Rajesh Kumar', 'Noida Training Center', 'Minimum 2 years of team lead experience',
     'Develop leadership skills, improve team management capabilities, enhance strategic thinking', 'active', '770e8400-e29b-41d4-a716-446655440001'),

    ('aa0e8400-e29b-41d4-a716-446655440002', 'React.js Advanced Workshop', 'In-depth training on advanced React.js concepts including hooks, context API, performance optimization, and testing.',
     'Technical', '2025-08-20', '2025-08-22', 15, 'Sarah Johnson', 'Bangalore Tech Hub', 'Basic knowledge of React.js and JavaScript',
     'Master advanced React concepts, improve code quality, learn best practices for performance optimization', 'active', '770e8400-e29b-41d4-a716-446655440003'),

    ('aa0e8400-e29b-41d4-a716-446655440003', 'Financial Planning & Analysis', 'Training program covering advanced financial modeling, budgeting, forecasting, and financial analysis techniques.',
     'Finance', '2025-08-25', '2025-08-27', 12, 'CA Monika Agarwal', 'Mumbai Finance Center', 'Basic understanding of accounting principles',
     'Enhance financial analysis skills, learn advanced Excel techniques, improve budgeting and forecasting capabilities', 'active', '770e8400-e29b-41d4-a716-446655440001'),

    ('aa0e8400-e29b-41d4-a716-446655440004', 'Digital Marketing Masterclass', 'Comprehensive training on digital marketing strategies, SEO, SEM, social media marketing, and analytics.',
     'Marketing', '2025-09-01', '2025-09-03', 25, 'Vikash Mehta', 'Gurgaon Marketing Hub', 'Basic marketing knowledge preferred',
     'Learn digital marketing strategies, master SEO and SEM techniques, understand social media marketing best practices', 'active', '770e8400-e29b-41d4-a716-446655440001'),

    ('aa0e8400-e29b-41d4-a716-446655440005', 'Effective Communication Skills', 'Training focused on improving verbal and written communication, presentation skills, and interpersonal effectiveness.',
     'Soft Skills', '2025-09-05', '2025-09-06', 30, 'Dr. Anita Desai', 'Pune Learning Center', 'Open to all employees',
     'Improve communication skills, enhance presentation abilities, build confidence in public speaking', 'active', '770e8400-e29b-41d4-a716-446655440001');

-- Insert Training Enrollments
INSERT INTO training_enrollments (
    id, program_id, employee_id, enrollment_date, status, enrolled_by, notes
) VALUES
    ('bb0e8400-e29b-41d4-a716-446655440001', 'aa0e8400-e29b-41d4-a716-446655440001', '770e8400-e29b-41d4-a716-446655440001', '2025-08-01', 'enrolled', '770e8400-e29b-41d4-a716-446655440001', 'Self-enrolled for leadership development'),
    ('bb0e8400-e29b-41d4-a716-446655440002', 'aa0e8400-e29b-41d4-a716-446655440001', '770e8400-e29b-41d4-a716-446655440002', '2025-08-02', 'enrolled', '770e8400-e29b-41d4-a716-446655440001', 'Nominated by manager for leadership training'),
    ('bb0e8400-e29b-41d4-a716-446655440003', 'aa0e8400-e29b-41d4-a716-446655440002', '770e8400-e29b-41d4-a716-446655440003', '2025-08-03', 'enrolled', '770e8400-e29b-41d4-a716-446655440003', 'Enrolled to enhance React.js skills'),
    ('bb0e8400-e29b-41d4-a716-446655440004', 'aa0e8400-e29b-41d4-a716-446655440002', '770e8400-e29b-41d4-a716-446655440004', '2025-08-04', 'enrolled', '770e8400-e29b-41d4-a716-446655440003', 'Part of technical skill development plan'),
    ('bb0e8400-e29b-41d4-a716-446655440005', 'aa0e8400-e29b-41d4-a716-446655440005', '770e8400-e29b-41d4-a716-446655440005', '2025-08-05', 'enrolled', '770e8400-e29b-41d4-a716-446655440001', 'Enrolled to improve communication skills');

-- Insert Onboarding Checklist Items
INSERT INTO onboarding_checklist (
    employee_id, checklist_item, category, due_date, is_completed, completed_date, completed_by, notes
) VALUES
    -- For David Wilson (newest employee)
    ('770e8400-e29b-41d4-a716-446655440005', 'Complete employee documentation', 'Documentation', '2024-01-15', true, '2024-01-12', '770e8400-e29b-41d4-a716-446655440002', 'All documents submitted and verified'),
    ('770e8400-e29b-41d4-a716-446655440005', 'IT equipment setup', 'IT Setup', '2024-01-12', true, '2024-01-10', '770e8400-e29b-41d4-a716-446655440003', 'Laptop, phone, and access credentials provided'),
    ('770e8400-e29b-41d4-a716-446655440005', 'Office tour and desk assignment', 'Orientation', '2024-01-11', true, '2024-01-10', '770e8400-e29b-41d4-a716-446655440002', 'Completed office tour, assigned desk in IT section'),
    ('770e8400-e29b-41d4-a716-446655440005', 'HR orientation session', 'HR Process', '2024-01-15', false, NULL, NULL, NULL),
    ('770e8400-e29b-41d4-a716-446655440005', 'Team introduction meeting', 'Team Integration', '2024-01-20', false, NULL, NULL, NULL),
    
    -- For Emily Davis
    ('770e8400-e29b-41d4-a716-446655440004', 'Complete employee documentation', 'Documentation', '2023-06-20', true, '2023-06-16', '770e8400-e29b-41d4-a716-446655440002', 'All documentation completed'),
    ('770e8400-e29b-41d4-a716-446655440004', 'IT equipment setup', 'IT Setup', '2023-06-17', true, '2023-06-15', '770e8400-e29b-41d4-a716-446655440003', 'Development environment setup completed'),
    ('770e8400-e29b-41d4-a716-446655440004', 'HR orientation session', 'HR Process', '2023-06-20', true, '2023-06-18', '770e8400-e29b-41d4-a716-446655440002', 'Attended HR orientation'),
    ('770e8400-e29b-41d4-a716-446655440004', 'Team introduction meeting', 'Team Integration', '2023-06-25', true, '2023-06-20', '770e8400-e29b-41d4-a716-446655440003', 'Introduced to development team'),
    ('770e8400-e29b-41d4-a716-446655440004', 'Technical training completion', 'Training', '2023-07-15', true, '2023-07-10', '770e8400-e29b-41d4-a716-446655440003', 'Completed React.js basics training');

-- Insert Exit Processes
INSERT INTO exit_processes (
    id, employee_id, exit_type, last_working_date, reason, initiated_by, initiated_date,
    status, clearance_status, final_settlement_amount, exit_interview_completed,
    exit_interview_feedback, handover_status, assets_returned
) VALUES
    ('cc0e8400-e29b-41d4-a716-446655440001', '770e8400-e29b-41d4-a716-446655440002', 'resignation', '2025-08-30', 'Career growth opportunity in another organization',
     '770e8400-e29b-41d4-a716-446655440002', '2025-08-01', 'in-progress', 'pending', 45000.00, false, NULL, 'in-progress', false),

    ('cc0e8400-e29b-41d4-a716-446655440002', '770e8400-e29b-41d4-a716-446655440004', 'resignation', '2025-08-20', 'Pursuing higher studies',
     '770e8400-e29b-41d4-a716-446655440004', '2025-07-25', 'in-progress', 'partial', 25000.00, true, 'Great experience working here, learned a lot from the team. Suggestions for improvement: more flexible work hours and additional technical training opportunities.', 'completed', true),

    ('cc0e8400-e29b-41d4-a716-446655440003', '770e8400-e29b-41d4-a716-446655440003', 'transfer', '2025-09-15', 'Internal transfer to US office',
     '770e8400-e29b-41d4-a716-446655440001', '2025-08-05', 'initiated', 'not-started', 0.00, false, NULL, 'not-started', false),

    ('cc0e8400-e29b-41d4-a716-446655440004', '770e8400-e29b-41d4-a716-446655440005', 'resignation', '2025-08-25', 'Better salary offer from another company',
     '770e8400-e29b-41d4-a716-446655440005', '2025-08-03', 'in-progress', 'pending', 18000.00, false, NULL, 'pending', false);

-- Update department heads
UPDATE departments SET head_id = '770e8400-e29b-41d4-a716-446655440001' WHERE name = 'Human Resources';
UPDATE departments SET head_id = '770e8400-e29b-41d4-a716-446655440003' WHERE name = 'Information Technology';

-- Display summary
SELECT 'Dummy data insertion completed successfully!' as status;
SELECT 'Total Departments: ' || COUNT(*) as departments FROM departments;
SELECT 'Total Designations: ' || COUNT(*) as designations FROM designations;
SELECT 'Total Employees: ' || COUNT(*) as employees FROM employees;
SELECT 'Total Attendance Records: ' || COUNT(*) as attendance FROM attendance;
SELECT 'Total Leave Applications: ' || COUNT(*) as leaves FROM leaves;
SELECT 'Total Payroll Records: ' || COUNT(*) as payroll FROM payroll;
SELECT 'Total Performance Reviews: ' || COUNT(*) as performance_reviews FROM performance_reviews;
SELECT 'Total Job Postings: ' || COUNT(*) as job_postings FROM job_postings;
SELECT 'Total Job Applications: ' || COUNT(*) as job_applications FROM job_applications;
SELECT 'Total Training Programs: ' || COUNT(*) as training_programs FROM training_programs;
SELECT 'Total Training Enrollments: ' || COUNT(*) as training_enrollments FROM training_enrollments;
SELECT 'Total Onboarding Checklist Items: ' || COUNT(*) as onboarding_checklist FROM onboarding_checklist;
SELECT 'Total Exit Processes: ' || COUNT(*) as exit_processes FROM exit_processes;
