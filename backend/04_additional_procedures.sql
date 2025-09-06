-- =========================================
-- Additional Stored Procedures for HRMS
-- =========================================

-- Performance Management Procedures
-- =========================================

-- Get performance reviews
CREATE OR REPLACE FUNCTION sp_get_performance_reviews(
    p_employee_id INTEGER DEFAULT NULL,
    p_review_period VARCHAR DEFAULT NULL,
    p_status performance_status DEFAULT NULL,
    p_page INTEGER DEFAULT 1,
    p_limit INTEGER DEFAULT 10
)
RETURNS JSON AS $$
DECLARE
    v_offset INTEGER;
    v_total INTEGER;
    v_result JSON;
BEGIN
    v_offset := (p_page - 1) * p_limit;
    
    -- Get total count
    SELECT COUNT(*) INTO v_total
    FROM performance_reviews pr
    WHERE (p_employee_id IS NULL OR pr.employee_id = p_employee_id)
      AND (p_review_period IS NULL OR pr.review_period = p_review_period)
      AND (p_status IS NULL OR pr.status = p_status);
    
    -- Get data with pagination
    SELECT json_build_object(
        'success', true,
        'data', json_agg(
            json_build_object(
                'id', pr.id,
                'employee_id', pr.employee_id,
                'employee_name', e.first_name || ' ' || e.last_name,
                'reviewer_id', pr.reviewer_id,
                'reviewer_name', r.first_name || ' ' || r.last_name,
                'review_period', pr.review_period,
                'review_type', pr.review_type,
                'goals', pr.goals,
                'achievements', pr.achievements,
                'areas_for_improvement', pr.areas_for_improvement,
                'overall_rating', pr.overall_rating,
                'comments', pr.comments,
                'status', pr.status,
                'created_at', pr.created_at,
                'updated_at', pr.updated_at
            )
        ),
        'pagination', json_build_object(
            'total', v_total,
            'page', p_page,
            'limit', p_limit,
            'totalPages', CEIL(v_total::DECIMAL / p_limit)
        )
    ) INTO v_result
    FROM performance_reviews pr
    JOIN employees e ON pr.employee_id = e.id
    JOIN employees r ON pr.reviewer_id = r.id
    WHERE (p_employee_id IS NULL OR pr.employee_id = p_employee_id)
      AND (p_review_period IS NULL OR pr.review_period = p_review_period)
      AND (p_status IS NULL OR pr.status = p_status)
    ORDER BY pr.created_at DESC
    LIMIT p_limit OFFSET v_offset;
    
    RETURN COALESCE(v_result, '{"success": true, "data": [], "pagination": {"total": 0, "page": 1, "limit": 10, "totalPages": 0}}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Create performance review
CREATE OR REPLACE FUNCTION sp_create_performance_review(
    p_employee_id INTEGER,
    p_reviewer_id INTEGER,
    p_review_period VARCHAR,
    p_review_type review_type,
    p_goals JSONB DEFAULT NULL,
    p_achievements JSONB DEFAULT NULL,
    p_areas_for_improvement JSONB DEFAULT NULL,
    p_overall_rating INTEGER DEFAULT NULL,
    p_comments TEXT DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_review_id INTEGER;
    v_result JSON;
BEGIN
    -- Check if employee exists
    IF NOT EXISTS (SELECT 1 FROM employees WHERE id = p_employee_id) THEN
        RETURN json_build_object('success', false, 'message', 'Employee not found');
    END IF;
    
    -- Check if reviewer exists
    IF NOT EXISTS (SELECT 1 FROM employees WHERE id = p_reviewer_id) THEN
        RETURN json_build_object('success', false, 'message', 'Reviewer not found');
    END IF;
    
    -- Check for duplicate review
    IF EXISTS (
        SELECT 1 FROM performance_reviews 
        WHERE employee_id = p_employee_id 
          AND review_period = p_review_period 
          AND review_type = p_review_type
    ) THEN
        RETURN json_build_object('success', false, 'message', 'Performance review already exists for this period');
    END IF;
    
    -- Insert new performance review
    INSERT INTO performance_reviews (
        employee_id, reviewer_id, review_period, review_type,
        goals, achievements, areas_for_improvement, overall_rating, comments
    ) VALUES (
        p_employee_id, p_reviewer_id, p_review_period, p_review_type,
        p_goals, p_achievements, p_areas_for_improvement, p_overall_rating, p_comments
    ) RETURNING id INTO v_review_id;
    
    -- Return the created review
    SELECT json_build_object(
        'success', true,
        'message', 'Performance review created successfully',
        'data', json_build_object(
            'id', pr.id,
            'employee_id', pr.employee_id,
            'reviewer_id', pr.reviewer_id,
            'review_period', pr.review_period,
            'review_type', pr.review_type,
            'status', pr.status,
            'created_at', pr.created_at
        )
    ) INTO v_result
    FROM performance_reviews pr
    WHERE pr.id = v_review_id;
    
    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Update performance review
CREATE OR REPLACE FUNCTION sp_update_performance_review(
    p_id INTEGER,
    p_goals JSONB DEFAULT NULL,
    p_achievements JSONB DEFAULT NULL,
    p_areas_for_improvement JSONB DEFAULT NULL,
    p_overall_rating INTEGER DEFAULT NULL,
    p_comments TEXT DEFAULT NULL,
    p_status performance_status DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    -- Check if review exists
    IF NOT EXISTS (SELECT 1 FROM performance_reviews WHERE id = p_id) THEN
        RETURN json_build_object('success', false, 'message', 'Performance review not found');
    END IF;
    
    -- Update the review
    UPDATE performance_reviews 
    SET 
        goals = COALESCE(p_goals, goals),
        achievements = COALESCE(p_achievements, achievements),
        areas_for_improvement = COALESCE(p_areas_for_improvement, areas_for_improvement),
        overall_rating = COALESCE(p_overall_rating, overall_rating),
        comments = COALESCE(p_comments, comments),
        status = COALESCE(p_status, status),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_id;
    
    -- Return updated review
    SELECT json_build_object(
        'success', true,
        'message', 'Performance review updated successfully',
        'data', json_build_object(
            'id', pr.id,
            'employee_id', pr.employee_id,
            'reviewer_id', pr.reviewer_id,
            'review_period', pr.review_period,
            'review_type', pr.review_type,
            'overall_rating', pr.overall_rating,
            'status', pr.status,
            'updated_at', pr.updated_at
        )
    ) INTO v_result
    FROM performance_reviews pr
    WHERE pr.id = p_id;
    
    RETURN v_result;
END;
$$ LANGUAGE plpgsql;

-- Get performance review by ID
CREATE OR REPLACE FUNCTION sp_get_performance_review_by_id(p_id INTEGER)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'id', pr.id,
            'employee_id', pr.employee_id,
            'employee_name', e.first_name || ' ' || e.last_name,
            'employee_email', e.email,
            'reviewer_id', pr.reviewer_id,
            'reviewer_name', r.first_name || ' ' || r.last_name,
            'review_period', pr.review_period,
            'review_type', pr.review_type,
            'goals', pr.goals,
            'achievements', pr.achievements,
            'areas_for_improvement', pr.areas_for_improvement,
            'overall_rating', pr.overall_rating,
            'comments', pr.comments,
            'status', pr.status,
            'created_at', pr.created_at,
            'updated_at', pr.updated_at
        )
    ) INTO v_result
    FROM performance_reviews pr
    JOIN employees e ON pr.employee_id = e.id
    JOIN employees r ON pr.reviewer_id = r.id
    WHERE pr.id = p_id;
    
    RETURN COALESCE(v_result, '{"success": false, "message": "Performance review not found"}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Delete performance review
CREATE OR REPLACE FUNCTION sp_delete_performance_review(p_id INTEGER)
RETURNS JSON AS $$
BEGIN
    -- Check if review exists
    IF NOT EXISTS (SELECT 1 FROM performance_reviews WHERE id = p_id) THEN
        RETURN json_build_object('success', false, 'message', 'Performance review not found');
    END IF;
    
    -- Delete the review
    DELETE FROM performance_reviews WHERE id = p_id;
    
    RETURN json_build_object('success', true, 'message', 'Performance review deleted successfully');
END;
$$ LANGUAGE plpgsql;

-- Get employee performance summary
CREATE OR REPLACE FUNCTION sp_get_employee_performance_summary(p_employee_id INTEGER)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'employee', json_build_object(
                'id', e.id,
                'name', e.first_name || ' ' || e.last_name,
                'email', e.email,
                'department', d.name,
                'designation', des.title
            ),
            'summary', json_build_object(
                'totalReviews', COUNT(pr.id),
                'averageRating', ROUND(AVG(pr.overall_rating), 2),
                'lastReviewDate', MAX(pr.created_at),
                'completedReviews', COUNT(CASE WHEN pr.status = 'Completed' THEN 1 END),
                'pendingReviews', COUNT(CASE WHEN pr.status IN ('Draft', 'In Progress') THEN 1 END)
            ),
            'recentReviews', (
                SELECT json_agg(
                    json_build_object(
                        'id', pr2.id,
                        'review_period', pr2.review_period,
                        'review_type', pr2.review_type,
                        'overall_rating', pr2.overall_rating,
                        'status', pr2.status,
                        'reviewer_name', r2.first_name || ' ' || r2.last_name,
                        'created_at', pr2.created_at
                    ) ORDER BY pr2.created_at DESC
                )
                FROM performance_reviews pr2
                JOIN employees r2 ON pr2.reviewer_id = r2.id
                WHERE pr2.employee_id = p_employee_id
                LIMIT 5
            ),
            'ratingTrends', (
                SELECT json_agg(
                    json_build_object(
                        'period', pr3.review_period,
                        'rating', pr3.overall_rating
                    ) ORDER BY pr3.created_at
                )
                FROM performance_reviews pr3
                WHERE pr3.employee_id = p_employee_id 
                  AND pr3.overall_rating IS NOT NULL
            )
        )
    ) INTO v_result
    FROM employees e
    JOIN departments d ON e.department_id = d.id
    JOIN designations des ON e.designation_id = des.id
    LEFT JOIN performance_reviews pr ON e.id = pr.employee_id
    WHERE e.id = p_employee_id
    GROUP BY e.id, e.first_name, e.last_name, e.email, d.name, des.title;
    
    RETURN COALESCE(v_result, '{"success": false, "message": "Employee not found"}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Get performance analytics
CREATE OR REPLACE FUNCTION sp_get_performance_analytics(
    p_department_id INTEGER DEFAULT NULL,
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'overview', json_build_object(
                'totalReviews', COUNT(pr.id),
                'averageRating', ROUND(AVG(pr.overall_rating), 2),
                'completedReviews', COUNT(CASE WHEN pr.status = 'Completed' THEN 1 END),
                'pendingReviews', COUNT(CASE WHEN pr.status IN ('Draft', 'In Progress') THEN 1 END)
            ),
            'ratingDistribution', (
                SELECT json_agg(
                    json_build_object(
                        'rating', rating,
                        'count', count
                    )
                )
                FROM (
                    SELECT pr2.overall_rating as rating, COUNT(*) as count
                    FROM performance_reviews pr2
                    JOIN employees e2 ON pr2.employee_id = e2.id
                    WHERE pr2.overall_rating IS NOT NULL
                      AND (p_department_id IS NULL OR e2.department_id = p_department_id)
                      AND (p_start_date IS NULL OR pr2.created_at::date >= p_start_date)
                      AND (p_end_date IS NULL OR pr2.created_at::date <= p_end_date)
                    GROUP BY pr2.overall_rating
                    ORDER BY pr2.overall_rating
                ) rating_data
            ),
            'departmentStats', (
                SELECT json_agg(
                    json_build_object(
                        'department', dept_name,
                        'totalReviews', total_reviews,
                        'averageRating', average_rating,
                        'completedReviews', completed_reviews
                    )
                )
                FROM (
                    SELECT 
                        d3.name as dept_name,
                        COUNT(pr3.id) as total_reviews,
                        ROUND(AVG(pr3.overall_rating), 2) as average_rating,
                        COUNT(CASE WHEN pr3.status = 'Completed' THEN 1 END) as completed_reviews
                    FROM departments d3
                    LEFT JOIN employees e3 ON d3.id = e3.department_id
                    LEFT JOIN performance_reviews pr3 ON e3.id = pr3.employee_id
                    WHERE (p_department_id IS NULL OR d3.id = p_department_id)
                      AND (p_start_date IS NULL OR pr3.created_at IS NULL OR pr3.created_at::date >= p_start_date)
                      AND (p_end_date IS NULL OR pr3.created_at IS NULL OR pr3.created_at::date <= p_end_date)
                    GROUP BY d3.id, d3.name
                    HAVING COUNT(pr3.id) > 0
                    ORDER BY average_rating DESC NULLS LAST
                ) dept_data
            )
        )
    ) INTO v_result
    FROM performance_reviews pr
    JOIN employees e ON pr.employee_id = e.id
    WHERE (p_department_id IS NULL OR e.department_id = p_department_id)
      AND (p_start_date IS NULL OR pr.created_at::date >= p_start_date)
      AND (p_end_date IS NULL OR pr.created_at::date <= p_end_date);
    
    RETURN COALESCE(v_result, '{"success": true, "data": {"overview": {"totalReviews": 0, "averageRating": 0, "completedReviews": 0, "pendingReviews": 0}, "ratingDistribution": [], "departmentStats": []}}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Payroll Management Procedures
-- =========================================

-- Get payroll records
CREATE OR REPLACE FUNCTION sp_get_payroll_records(
    p_employee_id INTEGER DEFAULT NULL,
    p_month INTEGER DEFAULT NULL,
    p_year INTEGER DEFAULT NULL,
    p_department_id INTEGER DEFAULT NULL,
    p_page INTEGER DEFAULT 1,
    p_limit INTEGER DEFAULT 10
)
RETURNS JSON AS $$
DECLARE
    v_offset INTEGER;
    v_total INTEGER;
    v_result JSON;
BEGIN
    v_offset := (p_page - 1) * p_limit;
    
    -- Get total count
    SELECT COUNT(*) INTO v_total
    FROM payroll pr
    JOIN employees e ON pr.employee_id = e.id
    WHERE (p_employee_id IS NULL OR pr.employee_id = p_employee_id)
      AND (p_month IS NULL OR pr.month = p_month)
      AND (p_year IS NULL OR pr.year = p_year)
      AND (p_department_id IS NULL OR e.department_id = p_department_id);
    
    -- Get data with pagination
    SELECT json_build_object(
        'success', true,
        'data', json_agg(
            json_build_object(
                'id', pr.id,
                'employee_id', pr.employee_id,
                'employee_name', e.first_name || ' ' || e.last_name,
                'employee_code', e.employee_code,
                'department', d.name,
                'month', pr.month,
                'year', pr.year,
                'basic_salary', pr.basic_salary,
                'overtime_hours', pr.overtime_hours,
                'overtime_pay', pr.overtime_pay,
                'bonus', pr.bonus,
                'deductions', pr.deductions,
                'gross_salary', pr.gross_salary,
                'net_salary', pr.net_salary,
                'status', pr.status,
                'processed_date', pr.processed_date,
                'created_at', pr.created_at,
                'updated_at', pr.updated_at
            )
        ),
        'pagination', json_build_object(
            'total', v_total,
            'page', p_page,
            'limit', p_limit,
            'totalPages', CEIL(v_total::DECIMAL / p_limit)
        )
    ) INTO v_result
    FROM payroll pr
    JOIN employees e ON pr.employee_id = e.id
    JOIN departments d ON e.department_id = d.id
    WHERE (p_employee_id IS NULL OR pr.employee_id = p_employee_id)
      AND (p_month IS NULL OR pr.month = p_month)
      AND (p_year IS NULL OR pr.year = p_year)
      AND (p_department_id IS NULL OR e.department_id = p_department_id)
    ORDER BY pr.year DESC, pr.month DESC, e.first_name, e.last_name
    LIMIT p_limit OFFSET v_offset;
    
    RETURN COALESCE(v_result, '{"success": true, "data": [], "pagination": {"total": 0, "page": 1, "limit": 10, "totalPages": 0}}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Get payroll record by ID
CREATE OR REPLACE FUNCTION sp_get_payroll_record_by_id(p_id INTEGER)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'id', pr.id,
            'employee_id', pr.employee_id,
            'employee_name', e.first_name || ' ' || e.last_name,
            'employee_code', e.employee_code,
            'employee_email', e.email,
            'department', d.name,
            'designation', des.title,
            'month', pr.month,
            'year', pr.year,
            'basic_salary', pr.basic_salary,
            'overtime_hours', pr.overtime_hours,
            'overtime_pay', pr.overtime_pay,
            'bonus', pr.bonus,
            'deductions', pr.deductions,
            'gross_salary', pr.gross_salary,
            'net_salary', pr.net_salary,
            'status', pr.status,
            'processed_date', pr.processed_date,
            'created_at', pr.created_at,
            'updated_at', pr.updated_at
        )
    ) INTO v_result
    FROM payroll pr
    JOIN employees e ON pr.employee_id = e.id
    JOIN departments d ON e.department_id = d.id
    JOIN designations des ON e.designation_id = des.id
    WHERE pr.id = p_id;
    
    RETURN COALESCE(v_result, '{"success": false, "message": "Payroll record not found"}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Update payroll record
CREATE OR REPLACE FUNCTION sp_update_payroll_record(
    p_id INTEGER,
    p_overtime_hours DECIMAL DEFAULT NULL,
    p_bonus DECIMAL DEFAULT NULL,
    p_deductions JSONB DEFAULT NULL,
    p_status payroll_status DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_overtime_pay DECIMAL;
    v_gross_salary DECIMAL;
    v_net_salary DECIMAL;
    v_basic_salary DECIMAL;
    v_hourly_rate DECIMAL;
    v_total_deductions DECIMAL := 0;
    v_result JSON;
BEGIN
    -- Check if record exists
    IF NOT EXISTS (SELECT 1 FROM payroll WHERE id = p_id) THEN
        RETURN json_build_object('success', false, 'message', 'Payroll record not found');
    END IF;
    
    -- Get current basic salary
    SELECT basic_salary INTO v_basic_salary FROM payroll WHERE id = p_id;
    
    -- Calculate overtime pay if overtime hours provided
    IF p_overtime_hours IS NOT NULL THEN
        v_hourly_rate := v_basic_salary / (30 * 8); -- Assuming 30 days, 8 hours per day
        v_overtime_pay := p_overtime_hours * v_hourly_rate * 1.5; -- 1.5x for overtime
    END IF;
    
    -- Calculate total deductions
    IF p_deductions IS NOT NULL THEN
        SELECT COALESCE(SUM((value->>'amount')::DECIMAL), 0) 
        INTO v_total_deductions
        FROM jsonb_array_elements(p_deductions) AS value;
    END IF;
    
    -- Update the record
    UPDATE payroll 
    SET 
        overtime_hours = COALESCE(p_overtime_hours, overtime_hours),
        overtime_pay = COALESCE(v_overtime_pay, overtime_pay),
        bonus = COALESCE(p_bonus, bonus),
        deductions = COALESCE(p_deductions, deductions),
        gross_salary = basic_salary + COALESCE(v_overtime_pay, overtime_pay) + COALESCE(p_bonus, bonus),
        net_salary = basic_salary + COALESCE(v_overtime_pay, overtime_pay) + COALESCE(p_bonus, bonus) - 
                    CASE 
                        WHEN p_deductions IS NOT NULL THEN v_total_deductions
                        ELSE (
                            SELECT COALESCE(SUM((value->>'amount')::DECIMAL), 0) 
                            FROM jsonb_array_elements(deductions) AS value
                        )
                    END,
        status = COALESCE(p_status, status),
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_id;
    
    -- Return updated record
    RETURN sp_get_payroll_record_by_id(p_id);
END;
$$ LANGUAGE plpgsql;

-- Process payroll (approve/finalize)
CREATE OR REPLACE FUNCTION sp_process_payroll(p_id INTEGER, p_status payroll_status)
RETURNS JSON AS $$
BEGIN
    -- Check if record exists
    IF NOT EXISTS (SELECT 1 FROM payroll WHERE id = p_id) THEN
        RETURN json_build_object('success', false, 'message', 'Payroll record not found');
    END IF;
    
    -- Update status and processed date
    UPDATE payroll 
    SET 
        status = p_status,
        processed_date = CASE WHEN p_status = 'Paid' THEN CURRENT_TIMESTAMP ELSE processed_date END,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_id;
    
    RETURN json_build_object(
        'success', true, 
        'message', 'Payroll processed successfully',
        'data', json_build_object('id', p_id, 'status', p_status)
    );
END;
$$ LANGUAGE plpgsql;

-- Delete payroll record
CREATE OR REPLACE FUNCTION sp_delete_payroll_record(p_id INTEGER)
RETURNS JSON AS $$
BEGIN
    -- Check if record exists
    IF NOT EXISTS (SELECT 1 FROM payroll WHERE id = p_id) THEN
        RETURN json_build_object('success', false, 'message', 'Payroll record not found');
    END IF;
    
    -- Check if record is already processed/paid
    IF EXISTS (SELECT 1 FROM payroll WHERE id = p_id AND status IN ('Approved', 'Paid')) THEN
        RETURN json_build_object('success', false, 'message', 'Cannot delete processed payroll record');
    END IF;
    
    -- Delete the record
    DELETE FROM payroll WHERE id = p_id;
    
    RETURN json_build_object('success', true, 'message', 'Payroll record deleted successfully');
END;
$$ LANGUAGE plpgsql;

-- Get payroll summary
CREATE OR REPLACE FUNCTION sp_get_payroll_summary(
    p_month INTEGER,
    p_year INTEGER,
    p_department_id INTEGER DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'period', json_build_object(
                'month', p_month,
                'year', p_year,
                'monthName', TO_CHAR(DATE(p_year || '-' || p_month || '-01'), 'Month YYYY')
            ),
            'summary', json_build_object(
                'totalEmployees', COUNT(pr.id),
                'totalGrossPay', COALESCE(SUM(pr.gross_salary), 0),
                'totalNetPay', COALESCE(SUM(pr.net_salary), 0),
                'totalDeductions', COALESCE(SUM(
                    (SELECT COALESCE(SUM((value->>'amount')::DECIMAL), 0) 
                     FROM jsonb_array_elements(pr.deductions) AS value)
                ), 0),
                'totalBonus', COALESCE(SUM(pr.bonus), 0),
                'totalOvertimePay', COALESCE(SUM(pr.overtime_pay), 0),
                'averageSalary', ROUND(COALESCE(AVG(pr.net_salary), 0), 2)
            ),
            'statusBreakdown', (
                SELECT json_agg(
                    json_build_object(
                        'status', status,
                        'count', count
                    )
                )
                FROM (
                    SELECT pr2.status, COUNT(*) as count
                    FROM payroll pr2
                    JOIN employees e2 ON pr2.employee_id = e2.id
                    WHERE pr2.month = p_month 
                      AND pr2.year = p_year
                      AND (p_department_id IS NULL OR e2.department_id = p_department_id)
                    GROUP BY pr2.status
                ) status_data
            ),
            'departmentBreakdown', (
                SELECT json_agg(
                    json_build_object(
                        'department', dept_name,
                        'employeeCount', employee_count,
                        'totalGrossPay', total_gross,
                        'totalNetPay', total_net,
                        'averageSalary', avg_salary
                    )
                )
                FROM (
                    SELECT 
                        d3.name as dept_name,
                        COUNT(pr3.id) as employee_count,
                        COALESCE(SUM(pr3.gross_salary), 0) as total_gross,
                        COALESCE(SUM(pr3.net_salary), 0) as total_net,
                        ROUND(COALESCE(AVG(pr3.net_salary), 0), 2) as avg_salary
                    FROM departments d3
                    JOIN employees e3 ON d3.id = e3.department_id
                    JOIN payroll pr3 ON e3.id = pr3.employee_id
                    WHERE pr3.month = p_month 
                      AND pr3.year = p_year
                      AND (p_department_id IS NULL OR d3.id = p_department_id)
                    GROUP BY d3.id, d3.name
                    ORDER BY total_net DESC
                ) dept_data
            )
        )
    ) INTO v_result
    FROM payroll pr
    JOIN employees e ON pr.employee_id = e.id
    WHERE pr.month = p_month 
      AND pr.year = p_year
      AND (p_department_id IS NULL OR e.department_id = p_department_id);
    
    RETURN COALESCE(v_result, '{"success": true, "data": {"summary": {"totalEmployees": 0, "totalGrossPay": 0, "totalNetPay": 0}}}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Get employee payslip
CREATE OR REPLACE FUNCTION sp_get_employee_payslip(
    p_employee_id INTEGER,
    p_month INTEGER,
    p_year INTEGER
)
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'payslip', json_build_object(
                'id', pr.id,
                'employee', json_build_object(
                    'id', e.id,
                    'name', e.first_name || ' ' || e.last_name,
                    'employee_code', e.employee_code,
                    'email', e.email,
                    'phone', e.phone,
                    'department', d.name,
                    'designation', des.title,
                    'joining_date', e.joining_date
                ),
                'period', json_build_object(
                    'month', pr.month,
                    'year', pr.year,
                    'monthName', TO_CHAR(DATE(pr.year || '-' || pr.month || '-01'), 'Month YYYY')
                ),
                'earnings', json_build_object(
                    'basicSalary', pr.basic_salary,
                    'overtimeHours', pr.overtime_hours,
                    'overtimePay', pr.overtime_pay,
                    'bonus', pr.bonus,
                    'grossSalary', pr.gross_salary
                ),
                'deductions', pr.deductions,
                'totalDeductions', (
                    SELECT COALESCE(SUM((value->>'amount')::DECIMAL), 0) 
                    FROM jsonb_array_elements(pr.deductions) AS value
                ),
                'netSalary', pr.net_salary,
                'status', pr.status,
                'processedDate', pr.processed_date,
                'generatedAt', CURRENT_TIMESTAMP
            )
        )
    ) INTO v_result
    FROM payroll pr
    JOIN employees e ON pr.employee_id = e.id
    JOIN departments d ON e.department_id = d.id
    JOIN designations des ON e.designation_id = des.id
    WHERE pr.employee_id = p_employee_id 
      AND pr.month = p_month 
      AND pr.year = p_year;
    
    RETURN COALESCE(v_result, '{"success": false, "message": "Payslip not found"}'::JSON);
