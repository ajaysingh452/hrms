-- Additional Business Logic Procedures for HRMS
-- This file contains supplementary stored procedures for advanced business logic

-- 1. Bulk attendance import procedure
CREATE OR REPLACE FUNCTION sp_bulk_import_attendance(p_attendance_data JSON)
RETURNS JSON AS $$
DECLARE
    v_record JSON;
    v_success_count INTEGER := 0;
    v_error_count INTEGER := 0;
    v_errors JSON := '[]'::JSON;
BEGIN
    FOR v_record IN SELECT * FROM json_array_elements(p_attendance_data->'data')
    LOOP
        BEGIN
            PERFORM sp_mark_attendance(v_record);
            v_success_count := v_success_count + 1;
        EXCEPTION
            WHEN OTHERS THEN
                v_error_count := v_error_count + 1;
                v_errors := v_errors || json_build_object(
                    'record', v_record,
                    'error', SQLERRM
                )::JSON;
        END;
    END LOOP;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Bulk attendance import completed',
        'data', json_build_object(
            'successCount', v_success_count,
            'errorCount', v_error_count,
            'errors', v_errors
        )
    );
END;
$$ LANGUAGE plpgsql;

-- 2. Employee transfer procedure
CREATE OR REPLACE FUNCTION sp_transfer_employee(
    p_employee_id UUID,
    p_new_department_id UUID,
    p_new_designation_id UUID,
    p_transfer_date DATE DEFAULT CURRENT_DATE,
    p_reason TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_old_department VARCHAR(100);
    v_old_designation VARCHAR(100);
    v_new_department VARCHAR(100);
    v_new_designation VARCHAR(100);
BEGIN
    -- Get current department and designation names
    SELECT d.name, des.title INTO v_old_department, v_old_designation
    FROM employees e
    JOIN departments d ON e.department_id = d.id
    JOIN designations des ON e.designation_id = des.id
    WHERE e.id = p_employee_id;
    
    -- Get new department and designation names
    SELECT d.name, des.title INTO v_new_department, v_new_designation
    FROM departments d, designations des
    WHERE d.id = p_new_department_id AND des.id = p_new_designation_id;
    
    -- Update employee record
    UPDATE employees SET
        department_id = p_new_department_id,
        designation_id = p_new_designation_id,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_employee_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee not found'
        );
    END IF;
    
    -- Log the transfer in audit logs
    INSERT INTO audit_logs (table_name, record_id, action, new_values)
    VALUES (
        'employee_transfer',
        p_employee_id,
        'TRANSFER',
        json_build_object(
            'transferDate', p_transfer_date,
            'fromDepartment', v_old_department,
            'toDepartment', v_new_department,
            'fromDesignation', v_old_designation,
            'toDesignation', v_new_designation,
            'reason', p_reason
        )
    );
    
    RETURN json_build_object(
        'success', true,
        'message', 'Employee transferred successfully',
        'data', json_build_object(
            'transferDate', p_transfer_date,
            'fromDepartment', v_old_department,
            'toDepartment', v_new_department,
            'fromDesignation', v_old_designation,
            'toDesignation', v_new_designation
        )
    );
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error transferring employee: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- 3. Get employee hierarchy
CREATE OR REPLACE FUNCTION sp_get_employee_hierarchy(p_manager_id UUID DEFAULT NULL)
RETURNS JSON AS $$
WITH RECURSIVE employee_hierarchy AS (
    -- Base case: top-level managers or specific manager
    SELECT 
        e.id, e.employee_id, e.first_name, e.last_name, 
        e.email, e.department_id, e.designation_id, 
        e.reporting_manager_id, 0 as level,
        ARRAY[e.id] as path
    FROM employees e
    WHERE (p_manager_id IS NULL AND e.reporting_manager_id IS NULL) 
       OR (p_manager_id IS NOT NULL AND e.id = p_manager_id)
    
    UNION ALL
    
    -- Recursive case: employees reporting to managers in hierarchy
    SELECT 
        e.id, e.employee_id, e.first_name, e.last_name,
        e.email, e.department_id, e.designation_id,
        e.reporting_manager_id, eh.level + 1,
        eh.path || e.id
    FROM employees e
    INNER JOIN employee_hierarchy eh ON e.reporting_manager_id = eh.id
    WHERE NOT e.id = ANY(eh.path) -- Prevent cycles
)
SELECT json_build_object(
    'success', true,
    'data', json_agg(
        json_build_object(
            'id', eh.id,
            'employeeId', eh.employee_id,
            'firstName', eh.first_name,
            'lastName', eh.last_name,
            'email', eh.email,
            'level', eh.level,
            'department', d.name,
            'designation', des.title,
            'reportingManagerId', eh.reporting_manager_id
        ) ORDER BY eh.level, eh.first_name
    )
)
FROM employee_hierarchy eh
LEFT JOIN departments d ON eh.department_id = d.id
LEFT JOIN designations des ON eh.designation_id = des.id;
$$ LANGUAGE sql;

