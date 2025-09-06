-- HRMS Stored Procedures for Business Logic
-- All procedures return JSON for API compatibility

-- Function to get employee details with department and manager info
CREATE OR REPLACE FUNCTION sp_get_employee_details(p_employee_id UUID)
RETURNS JSON AS $$
DECLARE
    result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'id', e.id,
            'employeeId', e.employee_id,
            'firstName', e.first_name,
            'lastName', e.last_name,
            'email', e.email,
            'phone', e.phone,
            'dateOfBirth', e.date_of_birth,
            'gender', e.gender,
            'maritalStatus', e.marital_status,
            'address', e.address,
            'city', e.city,
            'state', e.state,
            'country', e.country,
            'postalCode', e.postal_code,
            'joiningDate', e.joining_date,
            'employmentType', e.employment_type,
            'workLocation', e.work_location,
            'basicSalary', e.basic_salary,
            'currency', e.currency,
            'status', e.status,
            'profilePicture', e.profile_picture,
            'emergencyContactName', e.emergency_contact_name,
            'emergencyContactPhone', e.emergency_contact_phone,
            'emergencyContactRelation', e.emergency_contact_relation,
            'documents', e.documents,
            'department', json_build_object(
                'id', d.id,
                'name', d.name,
                'description', d.description
            ),
            'designation', json_build_object(
                'id', des.id,
                'title', des.title,
                'level', des.level
            ),
            'reportingManager', CASE 
                WHEN rm.id IS NOT NULL THEN json_build_object(
                    'id', rm.id,
                    'employeeId', rm.employee_id,
                    'firstName', rm.first_name,
                    'lastName', rm.last_name,
                    'email', rm.email
                )
                ELSE NULL
            END,
            'createdAt', e.created_at,
            'updatedAt', e.updated_at
        )
    ) INTO result
    FROM employees e
    LEFT JOIN departments d ON e.department_id = d.id
    LEFT JOIN designations des ON e.designation_id = des.id
    LEFT JOIN employees rm ON e.reporting_manager_id = rm.id
    WHERE e.id = p_employee_id;
    
    IF result IS NULL THEN
        result := json_build_object(
            'success', false,
            'message', 'Employee not found'
        );
    END IF;
    
    RETURN result;
END;
$$ LANGUAGE plpgsql;

-- Function to get employees with pagination and filters
CREATE OR REPLACE FUNCTION sp_get_employees(
    p_page INTEGER DEFAULT 1,
    p_limit INTEGER DEFAULT 10,
    p_department_id UUID DEFAULT NULL,
    p_status employment_status DEFAULT NULL,
    p_search TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_offset INTEGER;
    v_total_count INTEGER;
    v_employees JSON;
BEGIN
    v_offset := (p_page - 1) * p_limit;
    
    -- Get total count
    SELECT COUNT(*) INTO v_total_count
    FROM employees e
    LEFT JOIN departments d ON e.department_id = d.id
    WHERE (p_department_id IS NULL OR e.department_id = p_department_id)
      AND (p_status IS NULL OR e.status = p_status)
      AND (p_search IS NULL OR 
           e.first_name ILIKE '%' || p_search || '%' OR
           e.last_name ILIKE '%' || p_search || '%' OR
           e.email ILIKE '%' || p_search || '%' OR
           e.employee_id ILIKE '%' || p_search || '%');
    
    -- Get employees data
    SELECT json_agg(
        json_build_object(
            'id', e.id,
            'employeeId', e.employee_id,
            'firstName', e.first_name,
            'lastName', e.last_name,
            'email', e.email,
            'phone', e.phone,
            'joiningDate', e.joining_date,
            'status', e.status,
            'basicSalary', e.basic_salary,
            'department', json_build_object(
                'id', d.id,
                'name', d.name
            ),
            'designation', json_build_object(
                'id', des.id,
                'title', des.title
            ),
            'reportingManager', CASE 
                WHEN rm.id IS NOT NULL THEN json_build_object(
                    'id', rm.id,
                    'firstName', rm.first_name,
                    'lastName', rm.last_name
                )
                ELSE NULL
            END
        )
    ) INTO v_employees
    FROM employees e
    LEFT JOIN departments d ON e.department_id = d.id
    LEFT JOIN designations des ON e.designation_id = des.id
    LEFT JOIN employees rm ON e.reporting_manager_id = rm.id
    WHERE (p_department_id IS NULL OR e.department_id = p_department_id)
      AND (p_status IS NULL OR e.status = p_status)
      AND (p_search IS NULL OR 
           e.first_name ILIKE '%' || p_search || '%' OR
           e.last_name ILIKE '%' || p_search || '%' OR
           e.email ILIKE '%' || p_search || '%' OR
           e.employee_id ILIKE '%' || p_search || '%')
    ORDER BY e.created_at DESC
    LIMIT p_limit OFFSET v_offset;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'employees', COALESCE(v_employees, '[]'::json),
            'pagination', json_build_object(
                'currentPage', p_page,
                'totalPages', CEIL(v_total_count::DECIMAL / p_limit),
                'totalItems', v_total_count,
                'itemsPerPage', p_limit
            )
        )
    );