END;
$$ LANGUAGE plpgsql;

-- Dashboard Statistics Procedure
-- =========================================

CREATE OR REPLACE FUNCTION sp_get_dashboard_stats()
RETURNS JSON AS $$
DECLARE
    v_result JSON;
BEGIN
    SELECT json_build_object(
        'success', true,
        'data', json_build_object(
            'employees', json_build_object(
                'total', (SELECT COUNT(*) FROM employees WHERE status = 'Active'),
                'newThisMonth', (
                    SELECT COUNT(*) FROM employees 
                    WHERE status = 'Active' 
                      AND EXTRACT(MONTH FROM joining_date) = EXTRACT(MONTH FROM CURRENT_DATE)
                      AND EXTRACT(YEAR FROM joining_date) = EXTRACT(YEAR FROM CURRENT_DATE)
                ),
                'onProbation', (
                    SELECT COUNT(*) FROM employees 
                    WHERE status = 'Active' 
                      AND probation_end_date > CURRENT_DATE
                )
            ),
            'attendance', json_build_object(
                'todayPresent', (
                    SELECT COUNT(*) FROM attendance 
                    WHERE date = CURRENT_DATE AND status = 'Present'
                ),
                'todayAbsent', (
                    SELECT COUNT(*) FROM attendance 
                    WHERE date = CURRENT_DATE AND status = 'Absent'
                ),
                'todayLate', (
                    SELECT COUNT(*) FROM attendance 
                    WHERE date = CURRENT_DATE AND status = 'Late'
                ),
                'attendanceRate', (
                    SELECT CASE 
                        WHEN COUNT(*) > 0 THEN 
                            ROUND((COUNT(CASE WHEN status = 'Present' THEN 1 END)::DECIMAL / COUNT(*)) * 100, 2)
                        ELSE 0 
                    END
                    FROM attendance 
                    WHERE date = CURRENT_DATE
                )
            ),
            'leaves', json_build_object(
                'pendingApprovals', (SELECT COUNT(*) FROM leaves WHERE status = 'Pending'),
                'approvedThisMonth', (
                    SELECT COUNT(*) FROM leaves 
                    WHERE status = 'Approved' 
                      AND EXTRACT(MONTH FROM start_date) = EXTRACT(MONTH FROM CURRENT_DATE)
                      AND EXTRACT(YEAR FROM start_date) = EXTRACT(YEAR FROM CURRENT_DATE)
                ),
                'employeesOnLeave', (
                    SELECT COUNT(DISTINCT employee_id) FROM leaves 
                    WHERE status = 'Approved' 
                      AND CURRENT_DATE BETWEEN start_date AND end_date
                )
            ),
            'performance', json_build_object(
                'reviewsDue', (
                    SELECT COUNT(DISTINCT e.id) FROM employees e
                    LEFT JOIN performance_reviews pr ON e.id = pr.employee_id 
                      AND pr.review_period = EXTRACT(YEAR FROM CURRENT_DATE)::TEXT
                      AND pr.review_type = 'Annual'
                    WHERE e.status = 'Active' AND pr.id IS NULL
                ),
                'completedReviews', (
                    SELECT COUNT(*) FROM performance_reviews 
                    WHERE status = 'Completed' 
                      AND EXTRACT(YEAR FROM created_at) = EXTRACT(YEAR FROM CURRENT_DATE)
                ),
                'averageRating', (
                    SELECT ROUND(AVG(overall_rating), 2) FROM performance_reviews 
                    WHERE overall_rating IS NOT NULL 
                      AND EXTRACT(YEAR FROM created_at) = EXTRACT(YEAR FROM CURRENT_DATE)
                )
            ),
            'recruitment', json_build_object(
                'activePostings', (SELECT COUNT(*) FROM job_postings WHERE status = 'Active'),
                'applications', (
                    SELECT COUNT(*) FROM job_applications 
                    WHERE EXTRACT(MONTH FROM application_date) = EXTRACT(MONTH FROM CURRENT_DATE)
                      AND EXTRACT(YEAR FROM application_date) = EXTRACT(YEAR FROM CURRENT_DATE)
                ),
                'interviewsScheduled', (
                    SELECT COUNT(*) FROM job_applications 
                    WHERE status = 'Interview Scheduled'
                      AND EXTRACT(MONTH FROM application_date) = EXTRACT(MONTH FROM CURRENT_DATE)
                      AND EXTRACT(YEAR FROM application_date) = EXTRACT(YEAR FROM CURRENT_DATE)
                )
            )
        )
    ) INTO v_result;
    
    RETURN v_result;
END;
$$ LANGUAGE plpgsql;
