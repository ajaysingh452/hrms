const { dbUtils } = require('../config/database');
const { validationResult } = require('express-validator');

// Get all employees with pagination and filtering
const getAllEmployees = async (req, res) => {
  try {
    const { page = 1, limit = 10, departmentId, status, search } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_employees', [
      parseInt(page),
      parseInt(limit),
      departmentId || null,
      status || null,
      search || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching employees'
      });
    }
  } catch (error) {
    console.error('Error in getAllEmployees:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching employees',
      error: error.message
    });
  }
};

// Get employee by ID
const getEmployeeById = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_employee_details', [id]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(404).json({
        success: false,
        message: 'Employee not found'
      });
    }
  } catch (error) {
    console.error('Error in getEmployeeById:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching employee',
      error: error.message
    });
  }
};

// Create new employee
const createEmployee = async (req, res) => {
  try {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: 'Validation errors',
        errors: errors.array()
      });
    }
    
    const result = await dbUtils.callProcedure('sp_create_employee', [req.body]);
    
    if (result && result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result || {
        success: false,
        message: 'Error creating employee'
      });
    }
  } catch (error) {
    console.error('Error in createEmployee:', error);
    res.status(500).json({
      success: false,
      message: 'Error creating employee',
      error: error.message
    });
  }
};

// Update employee
const updateEmployee = async (req, res) => {
  try {
    const { id } = req.params;
    const errors = validationResult(req);
    
    if (!errors.isEmpty()) {
      return res.status(400).json({
        success: false,
        message: 'Validation errors',
        errors: errors.array()
      });
    }
    
    const result = await dbUtils.callProcedure('sp_update_employee', [id, req.body]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      const statusCode = result && result.message === 'Employee not found' ? 404 : 400;
      res.status(statusCode).json(result || {
        success: false,
        message: 'Error updating employee'
      });
    }
  } catch (error) {
    console.error('Error in updateEmployee:', error);
    res.status(500).json({
      success: false,
      message: 'Error updating employee',
      error: error.message
    });
  }
};

// Delete employee (soft delete by updating status)
const deleteEmployee = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_update_employee', [
      id, 
      { status: 'Terminated' }
    ]);
    
    if (result && result.success) {
      res.json({
        success: true,
        message: 'Employee terminated successfully'
      });
    } else {
      const statusCode = result && result.message === 'Employee not found' ? 404 : 400;
      res.status(statusCode).json(result || {
        success: false,
        message: 'Error terminating employee'
      });
    }
  } catch (error) {
    console.error('Error in deleteEmployee:', error);
    res.status(500).json({
      success: false,
      message: 'Error terminating employee',
      error: error.message
    });
  }
};

// Get employee statistics
const getEmployeeStats = async (req, res) => {
  try {
    const statsQuery = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'statusStats', (
            SELECT json_agg(json_build_object('status', status, 'count', count))
            FROM (
              SELECT status, COUNT(*) as count
              FROM employees
              GROUP BY status
            ) status_counts
          ),
          'departmentStats', (
            SELECT json_agg(json_build_object('department', d.name, 'count', COALESCE(emp_count.count, 0)))
            FROM departments d
            LEFT JOIN (
              SELECT department_id, COUNT(*) as count
              FROM employees
              WHERE status = 'Active'
              GROUP BY department_id
            ) emp_count ON d.id = emp_count.department_id
          ),
          'totalEmployees', (SELECT COUNT(*) FROM employees),
          'activeEmployees', (SELECT COUNT(*) FROM employees WHERE status = 'Active'),
          'newJoinersThisMonth', (
            SELECT COUNT(*) FROM employees 
            WHERE EXTRACT(MONTH FROM joining_date) = EXTRACT(MONTH FROM CURRENT_DATE)
              AND EXTRACT(YEAR FROM joining_date) = EXTRACT(YEAR FROM CURRENT_DATE)
          )
        )
      ) as result
    `;
    
    const result = await dbUtils.executeQuery(statsQuery);
    
    if (result && result.length > 0) {
      res.json(result[0].result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching employee statistics'
      });
    }
  } catch (error) {
    console.error('Error in getEmployeeStats:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching employee statistics',
      error: error.message
    });
  }
};

// Get employee subordinates
const getSubordinates = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_subordinates', [id]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching subordinates'
      });
    }
  } catch (error) {
    console.error('Error in getSubordinates:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching subordinates',
      error: error.message
    });
  }
};

// Get departments and designations for dropdowns
const getDropdownData = async (req, res) => {
  try {
    const query = `
      SELECT json_build_object(
        'success', true,
        'data', json_build_object(
          'departments', (
            SELECT json_agg(json_build_object('id', id, 'name', name))
            FROM departments
            ORDER BY name
          ),
          'designations', (
            SELECT json_agg(json_build_object(
              'id', des.id, 
              'title', des.title, 
              'departmentId', des.department_id,
              'department', d.name
            ))
            FROM designations des
            JOIN departments d ON des.department_id = d.id
            ORDER BY d.name, des.title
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
        message: 'Error fetching dropdown data'
      });
    }
  } catch (error) {
    console.error('Error in getDropdownData:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching dropdown data',
      error: error.message
    });
  }
};

module.exports = {
  getAllEmployees,
  getEmployeeById,
  createEmployee,
  updateEmployee,
  deleteEmployee,
  getEmployeeStats,
  getSubordinates,
  getDropdownData
};