END;
$$ LANGUAGE plpgsql;

-- Function to create new employee
CREATE OR REPLACE FUNCTION sp_create_employee(p_employee_data JSON)
RETURNS JSON AS $$
DECLARE
    v_employee_id UUID;
    v_result JSON;
BEGIN
    INSERT INTO employees (
        employee_id, first_name, last_name, email, phone, date_of_birth,
        gender, marital_status, address, city, state, country, postal_code,
        department_id, designation_id, joining_date, employment_type,
        work_location, reporting_manager_id, basic_salary, currency,
        bank_account_number, bank_name, bank_branch, ifsc_code,
        emergency_contact_name, emergency_contact_phone, emergency_contact_relation,
        documents
    ) VALUES (
        (p_employee_data->>'employeeId')::VARCHAR,
        (p_employee_data->>'firstName')::VARCHAR,
        (p_employee_data->>'lastName')::VARCHAR,
        (p_employee_data->>'email')::VARCHAR,
        (p_employee_data->>'phone')::VARCHAR,
        (p_employee_data->>'dateOfBirth')::DATE,
        (p_employee_data->>'gender')::gender_type,
        (p_employee_data->>'maritalStatus')::marital_status,
        (p_employee_data->>'address')::TEXT,
        (p_employee_data->>'city')::VARCHAR,
        (p_employee_data->>'state')::VARCHAR,
        (p_employee_data->>'country')::VARCHAR,
        (p_employee_data->>'postalCode')::VARCHAR,
        (p_employee_data->>'departmentId')::UUID,
        (p_employee_data->>'designationId')::UUID,
        (p_employee_data->>'joiningDate')::DATE,
        (p_employee_data->>'employmentType')::employment_type,
        (p_employee_data->>'workLocation')::VARCHAR,
        (p_employee_data->>'reportingManagerId')::UUID,
        (p_employee_data->>'basicSalary')::DECIMAL,
        (p_employee_data->>'currency')::VARCHAR,
        (p_employee_data->>'bankAccountNumber')::VARCHAR,
        (p_employee_data->>'bankName')::VARCHAR,
        (p_employee_data->>'bankBranch')::VARCHAR,
        (p_employee_data->>'ifscCode')::VARCHAR,
        (p_employee_data->>'emergencyContactName')::VARCHAR,
        (p_employee_data->>'emergencyContactPhone')::VARCHAR,
        (p_employee_data->>'emergencyContactRelation')::VARCHAR,
        (p_employee_data->'documents')::JSONB
    ) RETURNING id INTO v_employee_id;
    
    -- Initialize leave balances for the new employee
    INSERT INTO leave_balances (employee_id, leave_type, year, allocated, balance)
    VALUES 
        (v_employee_id, 'CL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_employee_id, 'SL', EXTRACT(YEAR FROM CURRENT_DATE), 12, 12),
        (v_employee_id, 'PL', EXTRACT(YEAR FROM CURRENT_DATE), 21, 21);
    
    -- Get the created employee details
    SELECT sp_get_employee_details(v_employee_id) INTO v_result;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Employee created successfully',
        'data', (v_result->'data')
    );
    
