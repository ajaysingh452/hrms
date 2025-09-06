const { dbUtils } = require('../config/database');

// Generate payroll
exports.generatePayroll = async (req, res) => {
  try {
    const { month, year, department_id } = req.body;

    // Validation
    if (!month || !year) {
      return res.status(400).json({
        success: false,
        message: 'Month and year are required'
      });
    }

    if (month < 1 || month > 12) {
      return res.status(400).json({
        success: false,
        message: 'Month must be between 1 and 12'
      });
    }

    const result = await dbUtils.callProcedure('sp_generate_payroll', [
      month,
      year,
      department_id || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error generating payroll'
      });
    }
  } catch (error) {
    console.error('Error in generatePayroll:', error);
    res.status(500).json({
      success: false,
      message: 'Error generating payroll',
      error: error.message
    });
  }
};

// Get payroll records
exports.getPayrollRecords = async (req, res) => {
  try {
    const { employee_id, month, year, department_id, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_payroll_records', [
      employee_id || null,
      month || null,
      year || null,
      department_id || null,
      parseInt(page),
      parseInt(limit)
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching payroll records'
      });
    }
  } catch (error) {
    console.error('Error in getPayrollRecords:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching payroll records',
      error: error.message
    });
  }
};

// Get payroll record by ID
exports.getPayrollRecordById = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_payroll_record_by_id', [id]);
    
    if (result && result.success) {
      if (result.data) {
        res.json(result);
      } else {
        res.status(404).json({
          success: false,
          message: 'Payroll record not found'
        });
      }
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching payroll record'
      });
    }
  } catch (error) {
    console.error('Error in getPayrollRecordById:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching payroll record',
      error: error.message
    });
  }
};

// Update payroll record
exports.updatePayrollRecord = async (req, res) => {
  try {
    const { id } = req.params;
    const {
      overtime_hours,
      bonus,
      deductions,
      status
    } = req.body;

    const result = await dbUtils.callProcedure('sp_update_payroll_record', [
      id,
      overtime_hours || null,
      bonus || null,
      JSON.stringify(deductions) || null,
      status || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error updating payroll record'
      });
    }
  } catch (error) {
    console.error('Error in updatePayrollRecord:', error);
    res.status(500).json({
      success: false,
      message: 'Error updating payroll record',
      error: error.message
    });
  }
};

// Process payroll (approve/finalize)
exports.processPayroll = async (req, res) => {
  try {
    const { id } = req.params;
    const { action } = req.body; // 'approve' or 'finalize'

    if (!action || !['approve', 'finalize'].includes(action)) {
      return res.status(400).json({
        success: false,
        message: 'Action must be either "approve" or "finalize"'
      });
    }

    const status = action === 'approve' ? 'Approved' : 'Paid';
    
    const result = await dbUtils.callProcedure('sp_process_payroll', [id, status]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error processing payroll'
      });
    }
  } catch (error) {
    console.error('Error in processPayroll:', error);
    res.status(500).json({
      success: false,
      message: 'Error processing payroll',
      error: error.message
    });
  }
};

// Get payroll summary
exports.getPayrollSummary = async (req, res) => {
  try {
    const { month, year, department_id } = req.query;

    if (!month || !year) {
      return res.status(400).json({
        success: false,
        message: 'Month and year are required'
      });
    }
    
    const result = await dbUtils.callProcedure('sp_get_payroll_summary', [
      parseInt(month),
      parseInt(year),
      department_id || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching payroll summary'
      });
    }
  } catch (error) {
    console.error('Error in getPayrollSummary:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching payroll summary',
      error: error.message
    });
  }
};

// Get employee payslip
exports.getEmployeePayslip = async (req, res) => {
  try {
    const { employee_id, month, year } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_employee_payslip', [
      employee_id,
      parseInt(month),
      parseInt(year)
    ]);
    
    if (result && result.success) {
      if (result.data) {
        res.json(result);
      } else {
        res.status(404).json({
          success: false,
          message: 'Payslip not found'
        });
      }
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching payslip'
      });
    }
  } catch (error) {
    console.error('Error in getEmployeePayslip:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching payslip',
      error: error.message
    });
  }
};

// Delete payroll record
exports.deletePayrollRecord = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_delete_payroll_record', [id]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error deleting payroll record'
      });
    }
  } catch (error) {
    console.error('Error in deletePayrollRecord:', error);
    res.status(500).json({
      success: false,
      message: 'Error deleting payroll record',
      error: error.message
    });
  }
};