-- 4. Generate employee reports
CREATE OR REPLACE FUNCTION sp_generate_employee_report(
    p_report_type VARCHAR,
    p_department_id UUID DEFAULT NULL,
    p_date_from DATE DEFAULT NULL,
    p_date_to DATE DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    CASE p_report_type
        WHEN 'attendance_summary' THEN
            SELECT json_build_object(
                'success', true,
                'reportType', 'attendance_summary',
                'data', json_agg(
                    json_build_object(
                        'employeeId', e.employee_id,
                        'employeeName', e.first_name || ' ' || e.last_name,
                        'department', d.name,
                        'totalDays', attendance_stats.total_days,
                        'presentDays', attendance_stats.present_days,
                        'absentDays', attendance_stats.absent_days,
                        'attendancePercentage', attendance_stats.attendance_percentage
                    )
                )
            ) INTO v_result
            FROM employees e
            LEFT JOIN departments d ON e.department_id = d.id
            LEFT JOIN (
                SELECT 
                    employee_id,
                    COUNT(*) as total_days,
                    COUNT(CASE WHEN status = 'Present' THEN 1 END) as present_days,
                    COUNT(CASE WHEN status = 'Absent' THEN 1 END) as absent_days,
                    ROUND(
                        (COUNT(CASE WHEN status = 'Present' THEN 1 END)::DECIMAL / COUNT(*)) * 100, 
                        2
                    ) as attendance_percentage
                FROM attendance
                WHERE date BETWEEN COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days') 
                                AND COALESCE(p_date_to, CURRENT_DATE)
                GROUP BY employee_id
            ) attendance_stats ON e.id = attendance_stats.employee_id
            WHERE (p_department_id IS NULL OR e.department_id = p_department_id)
              AND e.status = 'Active';
              
        WHEN 'leave_summary' THEN
            SELECT json_build_object(
                'success', true,
                'reportType', 'leave_summary',
                'data', json_agg(
                    json_build_object(
                        'employeeId', e.employee_id,
                        'employeeName', e.first_name || ' ' || e.last_name,
                        'department', d.name,
                        'totalLeaves', leave_stats.total_leaves,
                        'approvedLeaves', leave_stats.approved_leaves,
                        'pendingLeaves', leave_stats.pending_leaves,
                        'rejectedLeaves', leave_stats.rejected_leaves
                    )
                )
            ) INTO v_result
            FROM employees e
            LEFT JOIN departments d ON e.department_id = d.id
            LEFT JOIN (
                SELECT 
                    employee_id,
                    COUNT(*) as total_leaves,
                    COUNT(CASE WHEN status = 'Approved' THEN 1 END) as approved_leaves,
                    COUNT(CASE WHEN status = 'Pending' THEN 1 END) as pending_leaves,
                    COUNT(CASE WHEN status = 'Rejected' THEN 1 END) as rejected_leaves
                FROM leaves
                WHERE start_date BETWEEN COALESCE(p_date_from, CURRENT_DATE - INTERVAL '30 days') 
                                      AND COALESCE(p_date_to, CURRENT_DATE)
                GROUP BY employee_id
            ) leave_stats ON e.id = leave_stats.employee_id
            WHERE (p_department_id IS NULL OR e.department_id = p_department_id)
              AND e.status = 'Active';
              
        ELSE
            v_result := json_build_object(
                'success', false,
                'message', 'Invalid report type. Supported types: attendance_summary, leave_summary'
            );
    END CASE;
    
    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- 5. Calculate overtime compensation
CREATE OR REPLACE FUNCTION sp_calculate_overtime_compensation(
    p_employee_id UUID,
    p_month INTEGER DEFAULT NULL,
    p_year INTEGER DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_employee RECORD;
    v_month INTEGER;
    v_year INTEGER;
    v_total_overtime DECIMAL(6,2);
    v_regular_hourly_rate DECIMAL(10,2);
    v_overtime_rate DECIMAL(10,2);
    v_overtime_compensation DECIMAL(10,2);
BEGIN
    v_month := COALESCE(p_month, EXTRACT(MONTH FROM CURRENT_DATE));
    v_year := COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE));
    
    -- Get employee details
    SELECT * INTO v_employee FROM employees WHERE id = p_employee_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee not found'
        );
    END IF;
    
    -- Calculate total overtime hours for the month
    SELECT COALESCE(SUM(overtime_hours), 0) INTO v_total_overtime
    FROM attendance
    WHERE employee_id = p_employee_id
      AND EXTRACT(MONTH FROM date) = v_month
      AND EXTRACT(YEAR FROM date) = v_year;
    
    -- Calculate hourly rates (assuming 22 working days, 8 hours per day)
    v_regular_hourly_rate := v_employee.basic_salary / (22 * 8);
    v_overtime_rate := v_regular_hourly_rate * 1.5; -- 1.5x for overtime
    v_overtime_compensation := v_total_overtime * v_overtime_rate;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'employeeId', v_employee.employee_id,
            'month', v_month,
            'year', v_year,
            'totalOvertimeHours', v_total_overtime,
            'regularHourlyRate', v_regular_hourly_rate,
            'overtimeRate', v_overtime_rate,
            'overtimeCompensation', v_overtime_compensation,
            'basicSalary', v_employee.basic_salary
        )
    );