EXCEPTION
    WHEN unique_violation THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee ID or email already exists'
        );
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error creating employee: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to update employee
CREATE OR REPLACE FUNCTION sp_update_employee(p_employee_id UUID, p_employee_data JSON)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    UPDATE employees SET
        first_name = COALESCE((p_employee_data->>'firstName')::VARCHAR, first_name),
        last_name = COALESCE((p_employee_data->>'lastName')::VARCHAR, last_name),
        email = COALESCE((p_employee_data->>'email')::VARCHAR, email),
        phone = COALESCE((p_employee_data->>'phone')::VARCHAR, phone),
        date_of_birth = COALESCE((p_employee_data->>'dateOfBirth')::DATE, date_of_birth),
        gender = COALESCE((p_employee_data->>'gender')::gender_type, gender),
        marital_status = COALESCE((p_employee_data->>'maritalStatus')::marital_status, marital_status),
        address = COALESCE((p_employee_data->>'address')::TEXT, address),
        city = COALESCE((p_employee_data->>'city')::VARCHAR, city),
        state = COALESCE((p_employee_data->>'state')::VARCHAR, state),
        country = COALESCE((p_employee_data->>'country')::VARCHAR, country),
        postal_code = COALESCE((p_employee_data->>'postalCode')::VARCHAR, postal_code),
        department_id = COALESCE((p_employee_data->>'departmentId')::UUID, department_id),
        designation_id = COALESCE((p_employee_data->>'designationId')::UUID, designation_id),
        employment_type = COALESCE((p_employee_data->>'employmentType')::employment_type, employment_type),
        work_location = COALESCE((p_employee_data->>'workLocation')::VARCHAR, work_location),
        reporting_manager_id = COALESCE((p_employee_data->>'reportingManagerId')::UUID, reporting_manager_id),
        basic_salary = COALESCE((p_employee_data->>'basicSalary')::DECIMAL, basic_salary),
        currency = COALESCE((p_employee_data->>'currency')::VARCHAR, currency),
        bank_account_number = COALESCE((p_employee_data->>'bankAccountNumber')::VARCHAR, bank_account_number),
        bank_name = COALESCE((p_employee_data->>'bankName')::VARCHAR, bank_name),
        bank_branch = COALESCE((p_employee_data->>'bankBranch')::VARCHAR, bank_branch),
        ifsc_code = COALESCE((p_employee_data->>'ifscCode')::VARCHAR, ifsc_code),
        status = COALESCE((p_employee_data->>'status')::employment_status, status),
        emergency_contact_name = COALESCE((p_employee_data->>'emergencyContactName')::VARCHAR, emergency_contact_name),
        emergency_contact_phone = COALESCE((p_employee_data->>'emergencyContactPhone')::VARCHAR, emergency_contact_phone),
        emergency_contact_relation = COALESCE((p_employee_data->>'emergencyContactRelation')::VARCHAR, emergency_contact_relation),
        documents = COALESCE((p_employee_data->'documents')::JSONB, documents)
    WHERE id = p_employee_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee not found'
        );
    END IF;
    
    -- Get updated employee details
    SELECT sp_get_employee_details(p_employee_id) INTO v_result;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Employee updated successfully',
        'data', (v_result->'data')
    );
    
