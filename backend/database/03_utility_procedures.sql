-- Additional HRMS Stored Procedures and Utility Functions

-- Function to get employee leave balance
CREATE OR REPLACE FUNCTION sp_get_leave_balance(p_employee_id UUID, p_year INTEGER DEFAULT NULL)
RETURNS JSON AS $$
BEGIN
    IF p_year IS NULL THEN
        p_year := EXTRACT(YEAR FROM CURRENT_DATE);
    END IF;
    
    RETURN (
        SELECT json_build_object(
            'success', true,
            'data', json_agg(
                json_build_object(
                    'leaveType', leave_type,
                    'allocated', allocated,
                    'used', used,
                    'balance', balance,
                    'carryForward', carry_forward,
                    'year', year
                )
            )
        )
        FROM leave_balances
        WHERE employee_id = p_employee_id AND year = p_year
    );
END;
$$ LANGUAGE plpgsql;

-- Function to get employee subordinates
CREATE OR REPLACE FUNCTION sp_get_subordinates(p_manager_id UUID)
RETURNS JSON AS $$
BEGIN
    RETURN (
        SELECT json_build_object(
            'success', true,
            'data', COALESCE(json_agg(
                json_build_object(
                    'id', e.id,
                    'employeeId', e.employee_id,
                    'firstName', e.first_name,
                    'lastName', e.last_name,
                    'email', e.email,
                    'designation', d.title,
                    'department', dept.name,
                    'status', e.status
                )
            ), '[]'::json)
        )
        FROM employees e
        LEFT JOIN designations d ON e.designation_id = d.id
        LEFT JOIN departments dept ON e.department_id = dept.id
        WHERE e.reporting_manager_id = p_manager_id
          AND e.status = 'Active'
    );
END;
$$ LANGUAGE plpgsql;

-- Function to get training programs with enrollments
CREATE OR REPLACE FUNCTION sp_get_training_programs(
    p_employee_id UUID DEFAULT NULL,
    p_status VARCHAR DEFAULT NULL
)
RETURNS JSON AS $$
BEGIN
    RETURN (
        SELECT json_build_object(
            'success', true,
            'data', COALESCE(json_agg(
                json_build_object(
                    'id', tp.id,
                    'title', tp.title,
                    'description', tp.description,
                    'trainerName', tp.trainer_name,
                    'trainingType', tp.training_type,
                    'durationHours', tp.duration_hours,
                    'startDate', tp.start_date,
                    'endDate', tp.end_date,
                    'location', tp.location,
                    'cost', tp.cost,
                    'status', tp.status,
                    'enrollment', CASE 
                        WHEN te.id IS NOT NULL THEN json_build_object(
                            'enrollmentDate', te.enrollment_date,
                            'completionDate', te.completion_date,
                            'status', te.status,
                            'feedback', te.feedback,
                            'rating', te.rating
                        )
                        ELSE NULL
                    END
                )
            ), '[]'::json)
        )
        FROM training_programs tp
        LEFT JOIN training_enrollments te ON tp.id = te.training_program_id 
            AND (p_employee_id IS NULL OR te.employee_id = p_employee_id)
        WHERE (p_status IS NULL OR tp.status = p_status)
        ORDER BY tp.start_date DESC
    );
END;
$$ LANGUAGE plpgsql;

-- Function to enroll employee in training
CREATE OR REPLACE FUNCTION sp_enroll_training(p_employee_id UUID, p_training_id UUID)
RETURNS JSON AS $$
DECLARE
    v_enrollment_id UUID;
    v_max_participants INTEGER;
    v_current_enrollments INTEGER;
BEGIN
    -- Check if training program exists and get max participants
    SELECT max_participants INTO v_max_participants
    FROM training_programs
    WHERE id = p_training_id AND status = 'Open';
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Training program not found or not open for enrollment'
        );
    END IF;
    
    -- Check current enrollments
    SELECT COUNT(*) INTO v_current_enrollments
    FROM training_enrollments
    WHERE training_program_id = p_training_id AND status != 'Cancelled';
    
    IF v_max_participants IS NOT NULL AND v_current_enrollments >= v_max_participants THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Training program is full'
        );
    END IF;
    
    -- Enroll employee
    INSERT INTO training_enrollments (employee_id, training_program_id)
    VALUES (p_employee_id, p_training_id)
    RETURNING id INTO v_enrollment_id;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Employee enrolled successfully',
        'data', json_build_object('enrollmentId', v_enrollment_id)
    );
    
