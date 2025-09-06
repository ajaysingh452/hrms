const { dbUtils } = require('../config/database');

// Get performance reviews
exports.getPerformanceReviews = async (req, res) => {
  try {
    const { employee_id, review_period, status, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_performance_reviews', [
      employee_id || null,
      review_period || null,
      status || null,
      parseInt(page),
      parseInt(limit)
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching performance reviews'
      });
    }
  } catch (error) {
    console.error('Error in getPerformanceReviews:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching performance reviews',
      error: error.message
    });
  }
};

// Create performance review
exports.createPerformanceReview = async (req, res) => {
  try {
    const {
      employee_id,
      reviewer_id,
      review_period,
      review_type,
      goals,
      achievements,
      areas_for_improvement,
      overall_rating,
      comments
    } = req.body;

    // Validation
    if (!employee_id || !reviewer_id || !review_period || !review_type) {
      return res.status(400).json({
        success: false,
        message: 'Employee ID, Reviewer ID, Review Period, and Review Type are required'
      });
    }

    if (overall_rating && (overall_rating < 1 || overall_rating > 5)) {
      return res.status(400).json({
        success: false,
        message: 'Overall rating must be between 1 and 5'
      });
    }

    const result = await dbUtils.callProcedure('sp_create_performance_review', [
      employee_id,
      reviewer_id,
      review_period,
      review_type,
      JSON.stringify(goals) || null,
      JSON.stringify(achievements) || null,
      JSON.stringify(areas_for_improvement) || null,
      overall_rating || null,
      comments || null
    ]);
    
    if (result && result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error creating performance review'
      });
    }
  } catch (error) {
    console.error('Error in createPerformanceReview:', error);
    res.status(500).json({
      success: false,
      message: 'Error creating performance review',
      error: error.message
    });
  }
};

// Update performance review
exports.updatePerformanceReview = async (req, res) => {
  try {
    const { id } = req.params;
    const {
      goals,
      achievements,
      areas_for_improvement,
      overall_rating,
      comments,
      status
    } = req.body;

    if (overall_rating && (overall_rating < 1 || overall_rating > 5)) {
      return res.status(400).json({
        success: false,
        message: 'Overall rating must be between 1 and 5'
      });
    }

    const result = await dbUtils.callProcedure('sp_update_performance_review', [
      id,
      JSON.stringify(goals) || null,
      JSON.stringify(achievements) || null,
      JSON.stringify(areas_for_improvement) || null,
      overall_rating || null,
      comments || null,
      status || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error updating performance review'
      });
    }
  } catch (error) {
    console.error('Error in updatePerformanceReview:', error);
    res.status(500).json({
      success: false,
      message: 'Error updating performance review',
      error: error.message
    });
  }
};

// Get performance review by ID
exports.getPerformanceReviewById = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_performance_review_by_id', [id]);
    
    if (result && result.success) {
      if (result.data) {
        res.json(result);
      } else {
        res.status(404).json({
          success: false,
          message: 'Performance review not found'
        });
      }
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching performance review'
      });
    }
  } catch (error) {
    console.error('Error in getPerformanceReviewById:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching performance review',
      error: error.message
    });
  }
};

// Delete performance review
exports.deletePerformanceReview = async (req, res) => {
  try {
    const { id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_delete_performance_review', [id]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(400).json({
        success: false,
        message: result.message || 'Error deleting performance review'
      });
    }
  } catch (error) {
    console.error('Error in deletePerformanceReview:', error);
    res.status(500).json({
      success: false,
      message: 'Error deleting performance review',
      error: error.message
    });
  }
};

// Get employee performance summary
exports.getEmployeePerformanceSummary = async (req, res) => {
  try {
    const { employee_id } = req.params;
    
    const result = await dbUtils.callProcedure('sp_get_employee_performance_summary', [employee_id]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching employee performance summary'
      });
    }
  } catch (error) {
    console.error('Error in getEmployeePerformanceSummary:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching employee performance summary',
      error: error.message
    });
  }
};

// Get performance analytics
exports.getPerformanceAnalytics = async (req, res) => {
  try {
    const { department_id, start_date, end_date } = req.query;
    
    const result = await dbUtils.callProcedure('sp_get_performance_analytics', [
      department_id || null,
      start_date || null,
      end_date || null
    ]);
    
    if (result && result.success) {
      res.json(result);
    } else {
      res.status(500).json({
        success: false,
        message: 'Error fetching performance analytics'
      });
    }
  } catch (error) {
    console.error('Error in getPerformanceAnalytics:', error);
    res.status(500).json({
      success: false,
      message: 'Error fetching performance analytics',
      error: error.message
    });
  }
};