EXCEPTION
    WHEN unique_violation THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Email already exists'
        );
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error updating employee: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to get attendance records
CREATE OR REPLACE FUNCTION sp_get_attendance(
    p_employee_id UUID DEFAULT NULL,
    p_date_from DATE DEFAULT NULL,
    p_date_to DATE DEFAULT NULL,
    p_page INTEGER DEFAULT 1,
    p_limit INTEGER DEFAULT 10
)
RETURNS JSON AS $$
DECLARE
    v_offset INTEGER;
    v_total_count INTEGER;
    v_attendance JSON;
BEGIN
    v_offset := (p_page - 1) * p_limit;
    
    -- Set default date range if not provided
    IF p_date_from IS NULL THEN
        p_date_from := CURRENT_DATE - INTERVAL '30 days';
    END IF;
    
    IF p_date_to IS NULL THEN
        p_date_to := CURRENT_DATE;
    END IF;
    
    -- Get total count
    SELECT COUNT(*) INTO v_total_count
    FROM attendance a
    JOIN employees e ON a.employee_id = e.id
    WHERE (p_employee_id IS NULL OR a.employee_id = p_employee_id)
      AND a.date BETWEEN p_date_from AND p_date_to;
    
    -- Get attendance data
    SELECT json_agg(
        json_build_object(
            'id', a.id,
            'date', a.date,
            'checkInTime', a.check_in_time,
            'checkOutTime', a.check_out_time,
            'totalHours', a.total_hours,
            'overtimeHours', a.overtime_hours,
            'breakHours', a.break_hours,
            'status', a.status,
            'attendanceType', a.attendance_type,
            'location', a.location,
            'notes', a.notes,
            'employee', json_build_object(
                'id', e.id,
                'employeeId', e.employee_id,
                'firstName', e.first_name,
                'lastName', e.last_name
            )
        )
    ) INTO v_attendance
    FROM attendance a
    JOIN employees e ON a.employee_id = e.id
    WHERE (p_employee_id IS NULL OR a.employee_id = p_employee_id)
      AND a.date BETWEEN p_date_from AND p_date_to
    ORDER BY a.date DESC, a.check_in_time DESC
    LIMIT p_limit OFFSET v_offset;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'attendance', COALESCE(v_attendance, '[]'::json),
            'pagination', json_build_object(
                'currentPage', p_page,
                'totalPages', CEIL(v_total_count::DECIMAL / p_limit),
                'totalItems', v_total_count,
                'itemsPerPage', p_limit
            )
        )
    );
END;
$$ LANGUAGE plpgsql;

-- Function to mark attendance
CREATE OR REPLACE FUNCTION sp_mark_attendance(p_attendance_data JSON)
RETURNS JSON AS $$
DECLARE
    v_attendance_id UUID;
    v_existing_id UUID;