EXCEPTION
    WHEN unique_violation THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Employee already enrolled in this training program'
        );
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error enrolling employee: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to get job applications
CREATE OR REPLACE FUNCTION sp_get_job_applications(
    p_job_posting_id UUID DEFAULT NULL,
    p_status VARCHAR DEFAULT NULL,
    p_page INTEGER DEFAULT 1,
    p_limit INTEGER DEFAULT 10
)
RETURNS JSON AS $$
DECLARE
    v_offset INTEGER;
    v_total_count INTEGER;
    v_applications JSON;
BEGIN
    v_offset := (p_page - 1) * p_limit;
    
    -- Get total count
    SELECT COUNT(*) INTO v_total_count
    FROM job_applications ja
    JOIN job_postings jp ON ja.job_posting_id = jp.id
    WHERE (p_job_posting_id IS NULL OR ja.job_posting_id = p_job_posting_id)
      AND (p_status IS NULL OR ja.status = p_status);
    
    -- Get applications data
    SELECT json_agg(
        json_build_object(
            'id', ja.id,
            'applicantName', ja.applicant_name,
            'email', ja.email,
            'phone', ja.phone,
            'resumeUrl', ja.resume_url,
            'experienceYears', ja.experience_years,
            'currentSalary', ja.current_salary,
            'expectedSalary', ja.expected_salary,
            'noticePeriod', ja.notice_period,
            'applicationDate', ja.application_date,
            'status', ja.status,
            'interviewScheduledDate', ja.interview_scheduled_date,
            'jobPosting', json_build_object(
                'id', jp.id,
                'title', jp.title,
                'department', d.name,
                'location', jp.location
            )
        )
    ) INTO v_applications
    FROM job_applications ja
    JOIN job_postings jp ON ja.job_posting_id = jp.id
    JOIN departments d ON jp.department_id = d.id
    WHERE (p_job_posting_id IS NULL OR ja.job_posting_id = p_job_posting_id)
      AND (p_status IS NULL OR ja.status = p_status)
    ORDER BY ja.application_date DESC
    LIMIT p_limit OFFSET v_offset;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'applications', COALESCE(v_applications, '[]'::json),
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

-- Function to schedule interview
CREATE OR REPLACE FUNCTION sp_schedule_interview(
    p_application_id UUID,
    p_interview_date TIMESTAMP WITH TIME ZONE,
    p_interviewer_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
BEGIN
    UPDATE job_applications SET
        interview_scheduled_date = p_interview_date,
        status = 'Interview Scheduled',
        hr_notes = COALESCE(p_interviewer_notes, hr_notes)
    WHERE id = p_application_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Job application not found'
        );
    END IF;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Interview scheduled successfully'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error scheduling interview: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to start onboarding process
CREATE OR REPLACE FUNCTION sp_start_onboarding(p_employee_id UUID)
RETURNS JSON AS $$
DECLARE
    v_checklist_items TEXT[] := ARRAY[
        'Welcome email sent',
        'Employee handbook provided',
        'IT equipment allocation',
        'System access setup',
        'Bank account details collection',
        'Tax documents submission',
        'Emergency contact information',
        'Offer letter signed',
        'Background verification initiated',
        'Workspace assignment',
        'Team introduction',
        'First day orientation'
    ];
    v_categories TEXT[] := ARRAY[
        'Communication',
        'Documentation',
        'IT Setup',
        'IT Setup',
        'Finance',
        'Finance',
        'HR Process',
        'Documentation',
        'HR Process',
        'Operations',
        'HR Process',
        'HR Process'
    ];
    v_item TEXT;
    v_category TEXT;
    i INTEGER;
