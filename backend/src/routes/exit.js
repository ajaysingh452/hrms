const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const { dbUtils } = require('../config/database');

const router = express.Router();

// Apply basic auth to all exit routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Exit Process
 *   description: Employee exit process management endpoints
 */

/**
 * @swagger
 * /api/exit:
 *   get:
 *     summary: Get all exit processes
 *     tags: [Exit Process]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [In Process, Completed, Cancelled]
 *         description: Filter by exit process status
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
 *         description: List of exit processes
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 data:
 *                   type: array
 *                   items:
 *                     $ref: '#/components/schemas/ExitProcess'
 */
router.get('/', async (req, res) => {
  try {
    const { status, page = 1, limit = 10 } = req.query;
    
    let query = `
      SELECT 
        ep.*,
        e.employee_id,
        e.first_name || ' ' || e.last_name as employee_name,
        e.email,
        d.name as department_name,
        des.title as designation_title,
        p.first_name || ' ' || p.last_name as processed_by_name
      FROM exit_process ep
      JOIN employees e ON ep.employee_id = e.id
      LEFT JOIN departments d ON e.department_id = d.id
      LEFT JOIN designations des ON e.designation_id = des.id
      LEFT JOIN employees p ON ep.processed_by = p.id
      WHERE 1=1
    `;
    
    const params = [];
    let paramCount = 0;
    
    if (status) {
      paramCount++;
      query += ` AND ep.status = $${paramCount}`;
      params.push(status);
    }
    
    query += ` ORDER BY ep.created_at DESC`;
    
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
      message: 'Error fetching exit processes',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/exit/{id}:
 *   get:
 *     summary: Get exit process by ID
 *     tags: [Exit Process]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: Exit process ID
 *     responses:
 *       200:
 *         description: Exit process details
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 data:
 *                   $ref: '#/components/schemas/ExitProcess'
 */
router.get('/:id', async (req, res) => {
  try {
    const { id } = req.params;
    
    const query = `
      SELECT 
        ep.*,
        e.employee_id,
        e.first_name || ' ' || e.last_name as employee_name,
        e.email,
        e.phone,
        d.name as department_name,
        des.title as designation_title,
        p.first_name || ' ' || p.last_name as processed_by_name
      FROM exit_process ep
      JOIN employees e ON ep.employee_id = e.id
      LEFT JOIN departments d ON e.department_id = d.id
      LEFT JOIN designations des ON e.designation_id = des.id
      LEFT JOIN employees p ON ep.processed_by = p.id
      WHERE ep.id = $1
    `;
    
    const result = await dbUtils.executeQuery(query, [id]);
    
    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Exit process not found'
      });
    }
    
    res.json({
      success: true,
      data: result.rows[0]
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching exit process',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/exit:
 *   post:
 *     summary: Initiate exit process for an employee
 *     tags: [Exit Process]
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
 *               - resignationDate
 *               - lastWorkingDate
 *               - reasonForLeaving
 *             properties:
 *               employeeId:
 *                 type: string
 *                 description: Employee ID
 *               resignationDate:
 *                 type: string
 *                 format: date
 *                 description: Date of resignation
 *               lastWorkingDate:
 *                 type: string
 *                 format: date
 *                 description: Last working date
 *               reasonForLeaving:
 *                 type: string
 *                 description: Reason for leaving
 *     responses:
 *       201:
 *         description: Exit process initiated successfully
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
 *                     exitProcessId:
 *                       type: string
 */
router.post('/', async (req, res) => {
  try {
    const { employeeId, resignationDate, lastWorkingDate, reasonForLeaving } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_initiate_exit_process', [
      employeeId,
      resignationDate,
      lastWorkingDate,
      reasonForLeaving
    ]);
    
    if (result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error initiating exit process',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/exit/{id}/clearance:
 *   put:
 *     summary: Update clearance status for exit process
 *     tags: [Exit Process]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: Exit process ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - department
 *               - status
 *             properties:
 *               department:
 *                 type: string
 *                 enum: [IT, Finance, HR]
 *                 description: Department handling clearance
 *               status:
 *                 type: string
 *                 enum: [Pending, Completed]
 *                 description: Clearance status
 *               items:
 *                 type: array
 *                 items:
 *                   type: string
 *                 description: List of cleared items
 *     responses:
 *       200:
 *         description: Clearance status updated successfully
 */
router.put('/:id/clearance', async (req, res) => {
  try {
    const { id } = req.params;
    const { department, status, items } = req.body;
    
    const query = `
      UPDATE exit_process 
      SET clearance_status = jsonb_set(
        clearance_status, 
        '{${department}}', 
        jsonb_build_object('status', $2, 'items', $3::jsonb)
      )
      WHERE id = $1
      RETURNING *
    `;
    
    const result = await dbUtils.executeQuery(query, [id, status, JSON.stringify(items)]);
    
    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Exit process not found'
      });
    }
    
    res.json({
      success: true,
      message: 'Clearance status updated successfully',
      data: result.rows[0]
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error updating clearance status',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/exit/{id}/complete:
 *   put:
 *     summary: Complete exit process
 *     tags: [Exit Process]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *         description: Exit process ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               finalSettlementAmount:
 *                 type: number
 *                 description: Final settlement amount
 *               settlementDate:
 *                 type: string
 *                 format: date
 *                 description: Settlement date
 *               experienceLetterIssued:
 *                 type: boolean
 *                 description: Whether experience letter was issued
 *               processedBy:
 *                 type: string
 *                 description: ID of employee who processed the exit
 *     responses:
 *       200:
 *         description: Exit process completed successfully
 */
router.put('/:id/complete', async (req, res) => {
  try {
    const { id } = req.params;
    const { finalSettlementAmount, settlementDate, experienceLetterIssued, processedBy } = req.body;
    
    const query = `
      UPDATE exit_process 
      SET 
        final_settlement_amount = $2,
        settlement_date = $3,
        experience_letter_issued = $4,
        status = 'Completed',
        processed_by = $5
      WHERE id = $1
      RETURNING *
    `;
    
    const result = await dbUtils.executeQuery(query, [
      id, 
      finalSettlementAmount, 
      settlementDate, 
      experienceLetterIssued, 
      processedBy
    ]);
    
    if (result.rows.length === 0) {
      return res.status(404).json({
        success: false,
        message: 'Exit process not found'
      });
    }
    
    // Update employee status to Terminated
    await dbUtils.executeQuery(
      'UPDATE employees SET status = $1 WHERE id = (SELECT employee_id FROM exit_process WHERE id = $2)',
      ['Terminated', id]
    );
    
    res.json({
      success: true,
      message: 'Exit process completed successfully',
      data: result.rows[0]
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error completing exit process',
      error: error.message
    });
  }
});

/**
 * @swagger
 * components:
 *   schemas:
 *     ExitProcess:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *           description: Exit process ID
 *         employeeId:
 *           type: string
 *           description: Employee ID
 *         employeeName:
 *           type: string
 *           description: Employee full name
 *         departmentName:
 *           type: string
 *           description: Department name
 *         resignationDate:
 *           type: string
 *           format: date
 *           description: Date of resignation
 *         lastWorkingDate:
 *           type: string
 *           format: date
 *           description: Last working date
 *         reasonForLeaving:
 *           type: string
 *           description: Reason for leaving
 *         status:
 *           type: string
 *           enum: [In Process, Completed, Cancelled]
 *           description: Exit process status
 *         clearanceStatus:
 *           type: object
 *           description: Clearance status by department
 *         finalSettlementAmount:
 *           type: number
 *           description: Final settlement amount
 *         experienceLetterIssued:
 *           type: boolean
 *           description: Whether experience letter was issued
 */

module.exports = router;