BEGIN
    -- Check if attendance already exists for this employee and date
    SELECT id INTO v_existing_id
    FROM attendance
    WHERE employee_id = (p_attendance_data->>'employeeId')::UUID
      AND date = (p_attendance_data->>'date')::DATE;
    
    IF v_existing_id IS NOT NULL THEN
        -- Update existing attendance
        UPDATE attendance SET
            check_in_time = COALESCE((p_attendance_data->>'checkInTime')::TIME, check_in_time),
            check_out_time = COALESCE((p_attendance_data->>'checkOutTime')::TIME, check_out_time),
            total_hours = COALESCE((p_attendance_data->>'totalHours')::DECIMAL, total_hours),
            overtime_hours = COALESCE((p_attendance_data->>'overtimeHours')::DECIMAL, overtime_hours),
            break_hours = COALESCE((p_attendance_data->>'breakHours')::DECIMAL, break_hours),
            status = COALESCE((p_attendance_data->>'status')::attendance_status, status),
            attendance_type = COALESCE((p_attendance_data->>'attendanceType')::attendance_type, attendance_type),
            location = COALESCE((p_attendance_data->>'location')::VARCHAR, location),
            latitude = COALESCE((p_attendance_data->>'latitude')::DECIMAL, latitude),
            longitude = COALESCE((p_attendance_data->>'longitude')::DECIMAL, longitude),
            selfie_url = COALESCE((p_attendance_data->>'selfieUrl')::VARCHAR, selfie_url),
            notes = COALESCE((p_attendance_data->>'notes')::TEXT, notes)
        WHERE id = v_existing_id;
        
        v_attendance_id := v_existing_id;
    ELSE
        -- Create new attendance record
        INSERT INTO attendance (
            employee_id, date, check_in_time, check_out_time, total_hours,
            overtime_hours, break_hours, status, attendance_type, location,
            latitude, longitude, selfie_url, notes
        ) VALUES (
            (p_attendance_data->>'employeeId')::UUID,
            (p_attendance_data->>'date')::DATE,
            (p_attendance_data->>'checkInTime')::TIME,
            (p_attendance_data->>'checkOutTime')::TIME,
            (p_attendance_data->>'totalHours')::DECIMAL,
            COALESCE((p_attendance_data->>'overtimeHours')::DECIMAL, 0),
            COALESCE((p_attendance_data->>'breakHours')::DECIMAL, 0),
            COALESCE((p_attendance_data->>'status')::attendance_status, 'Present'),
            COALESCE((p_attendance_data->>'attendanceType')::attendance_type, 'Manual'),
            (p_attendance_data->>'location')::VARCHAR,
            (p_attendance_data->>'latitude')::DECIMAL,
            (p_attendance_data->>'longitude')::DECIMAL,
            (p_attendance_data->>'selfieUrl')::VARCHAR,
            (p_attendance_data->>'notes')::TEXT
        ) RETURNING id INTO v_attendance_id;
    END IF;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Attendance marked successfully',
        'data', json_build_object('id', v_attendance_id)
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error marking attendance: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to apply for leave
CREATE OR REPLACE FUNCTION sp_apply_leave(p_leave_data JSON)
RETURNS JSON AS $$
DECLARE
    v_leave_id UUID;
    v_total_days INTEGER;
    v_balance DECIMAL(4,1);
