const { dbUtils } = require('../config/database');
const { validationResult } = require('express-validator');

// Get leave applications with filtering
const getLeaveApplications = async (req, res) => {
  try {
    const { employeeId, status, page = 1, limit = 10 } = req.query;
    
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'leaves', COALESCE(leaves_data.leaves, '[]'::json),
          'pagination', json_build_object(
            'currentPage', $3,
            'totalPages', CEIL(leaves_data.total_count::DECIMAL / $4),
            'totalItems', leaves_data.total_count,
            'itemsPerPage', $4
          )
        )
      ) as result
      FROM (
        SELECT 
          json_agg(
            json_build_object(
              'id', l.id,
              'leaveType', l.leave_type,
              'startDate', l.start_date,
              'endDate', l.end_date,
              'totalDays', l.total_days,
              'reason', l.reason,
              'status', l.status,
              'appliedDate', l.applied_date,
              'approvedDate', l.approved_date,
              'rejectionReason', l.rejection_reason,
              'isHalfDay', l.is_half_day,
              'employee', json_build_object(
                'id', e.id,
                'employeeId', e.employee_id,
                'firstName', e.first_name,
                'lastName', e.last_name
              ),
              'approvedBy', CASE 
                WHEN am.id IS NOT NULL THEN json_build_object(
                  'id', am.id,
                  'firstName', am.first_name,
                  'lastName', am.last_name
                )
                ELSE NULL
              END
            )
          ) as leaves,
          COUNT(*) as total_count
        FROM leaves l
        JOIN employees e ON l.employee_id = e.id
        LEFT JOIN employees am ON l.approved_by = am.id
        WHERE ($1::UUID IS NULL OR l.employee_id = $1)
          AND ($2::TEXT IS NULL OR l.status = $2)
        ORDER BY l.applied_date DESC
        LIMIT $4 OFFSET (($3 - 1) * $4)
      ) leaves_data
    `;
    
    const result = await dbUtils.executeQuery(query, [
      employeeId || null,
      status || null,
      parseInt(page),
      parseInt(limit)
    ]);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching leave applications'
      });
    }
  } catch (error) {
    console.error('Error in getLeaveApplications:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching leave applications',
      error: error.message
    });
  }
};

// Apply for leave
const applyLeave = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: 'Validation errors',
        errors: errors.array()
      });
    }
    
    const result = await dbUtils.callProcedure('sp_apply_leave', [req.body]);
    
    if (result && result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result || {
        success: false,
        message: 'Error applying for leave'
      });
    }
  } catch (error) {
    console.error('Error in applyLeave:', error);
    res.status(500).json({
      success: false,
      message: 'Error applying for leave',
      error: error.message
    });
  }
};

// Approve leave
const approveLeave = async (req, res) => {
  try {
    const { id } = req.params;
    const { approvedBy } = req.body;
    
    if (!approvedBy) {
      return res.status(400).json({
        success: false,
        message: 'Approver ID is required'
      });
    }
    
    const result = await dbUtils.callProcedure('sp_process_leave', [
      id,
      'approve',
      approvedBy
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      const statusCode = result && result.message.includes('not found') ? 404 : 400;
      res.status(statusCode).json(result || {
        success: false,
        message: 'Error approving leave'
      });
    }
  } catch (error) {
    console.error('Error in approveLeave:', error);
    res.status(500).json({
      success: false,
      message: 'Error approving leave',
      error: error.message
    });
  }
};

// Reject leave
const rejectLeave = async (req, res) => {
  try {
    const { id } = req.params;
    const { approvedBy, rejectionReason } = req.body;
    
    if (!approvedBy) {
      return res.status(400).json({
        success: false,
        message: 'Approver ID is required'
      });
    }
    
    const result = await dbUtils.callProcedure('sp_process_leave', [
      id,
      'reject',
      approvedBy,
      rejectionReason || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      const statusCode = result && result.message.includes('not found') ? 404 : 400;
      res.status(statusCode).json(result || {
        success: false,
        message: 'Error rejecting leave'
      });
    }
  } catch (error) {
    console.error('Error in rejectLeave:', error);
    res.status(500).json({
      success: false,
      message: 'Error rejecting leave',
      error: error.message
    });
  }
};

// Get leave balance for an employee
const getLeaveBalance = async (req, res) => {
  try {
    const { employeeId } = req.params;
    const { year } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_leave_balance', [
      employeeId,
      year ? parseInt(year) : null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching leave balance'
      });
    }
  } catch (error) {
    console.error('Error in getLeaveBalance:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching leave balance',
      error: error.message
    });
  }
};

// Get leave by ID
const getLeaveById = async (req, res) => {
  try {
    const { id } = req.params;
    
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'id', l.id,
          'leaveType', l.leave_type,
          'startDate', l.start_date,
          'endDate', l.end_date,
          'totalDays', l.total_days,
          'reason', l.reason,
          'status', l.status,
          'appliedDate', l.applied_date,
          'approvedDate', l.approved_date,
          'rejectionReason', l.rejection_reason,
          'isHalfDay', l.is_half_day,
          'halfDaySession', l.half_day_session,
          'attachments', l.attachments,
          'contactNumber', l.contact_number,
          'emergencyContact', l.emergency_contact,
          'employee', json_build_object(
            'id', e.id,
            'employeeId', e.employee_id,
            'firstName', e.first_name,
            'lastName', e.last_name,
            'email', e.email
          ),
          'approvedBy', CASE 
            WHEN am.id IS NOT NULL THEN json_build_object(
              'id', am.id,
              'firstName', am.first_name,
              'lastName', am.last_name
            )
            ELSE NULL
          END
        )
      ) as result
      FROM leaves l
      JOIN employees e ON l.employee_id = e.id
      LEFT JOIN employees am ON l.approved_by = am.id
      WHERE l.id = $1
    `;
    
    const result = await dbUtils.executeQuery(query, [id]);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.status(404).json({
        success: false,
        message: 'Leave application not found'
      });
    }
  } catch (error) {
    console.error('Error in getLeaveById:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching leave application',
      error: error.message
    });
  }
};

// Cancel leave application
const cancelLeave = async (req, res) => {
  try {
    const { id } = req.params;
    
    const query = `
      UPDATE leaves 
      SET status = 'Cancelled', updated_at = CURRENT_TIMESTAMP
      WHERE id = $1 AND status = 'Pending'
      RETURNING id
    `;
    
    const result = await dbUtils.executeQuery(query, [id]);
    
    if (result && result.length > 0) {
      res.json({
        success: true,
        message: 'Leave application cancelled successfully'
      });
    } else {
      res.status(400).json({
        success: false,
        message: 'Leave application not found or cannot be cancelled'
      });
    }
  } catch (error) {
    console.error('Error in cancelLeave:', error);
    res.status(500).json({
      success: false,
      message: 'Error cancelling leave application',
      error: error.message
    });
  }
};

module.exports = {
  getLeaveApplications,
  applyLeave,
  approveLeave,
  rejectLeave,
  getLeaveBalance,
  getLeaveById,
  cancelLeave
};
