const express = require('express');
const { dbUtils } = require('../config/database');
const { basicAuthMiddleware } = require('../middleware/auth');

const router = express.Router();

// Apply basic auth to all dashboard routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Dashboard
 *   description: Dashboard and analytics endpoints
 */

/**
 * @swagger
 * /dashboard/stats:
 *   get:
 *     summary: Get dashboard statistics
 *     tags: [Dashboard]
 *     responses:
 *       200:
 *         description: Dashboard statistics
 */
router.get('/stats', async (req, res) => {
  try {
    const result = await dbUtils.callProcedure('sp_get_dashboard_stats');
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching dashboard statistics'
      });
    }
  } catch (error) {
    console.error('Error in dashboard stats:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching dashboard statistics',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /dashboard/attendance-summary:
 *   get:
 *     summary: Get attendance summary
 *     tags: [Dashboard]
 *     responses:
 *       200:
 *         description: Attendance summary
 */
router.get('/attendance-summary', async (req, res) => {
  try {
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'todayAttendance', today_stats.data,
          'weeklyTrends', weekly_trends.data,
          'departmentWise', dept_stats.data
        )
      ) as result
      FROM (
        SELECT json_build_object(
          'totalEmployees', (SELECT COUNT(*) FROM employees WHERE status = 'Active'),
          'present', (SELECT COUNT(*) FROM attendance WHERE date = CURRENT_DATE AND status = 'Present'),
          'absent', (SELECT COUNT(*) FROM attendance WHERE date = CURRENT_DATE AND status = 'Absent'),
          'late', (SELECT COUNT(*) FROM attendance WHERE date = CURRENT_DATE AND status = 'Late'),
          'onLeave', (
            SELECT COUNT(DISTINCT l.employee_id) 
            FROM leaves l 
            WHERE l.status = 'Approved' AND CURRENT_DATE BETWEEN l.start_date AND l.end_date
          )
        ) as data
      ) today_stats,
      (
        SELECT json_agg(
          json_build_object(
            'date', date,
            'present', present_count,
            'absent', absent_count,
            'attendanceRate', CASE 
              WHEN total_employees > 0 THEN ROUND((present_count::DECIMAL / total_employees) * 100, 2)
              ELSE 0
            END
          ) ORDER BY date
        ) as data
        FROM (
          SELECT 
            a.date,
            COUNT(CASE WHEN a.status = 'Present' THEN 1 END) as present_count,
            COUNT(CASE WHEN a.status = 'Absent' THEN 1 END) as absent_count,
            (SELECT COUNT(*) FROM employees WHERE status = 'Active') as total_employees
          FROM attendance a
          WHERE a.date >= CURRENT_DATE - INTERVAL '7 days'
          GROUP BY a.date
          ORDER BY a.date
        ) weekly_data
      ) weekly_trends,
      (
        SELECT json_agg(
          json_build_object(
            'department', d.name,
            'present', COALESCE(att_count.present, 0),
            'total', COALESCE(emp_count.total, 0),
            'attendanceRate', CASE 
              WHEN COALESCE(emp_count.total, 0) > 0 THEN 
                ROUND((COALESCE(att_count.present, 0)::DECIMAL / emp_count.total) * 100, 2)
              ELSE 0
            END
          )
        ) as data
        FROM departments d
        LEFT JOIN (
          SELECT 
            e.department_id,
            COUNT(*) as total
          FROM employees e
          WHERE e.status = 'Active'
          GROUP BY e.department_id
        ) emp_count ON d.id = emp_count.department_id
        LEFT JOIN (
          SELECT 
            e.department_id,
            COUNT(*) as present
          FROM attendance a
          JOIN employees e ON a.employee_id = e.id
          WHERE a.date = CURRENT_DATE AND a.status = 'Present'
          GROUP BY e.department_id
        ) att_count ON d.id = att_count.department_id
      ) dept_stats
    `;
    
    const result = await dbUtils.executeQuery(query);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching attendance summary'
      });
    }
  } catch (error) {
    console.error('Error in attendance summary:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching attendance summary',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /dashboard/leave-summary:
 *   get:
 *     summary: Get leave summary
 *     tags: [Dashboard]
 *     responses:
 *       200:
 *         description: Leave summary
 */
router.get('/leave-summary', async (req, res) => {
  try {
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'pendingLeaves', (SELECT COUNT(*) FROM leaves WHERE status = 'Pending'),
          'approvedLeaves', (
            SELECT COUNT(*) FROM leaves 
            WHERE status = 'Approved' 
              AND EXTRACT(MONTH FROM start_date) = EXTRACT(MONTH FROM CURRENT_DATE)
              AND EXTRACT(YEAR FROM start_date) = EXTRACT(YEAR FROM CURRENT_DATE)
          ),
          'employeesOnLeave', (
            SELECT COUNT(DISTINCT employee_id) FROM leaves 
            WHERE status = 'Approved' AND CURRENT_DATE BETWEEN start_date AND end_date
          ),
          'leaveTypeStats', (
            SELECT json_agg(
              json_build_object(
                'leaveType', leave_type,
                'count', count
              )
            )
            FROM (
              SELECT leave_type, COUNT(*) as count
              FROM leaves
              WHERE EXTRACT(YEAR FROM start_date) = EXTRACT(YEAR FROM CURRENT_DATE)
              GROUP BY leave_type
              ORDER BY count DESC
            ) leave_counts
          ),
          'monthlyTrends', (
            SELECT json_agg(
              json_build_object(
                'month', month_name,
                'applications', applications,
                'approved', approved
              ) ORDER BY month_num
            )
            FROM (
              SELECT 
                EXTRACT(MONTH FROM start_date) as month_num,
                TO_CHAR(start_date, 'Mon') as month_name,
                COUNT(*) as applications,
                COUNT(CASE WHEN status = 'Approved' THEN 1 END) as approved
              FROM leaves
              WHERE EXTRACT(YEAR FROM start_date) = EXTRACT(YEAR FROM CURRENT_DATE)
              GROUP BY EXTRACT(MONTH FROM start_date), TO_CHAR(start_date, 'Mon')
              ORDER BY EXTRACT(MONTH FROM start_date)
            ) monthly_data
          )
        )
      ) as result
    `;
    
    const result = await dbUtils.executeQuery(query);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching leave summary'
      });
    }
  } catch (error) {
    console.error('Error in leave summary:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching leave summary',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /dashboard/recent-activities:
 *   get:
 *     summary: Get recent activities
 *     tags: [Dashboard]
 *     responses:
 *       200:
 *         description: Recent activities
 */
router.get('/recent-activities', async (req, res) => {
  try {
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_agg(activity ORDER BY timestamp DESC)
      ) as result
      FROM (
        SELECT 
          'leave_application' as type,
          'Leave application submitted' as activity,
          json_build_object(
            'employee', e.first_name || ' ' || e.last_name,
            'leaveType', l.leave_type,
            'duration', l.total_days || ' days'
          ) as details,
          l.applied_date::timestamp as timestamp
        FROM leaves l
        JOIN employees e ON l.employee_id = e.id
        WHERE l.applied_date >= CURRENT_DATE - INTERVAL '7 days'
        
        UNION ALL
        
        SELECT 
          'employee_joined' as type,
          'New employee joined' as activity,
          json_build_object(
            'employee', e.first_name || ' ' || e.last_name,
            'department', d.name,
            'designation', des.title
          ) as details,
          e.joining_date::timestamp as timestamp
        FROM employees e
        JOIN departments d ON e.department_id = d.id
        JOIN designations des ON e.designation_id = des.id
        WHERE e.joining_date >= CURRENT_DATE - INTERVAL '30 days'
        
        ORDER BY timestamp DESC
        LIMIT 20
      ) activities
    `;
    
    const result = await dbUtils.executeQuery(query);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.json({
        success: true,
        data: []
      });
    }
  } catch (error) {
    console.error('Error in recent activities:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching recent activities',
      error: error.message
    });
  }
});

module.exports = router;