BEGIN
    -- Calculate total days
    v_total_days := (p_leave_data->>'endDate')::DATE - (p_leave_data->>'startDate')::DATE + 1;
    
    -- Check leave balance
    SELECT balance INTO v_balance
    FROM leave_balances
    WHERE employee_id = (p_leave_data->>'employeeId')::UUID
      AND leave_type = (p_leave_data->>'leaveType')::leave_type
      AND year = EXTRACT(YEAR FROM (p_leave_data->>'startDate')::DATE);
    
    IF v_balance IS NULL THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Leave balance not found for this leave type'
        );
    END IF;
    
    IF v_balance < v_total_days THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Insufficient leave balance. Available: ' || v_balance || ' days'
        );
    END IF;
    
    -- Create leave application
    INSERT INTO leaves (
        employee_id, leave_type, start_date, end_date, total_days,
        reason, is_half_day, half_day_session, attachments,
        contact_number, emergency_contact
    ) VALUES (
        (p_leave_data->>'employeeId')::UUID,
        (p_leave_data->>'leaveType')::leave_type,
        (p_leave_data->>'startDate')::DATE,
        (p_leave_data->>'endDate')::DATE,
        v_total_days,
        (p_leave_data->>'reason')::TEXT,
        COALESCE((p_leave_data->>'isHalfDay')::BOOLEAN, false),
        (p_leave_data->>'halfDaySession')::VARCHAR,
        (p_leave_data->'attachments')::JSONB,
        (p_leave_data->>'contactNumber')::VARCHAR,
        (p_leave_data->>'emergencyContact')::VARCHAR
    ) RETURNING id INTO v_leave_id;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Leave application submitted successfully',
        'data', json_build_object('id', v_leave_id)
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error applying for leave: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to approve/reject leave
CREATE OR REPLACE FUNCTION sp_process_leave(
    p_leave_id UUID,
    p_action VARCHAR,
    p_approved_by UUID,
    p_rejection_reason TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_leave_record RECORD;
BEGIN
    -- Get leave details
    SELECT * INTO v_leave_record
    FROM leaves
    WHERE id = p_leave_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Leave application not found'
        );
    END IF;
    
    IF v_leave_record.status != 'Pending' THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Leave application already processed'
        );
    END IF;
    
    IF p_action = 'approve' THEN
        -- Approve leave
        UPDATE leaves SET
            status = 'Approved',
            approved_by = p_approved_by,
            approved_date = CURRENT_DATE
        WHERE id = p_leave_id;
        
        -- Update leave balance
        UPDATE leave_balances SET
            used = used + v_leave_record.total_days,
            balance = balance - v_leave_record.total_days
        WHERE employee_id = v_leave_record.employee_id
          AND leave_type = v_leave_record.leave_type
          AND year = EXTRACT(YEAR FROM v_leave_record.start_date);
        
        RETURN json_build_object(
            'success', true,
            'message', 'Leave approved successfully'
        );
        
    ELSIF p_action = 'reject' THEN
        -- Reject leave
        UPDATE leaves SET
            status = 'Rejected',
            approved_by = p_approved_by,
            approved_date = CURRENT_DATE,
            rejection_reason = p_rejection_reason
        WHERE id = p_leave_id;
        
        RETURN json_build_object(
            'success', true,
            'message', 'Leave rejected successfully'
        );
    ELSE
        RETURN json_build_object(
            'success', false,
            'message', 'Invalid action. Use approve or reject'
        );
    END IF;
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error processing leave: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to get dashboard statistics
CREATE OR REPLACE FUNCTION sp_get_dashboard_stats()
RETURNS JSON AS $$
DECLARE
    v_total_employees INTEGER;
    v_active_employees INTEGER;
    v_present_today INTEGER;
    v_on_leave_today INTEGER;
    v_pending_leaves INTEGER;
    v_new_applications INTEGER;
    v_departments JSON;
    v_attendance_trends JSON;
BEGIN
    -- Get employee counts
    SELECT COUNT(*) INTO v_total_employees FROM employees;
    SELECT COUNT(*) INTO v_active_employees FROM employees WHERE status = 'Active';
    
    -- Get today's attendance
    SELECT COUNT(*) INTO v_present_today 
    FROM attendance 
    WHERE date = CURRENT_DATE AND status = 'Present';
    
    -- Get employees on leave today
    SELECT COUNT(DISTINCT l.employee_id) INTO v_on_leave_today
    FROM leaves l
    WHERE l.status = 'Approved'
      AND CURRENT_DATE BETWEEN l.start_date AND l.end_date;
    
    -- Get pending leaves
    SELECT COUNT(*) INTO v_pending_leaves FROM leaves WHERE status = 'Pending';
    
    -- Get new job applications this month
    SELECT COUNT(*) INTO v_new_applications 
    FROM job_applications 
    WHERE EXTRACT(MONTH FROM application_date) = EXTRACT(MONTH FROM CURRENT_DATE)
      AND EXTRACT(YEAR FROM application_date) = EXTRACT(YEAR FROM CURRENT_DATE);
    
    -- Get department-wise employee count
    SELECT json_agg(
        json_build_object(
            'department', d.name,
            'count', COALESCE(emp_count.count, 0)
        )
    ) INTO v_departments
    FROM departments d
    LEFT JOIN (
        SELECT department_id, COUNT(*) as count
        FROM employees
        WHERE status = 'Active'
        GROUP BY department_id
    ) emp_count ON d.id = emp_count.department_id;
    
    -- Get attendance trends for last 7 days
    SELECT json_agg(
        json_build_object(
            'date', attendance_date,
            'present', present_count,
            'absent', absent_count
        ) ORDER BY attendance_date
    ) INTO v_attendance_trends
    FROM (
        SELECT 
            a.date as attendance_date,
            COUNT(CASE WHEN a.status = 'Present' THEN 1 END) as present_count,
            COUNT(CASE WHEN a.status = 'Absent' THEN 1 END) as absent_count
        FROM attendance a
        WHERE a.date >= CURRENT_DATE - INTERVAL '7 days'
        GROUP BY a.date
        ORDER BY a.date
    ) trends;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'totalEmployees', v_total_employees,
            'activeEmployees', v_active_employees,
            'presentToday', v_present_today,
            'onLeaveToday', v_on_leave_today,
            'pendingLeaves', v_pending_leaves,
            'newApplications', v_new_applications,
            'departmentStats', COALESCE(v_departments, '[]'::json),
            'attendanceTrends', COALESCE(v_attendance_trends, '[]'::json)
        )
    );