BEGIN
    -- Create onboarding checklist items
    FOR i IN 1..array_length(v_checklist_items, 1) LOOP
        v_item := v_checklist_items[i];
        v_category := v_categories[i];
        
        INSERT INTO onboarding_checklist (
            employee_id, checklist_item, category, due_date
        ) VALUES (
            p_employee_id, v_item, v_category, 
            CURRENT_DATE + (CASE 
                WHEN v_category = 'Communication' THEN INTERVAL '1 day'
                WHEN v_category = 'Documentation' THEN INTERVAL '3 days'
                WHEN v_category = 'IT Setup' THEN INTERVAL '2 days'
                WHEN v_category = 'Finance' THEN INTERVAL '5 days'
                WHEN v_category = 'HR Process' THEN INTERVAL '7 days'
                WHEN v_category = 'Operations' THEN INTERVAL '1 day'
                ELSE INTERVAL '3 days'
            END)
        );
    END LOOP;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Onboarding process started successfully',
        'data', json_build_object('checklistItems', array_length(v_checklist_items, 1))
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error starting onboarding process: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to get onboarding status
CREATE OR REPLACE FUNCTION sp_get_onboarding_status(p_employee_id UUID)
RETURNS JSON AS $$
DECLARE
    v_total_items INTEGER;
    v_completed_items INTEGER;
    v_progress DECIMAL(5,2);
    v_checklist JSON;
BEGIN
    -- Get checklist items
    SELECT json_agg(
        json_build_object(
            'id', id,
            'checklistItem', checklist_item,
            'category', category,
            'isCompleted', is_completed,
            'completedDate', completed_date,
            'dueDate', due_date,
            'notes', notes
        )
    ) INTO v_checklist
    FROM onboarding_checklist
    WHERE employee_id = p_employee_id
    ORDER BY due_date, category;
    
    -- Calculate progress
    SELECT COUNT(*), COUNT(CASE WHEN is_completed THEN 1 END)
    INTO v_total_items, v_completed_items
    FROM onboarding_checklist
    WHERE employee_id = p_employee_id;
    
    v_progress := CASE 
        WHEN v_total_items > 0 THEN (v_completed_items::DECIMAL / v_total_items) * 100
        ELSE 0
    END;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'totalItems', v_total_items,
            'completedItems', v_completed_items,
            'progress', v_progress,
            'checklist', COALESCE(v_checklist, '[]'::json)
        )
    );
END;
$$ LANGUAGE plpgsql;

-- Function to complete onboarding item
CREATE OR REPLACE FUNCTION sp_complete_onboarding_item(
    p_checklist_id UUID,
    p_completed_by UUID,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSON AS $$
BEGIN
    UPDATE onboarding_checklist SET
        is_completed = true,
        completed_by = p_completed_by,
        completed_date = CURRENT_DATE,
        notes = COALESCE(p_notes, notes)
    WHERE id = p_checklist_id;
    
    IF NOT FOUND THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Onboarding checklist item not found'
        );
    END IF;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Onboarding item completed successfully'
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error completing onboarding item: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to initiate exit process
CREATE OR REPLACE FUNCTION sp_initiate_exit_process(
    p_employee_id UUID,
    p_resignation_date DATE,
    p_last_working_date DATE,
    p_reason TEXT
)
RETURNS JSON AS $$
DECLARE
    v_exit_id UUID;
    v_clearance_checklist JSONB;
BEGIN
    -- Create default clearance checklist
    v_clearance_checklist := jsonb_build_object(
        'IT', jsonb_build_object('status', 'Pending', 'items', jsonb_build_array(
            'Laptop return', 'ID card return', 'System access revocation'
        )),
        'Finance', jsonb_build_object('status', 'Pending', 'items', jsonb_build_array(
            'Final settlement calculation', 'Expense reimbursements', 'Loan clearances'
        )),
        'HR', jsonb_build_object('status', 'Pending', 'items', jsonb_build_array(
            'Exit interview', 'Document handover', 'Knowledge transfer'
        ))
    );
    
    -- Insert exit process record
    INSERT INTO exit_process (
        employee_id, resignation_date, last_working_date,
        reason_for_leaving, clearance_status
    ) VALUES (
        p_employee_id, p_resignation_date, p_last_working_date,
        p_reason, v_clearance_checklist
    ) RETURNING id INTO v_exit_id;
    
    -- Update employee status
    UPDATE employees SET status = 'On Leave' WHERE id = p_employee_id;
    
    RETURN json_build_object(
        'success', true,
        'message', 'Exit process initiated successfully',
        'data', json_build_object('exitProcessId', v_exit_id)
    );
    
EXCEPTION
    WHEN OTHERS THEN
        RETURN json_build_object(
            'success', false,
            'message', 'Error initiating exit process: ' || SQLERRM
        );