END;
$$ LANGUAGE plpgsql;

-- 6. Advanced leave analytics
CREATE OR REPLACE FUNCTION sp_get_leave_analytics(
    p_department_id UUID DEFAULT NULL,
    p_year INTEGER DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_year INTEGER;
    v_analytics JSON;
BEGIN
    v_year := COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE));
    
    WITH leave_analytics AS (
        SELECT 
            d.name as department_name,
            l.leave_type,
            COUNT(*) as total_applications,
            COUNT(CASE WHEN l.status = 'Approved' THEN 1 END) as approved_count,
            COUNT(CASE WHEN l.status = 'Rejected' THEN 1 END) as rejected_count,
            COUNT(CASE WHEN l.status = 'Pending' THEN 1 END) as pending_count,
            AVG(l.total_days) as avg_leave_days,
            SUM(l.total_days) as total_leave_days
        FROM leaves l
        JOIN employees e ON l.employee_id = e.id
        JOIN departments d ON e.department_id = d.id
        WHERE EXTRACT(YEAR FROM l.start_date) = v_year
          AND (p_department_id IS NULL OR e.department_id = p_department_id)
        GROUP BY d.name, l.leave_type
    )
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'year', v_year,
            'analytics', json_agg(
                json_build_object(
                    'department', department_name,
                    'leaveType', leave_type,
                    'totalApplications', total_applications,
                    'approvedCount', approved_count,
                    'rejectedCount', rejected_count,
                    'pendingCount', pending_count,
                    'averageLeaveDays', ROUND(avg_leave_days, 2),
                    'totalLeaveDays', total_leave_days,
                    'approvalRate', ROUND(
                        (approved_count::DECIMAL / total_applications) * 100, 2
                    )
                )
            )
        )
    ) INTO v_analytics
    FROM leave_analytics;
    
    RETURN v_analytics;
END;
$$ LANGUAGE plpgsql;

-- Success message
SELECT 'Additional stored procedures created successfully!' as status;