END;
$$ LANGUAGE plpgsql;

-- Function to generate payroll
CREATE OR REPLACE FUNCTION sp_generate_payroll(
    p_employee_id UUID,
    p_pay_period_start DATE,
    p_pay_period_end DATE
)
RETURNS JSON AS $$
DECLARE
    v_employee RECORD;
    v_working_days INTEGER;
    v_present_days INTEGER;
    v_overtime_hours DECIMAL(5,2);
    v_gross_salary DECIMAL(12,2);
    v_net_salary DECIMAL(12,2);
    v_payroll_id UUID;
BEGIN
    -- Get employee details
    SELECT * INTO v_employee FROM employees WHERE id = p_employee_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee not found'
        );
    END IF;
    
    -- Calculate working days in period
    SELECT COUNT(*)::INTEGER INTO v_working_days
    FROM generate_series(p_pay_period_start, p_pay_period_end, '1 day'::interval) AS day
    WHERE EXTRACT(DOW FROM day) NOT IN (0, 6); -- Exclude weekends
    
    -- Calculate present days
    SELECT COUNT(*)::INTEGER INTO v_present_days
    FROM attendance
    WHERE employee_id = p_employee_id
      AND date BETWEEN p_pay_period_start AND p_pay_period_end
      AND status = 'Present';
    
    -- Calculate overtime hours
    SELECT COALESCE(SUM(overtime_hours), 0) INTO v_overtime_hours
    FROM attendance
    WHERE employee_id = p_employee_id
      AND date BETWEEN p_pay_period_start AND p_pay_period_end;
    
    -- Calculate gross salary (basic salary * present days / working days)
    v_gross_salary := (v_employee.basic_salary * v_present_days) / v_working_days;
    
    -- Add overtime (assuming overtime rate is 1.5x hourly rate)
    v_gross_salary := v_gross_salary + (v_overtime_hours * (v_employee.basic_salary / (v_working_days * 8)) * 1.5);
    
    -- Calculate deductions (simplified calculation)
    v_net_salary := v_gross_salary * 0.88; -- Assuming 12% total deductions
    
    -- Insert payroll record
    INSERT INTO payroll (
        employee_id, pay_period_start, pay_period_end,
        basic_salary, gross_salary, net_salary,
        tax_deduction, pf_deduction, esi_deduction,
        overtime_amount
    ) VALUES (
        p_employee_id, p_pay_period_start, p_pay_period_end,
        v_employee.basic_salary, v_gross_salary, v_net_salary,
        v_gross_salary * 0.10, -- 10% tax
        v_gross_salary * 0.012, -- 1.2% PF
        v_gross_salary * 0.008, -- 0.8% ESI
        v_overtime_hours * (v_employee.basic_salary / (v_working_days * 8)) * 1.5
    ) RETURNING id INTO v_payroll_id;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Payroll generated successfully',
        'data', json_build_object(
            'payrollId', v_payroll_id,
            'workingDays', v_working_days,
            'presentDays', v_present_days,
            'overtimeHours', v_overtime_hours,
            'grossSalary', v_gross_salary,
            'netSalary', v_net_salary
        )
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error generating payroll: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;