END;
$$ LANGUAGE plpgsql;

-- Function to get performance reviews
CREATE OR REPLACE FUNCTION sp_get_performance_reviews(
    p_employee_id UUID DEFAULT NULL,
    p_reviewer_id UUID DEFAULT NULL,
    p_status VARCHAR DEFAULT NULL
)
RETURNS JSON AS $$
BEGIN
    RETURN (
        SELECT json_build_object(
            'success', true,
            'data', COALESCE(json_agg(
                json_build_object(
                    'id', pr.id,
                    'reviewPeriodStart', pr.review_period_start,
                    'reviewPeriodEnd', pr.review_period_end,
                    'overallRating', pr.overall_rating,
                    'status', pr.status,
                    'submittedDate', pr.submitted_date,
                    'completedDate', pr.completed_date,
                    'employee', json_build_object(
                        'id', e.id,
                        'employeeId', e.employee_id,
                        'firstName', e.first_name,
                        'lastName', e.last_name
                    ),
                    'reviewer', json_build_object(
                        'id', r.id,
                        'firstName', r.first_name,
                        'lastName', r.last_name
                    )
                )
            ), '[]'::json)
        )
        FROM performance_reviews pr
        JOIN employees e ON pr.employee_id = e.id
        JOIN employees r ON pr.reviewer_id = r.id
        WHERE (p_employee_id IS NULL OR pr.employee_id = p_employee_id)
          AND (p_reviewer_id IS NULL OR pr.reviewer_id = p_reviewer_id)
          AND (p_status IS NULL OR pr.status = p_status)
        ORDER BY pr.review_period_end DESC
    );
END;
$$ LANGUAGE plpgsql;

-- Function to get attendance summary
CREATE OR REPLACE FUNCTION sp_get_attendance_summary(
    p_employee_id UUID,
    p_month INTEGER DEFAULT NULL,
    p_year INTEGER DEFAULT NULL
)
RETURNS JSON AS $$
DECLARE
    v_month INTEGER;
    v_year INTEGER;
    v_working_days INTEGER;
    v_present_days INTEGER;
    v_absent_days INTEGER;
    v_late_days INTEGER;
    v_total_hours DECIMAL(6,2);
    v_overtime_hours DECIMAL(6,2);
BEGIN
    v_month := COALESCE(p_month, EXTRACT(MONTH FROM CURRENT_DATE));
    v_year := COALESCE(p_year, EXTRACT(YEAR FROM CURRENT_DATE));
    
    -- Calculate working days in month (excluding weekends)
    SELECT COUNT(*)::INTEGER INTO v_working_days
    FROM generate_series(
        DATE(v_year || '-' || v_month || '-01'),
        (DATE(v_year || '-' || v_month || '-01') + INTERVAL '1 month - 1 day')::DATE,
        '1 day'::interval
    ) AS day
    WHERE EXTRACT(DOW FROM day) NOT IN (0, 6);
    
    -- Get attendance statistics
    SELECT 
        COUNT(CASE WHEN status = 'Present' THEN 1 END)::INTEGER,
        COUNT(CASE WHEN status = 'Absent' THEN 1 END)::INTEGER,
        COUNT(CASE WHEN status = 'Late' THEN 1 END)::INTEGER,
        COALESCE(SUM(total_hours), 0),
        COALESCE(SUM(overtime_hours), 0)
    INTO v_present_days, v_absent_days, v_late_days, v_total_hours, v_overtime_hours
    FROM attendance
    WHERE employee_id = p_employee_id
      AND EXTRACT(MONTH FROM date) = v_month
      AND EXTRACT(YEAR FROM date) = v_year;
    
    RETURN json_build_object(
        'success', true,
        'data', json_build_object(
            'month', v_month,
            'year', v_year,
            'workingDays', v_working_days,
            'presentDays', v_present_days,
            'absentDays', v_absent_days,
            'lateDays', v_late_days,
            'totalHours', v_total_hours,
            'overtimeHours', v_overtime_hours,
            'attendancePercentage', CASE 
                WHEN v_working_days > 0 THEN ROUND((v_present_days::DECIMAL / v_working_days) * 100, 2)
                ELSE 0
            END
        )
    );
END;
$$ LANGUAGE plpgsql;
