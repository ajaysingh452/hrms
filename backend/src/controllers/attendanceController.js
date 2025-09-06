const { dbUtils } = require('../config/database');
const { validationResult } = require('express-validator');

// Get attendance records with filtering and pagination
const getAttendance = async (req, res) => {
  try {
    const { employeeId, dateFrom, dateTo, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_attendance', [
      employeeId || null,
      dateFrom || null,
      dateTo || null,
      parseInt(page),
      parseInt(limit)
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching attendance records'
      });
    }
  } catch (error) {
    console.error('Error in getAttendance:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching attendance records',
      error: error.message
    });
  }
};

// Mark attendance
const markAttendance = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: 'Validation errors',
        errors: errors.array()
      });
    }
    
    const result = await dbUtils.callProcedure('sp_mark_attendance', [req.body]);
    
    if (result && result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result || {
        success: false,
        message: 'Error marking attendance'
      });
    }
  } catch (error) {
    console.error('Error in markAttendance:', error);
    res.status(500).json({
      success: false,
      message: 'Error marking attendance',
      error: error.message
    });
  }
};

// Get attendance summary for an employee
const getAttendanceSummary = async (req, res) => {
  try {
    const { employeeId } = req.params;
    const { month, year } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_attendance_summary', [
      employeeId,
      month ? parseInt(month) : null,
      year ? parseInt(year) : null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching attendance summary'
      });
    }
  } catch (error) {
    console.error('Error in getAttendanceSummary:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching attendance summary',
      error: error.message
    });
  }
};

// Bulk attendance upload
const bulkAttendanceUpload = async (req, res) => {
  try {
    const { attendanceRecords } = req.body;
    
    if (!Array.isArray(attendanceRecords) || attendanceRecords.length === 0) {
      return res.status(400).json({
        success: false,
        message: 'Attendance records array is required'
      });
    }
    
    const results = [];
    let successCount = 0;
    let errorCount = 0;
    
    for (const record of attendanceRecords) {
      try {
        const result = await dbUtils.callProcedure('sp_mark_attendance', [record]);
        results.push({
          record,
          result,
          success: result && result.success
        });
        
        if (result && result.success) {
          successCount++;
        } else {
          errorCount++;
        }
      } catch (error) {
        results.push({
          record,
          error: error.message,
          success: false
        });
        errorCount++;
      }
    }
    
    res.json({
      success: true,
      message: `Bulk upload completed. ${successCount} successful, ${errorCount} failed.`,
      data: {
        totalRecords: attendanceRecords.length,
        successCount,
        errorCount,
        results
      }
    });
  } catch (error) {
    console.error('Error in bulkAttendanceUpload:', error);
    res.status(500).json({
      success: false,
      message: 'Error processing bulk attendance upload',
      error: error.message
    });
  }
};

module.exports = {
  getAttendance,
  markAttendance,
  getAttendanceSummary,
  bulkAttendanceUpload
};
