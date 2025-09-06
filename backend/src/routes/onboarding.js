const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const { dbUtils } = require('../config/database');

const router = express.Router();

// Apply basic auth to all onboarding routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Onboarding
 *   description: Employee onboarding process management endpoints
 */

/**
 * @swagger
 * /api/onboarding/{employeeId}:
 *   get:
 *     summary: Get onboarding status for an employee
 *     tags: [Onboarding]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *         description: Employee ID
 *     responses:
 *       200:
 *         description: Employee onboarding status
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 data:
 *                   $ref: '#/components/schemas/OnboardingStatus'
 */
router.get('/:employeeId', async (req, res) => {
  try {
    const { employeeId } = req.params;
    
    const result = await dbUtils.callStoredProcedure('sp_get_onboarding_status', [employeeId]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching onboarding status',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/onboarding/{employeeId}/start:
 *   post:
 *     summary: Start onboarding process for a new employee
 *     tags: [Onboarding]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *         description: Employee ID
 *     responses:
 *       201:
 *         description: Onboarding process started successfully
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 message:
 *                   type: string
 *                 data:
 *                   type: object
 *                   properties:
 *                     checklistItems:
 *                       type: integer
 */
router.post('/:employeeId/start', async (req, res) => {
  try {
    const { employeeId } = req.params;
    
    const result = await dbUtils.callStoredProcedure('sp_start_onboarding', [employeeId]);
    
    if (result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error starting onboarding process',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/onboarding/checklist/{checklistId}/complete:
 *   put:
 *     summary: Mark an onboarding checklist item as complete
 *     tags: [Onboarding]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: checklistId
 *         required: true
 *         schema:
 *           type: string
 *         description: Checklist item ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - completedBy
 *             properties:
 *               completedBy:
 *                 type: string
 *                 description: ID of employee who completed the task
 *               notes:
 *                 type: string
 *                 description: Additional notes about the completion
 *     responses:
 *       200:
 *         description: Checklist item marked as complete
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 message:
 *                   type: string
 */
router.put('/checklist/:checklistId/complete', async (req, res) => {
  try {
    const { checklistId } = req.params;
    const { completedBy, notes } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_complete_onboarding_item', [
      checklistId,
      completedBy,
      notes
    ]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error completing onboarding item',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/onboarding/checklist:
 *   post:
 *     summary: Add a custom checklist item to onboarding
 *     tags: [Onboarding]
 *     security:
 *       - basicAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - employeeId
 *               - checklistItem
 *               - category
 *             properties:
 *               employeeId:
 *                 type: string
 *                 description: Employee ID
 *               checklistItem:
 *                 type: string
 *                 description: Description of the checklist item
 *               category:
 *                 type: string
 *                 description: Category of the checklist item
 *               dueDate:
 *                 type: string
 *                 format: date
 *                 description: Due date for the item
 *     responses:
 *       201:
 *         description: Checklist item added successfully
 */
router.post('/checklist', async (req, res) => {
  try {
    const { employeeId, checklistItem, category, dueDate } = req.body;
    
    const query = `
      INSERT INTO onboarding_checklist (employee_id, checklist_item, category, due_date)
      VALUES ($1, $2, $3, $4)
      RETURNING *
    `;
    
    const result = await dbUtils.executeQuery(query, [employeeId, checklistItem, category, dueDate]);
    
    res.status(201).json({
      success: true,
      message: 'Checklist item added successfully',
      data: result.rows[0]
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error adding checklist item',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/onboarding/all:
 *   get:
 *     summary: Get all onboarding processes with pagination
 *     tags: [Onboarding]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [pending, in-progress, completed]
 *         description: Filter by completion status
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *           default: 1
 *         description: Page number
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 10
 *         description: Items per page
 *     responses:
 *       200:
 *         description: List of onboarding processes
 */
router.get('/all', async (req, res) => {
  try {
    const { status, page = 1, limit = 10 } = req.query;
    
    let query = `
      SELECT 
        e.id,
        e.employee_id,
        e.first_name || ' ' || e.last_name as employee_name,
        e.email,
        d.name as department_name,
        des.title as designation_title,
        e.joining_date,
        COUNT(oc.id) as total_items,
        COUNT(CASE WHEN oc.is_completed THEN 1 END) as completed_items,
        CASE 
          WHEN COUNT(oc.id) = 0 THEN 'pending'
          WHEN COUNT(CASE WHEN oc.is_completed THEN 1 END) = COUNT(oc.id) THEN 'completed'
          ELSE 'in-progress'
        END as onboarding_status,
        ROUND(
          (COUNT(CASE WHEN oc.is_completed THEN 1 END)::DECIMAL / 
           NULLIF(COUNT(oc.id), 0)) * 100, 2
        ) as progress_percentage
      FROM employees e
      LEFT JOIN departments d ON e.department_id = d.id
      LEFT JOIN designations des ON e.designation_id = des.id
      LEFT JOIN onboarding_checklist oc ON e.id = oc.employee_id
      WHERE e.status = 'Active'
    `;
    
    const params = [];
    let paramCount = 0;
    
    if (status) {
      // We'll filter after the HAVING clause
    }
    
    query += ` 
      GROUP BY e.id, e.employee_id, e.first_name, e.last_name, e.email, 
               d.name, des.title, e.joining_date
    `;
    
    if (status) {
      query += ` HAVING `;
      if (status === 'pending') {
        query += ` COUNT(oc.id) = 0`;
      } else if (status === 'completed') {
        query += ` COUNT(CASE WHEN oc.is_completed THEN 1 END) = COUNT(oc.id) AND COUNT(oc.id) > 0`;
      } else if (status === 'in-progress') {
        query += ` COUNT(CASE WHEN oc.is_completed THEN 1 END) < COUNT(oc.id) AND COUNT(oc.id) > 0`;
      }
    }
    
    query += ` ORDER BY e.joining_date DESC`;
    
    // Add pagination
    const offset = (page - 1) * limit;
    paramCount++;
    query += ` LIMIT $${paramCount}`;
    params.push(limit);
    
    paramCount++;
    query += ` OFFSET $${paramCount}`;
    params.push(offset);
    
    const result = await dbUtils.executeQuery(query, params);
    
    res.json({
      success: true,
      data: result.rows,
      pagination: {
        page: parseInt(page),
        limit: parseInt(limit),
        total: result.rowCount
      }
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching onboarding processes',
      error: error.message
    });
  }
});

/**
 * @swagger
 * components:
 *   schemas:
 *     OnboardingStatus:
 *       type: object
 *       properties:
 *         totalItems:
 *           type: integer
 *           description: Total number of checklist items
 *         completedItems:
 *           type: integer
 *           description: Number of completed items
 *         progress:
 *           type: number
 *           description: Progress percentage
 *         checklist:
 *           type: array
 *           items:
 *             $ref: '#/components/schemas/OnboardingChecklistItem'
 *     OnboardingChecklistItem:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *           description: Checklist item ID
 *         checklistItem:
 *           type: string
 *           description: Description of the checklist item
 *         category:
 *           type: string
 *           description: Category of the item
 *         isCompleted:
 *           type: boolean
 *           description: Whether the item is completed
 *         completedDate:
 *           type: string
 *           format: date
 *           description: Date when completed
 *         dueDate:
 *           type: string
 *           format: date
 *           description: Due date for the item
 *         notes:
 *           type: string
 *           description: Notes about the completion
 */

module.exports = router;
