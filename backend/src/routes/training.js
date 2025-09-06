const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const { dbUtils } = require('../config/database');

const router = express.Router();

// Apply basic auth to all training routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Training
 *   description: Training & development program management endpoints
 */

/**
 * @swagger
 * /api/training/programs:
 *   get:
 *     summary: Get all training programs with filtering and pagination
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [active, completed, cancelled, draft]
 *         description: Filter by program status
 *       - in: query
 *         name: category
 *         schema:
 *           type: string
 *         description: Filter by training category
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
 *         description: List of training programs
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
 *                     $ref: '#/components/schemas/TrainingProgram'
 */
router.get('/programs', async (req, res) => {
  try {
    const { status, category, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_training_programs', [
      status,
      category,
      parseInt(page),
      parseInt(limit)
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching training programs',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/programs/{programId}:
 *   get:
 *     summary: Get specific training program details
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: programId
 *         required: true
 *         schema:
 *           type: string
 *         description: Training program ID
 *     responses:
 *       200:
 *         description: Training program details
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 data:
 *                   $ref: '#/components/schemas/TrainingProgramDetail'
 */
router.get('/programs/:programId', async (req, res) => {
  try {
    const { programId } = req.params;
    
    const result = await dbUtils.callStoredProcedure('sp_get_training_program_detail', [programId]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching training program details',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/programs:
 *   post:
 *     summary: Create a new training program
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - programName
 *               - description
 *               - category
 *               - startDate
 *               - endDate
 *               - maxParticipants
 *               - createdBy
 *             properties:
 *               programName:
 *                 type: string
 *                 description: Training program name
 *               description:
 *                 type: string
 *                 description: Program description
 *               category:
 *                 type: string
 *                 description: Training category
 *               startDate:
 *                 type: string
 *                 format: date
 *                 description: Program start date
 *               endDate:
 *                 type: string
 *                 format: date
 *                 description: Program end date
 *               maxParticipants:
 *                 type: integer
 *                 description: Maximum number of participants
 *               trainerName:
 *                 type: string
 *                 description: Trainer name
 *               location:
 *                 type: string
 *                 description: Training location
 *               prerequisites:
 *                 type: string
 *                 description: Training prerequisites
 *               objectives:
 *                 type: string
 *                 description: Training objectives
 *               createdBy:
 *                 type: string
 *                 description: Employee ID who created the program
 *     responses:
 *       201:
 *         description: Training program created successfully
 */
router.post('/programs', async (req, res) => {
  try {
    const {
      programName,
      description,
      category,
      startDate,
      endDate,
      maxParticipants,
      trainerName,
      location,
      prerequisites,
      objectives,
      createdBy
    } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_create_training_program', [
      programName,
      description,
      category,
      startDate,
      endDate,
      maxParticipants,
      trainerName,
      location,
      prerequisites,
      objectives,
      createdBy
    ]);
    
    if (result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error creating training program',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/programs/{programId}/status:
 *   put:
 *     summary: Update training program status
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: programId
 *         required: true
 *         schema:
 *           type: string
 *         description: Training program ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - status
 *               - updatedBy
 *             properties:
 *               status:
 *                 type: string
 *                 enum: [active, completed, cancelled, draft]
 *               updatedBy:
 *                 type: string
 *                 description: Employee ID who updated the status
 *     responses:
 *       200:
 *         description: Program status updated successfully
 */
router.put('/programs/:programId/status', async (req, res) => {
  try {
    const { programId } = req.params;
    const { status, updatedBy } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_update_training_program_status', [
      programId,
      status,
      updatedBy
    ]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error updating program status',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/enrollments:
 *   get:
 *     summary: Get training enrollments with filtering
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: programId
 *         schema:
 *           type: string
 *         description: Filter by training program ID
 *       - in: query
 *         name: employeeId
 *         schema:
 *           type: string
 *         description: Filter by employee ID
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [enrolled, completed, dropped, pending]
 *         description: Filter by enrollment status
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
 *         description: List of training enrollments
 */
router.get('/enrollments', async (req, res) => {
  try {
    const { programId, employeeId, status, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_training_enrollments', [
      programId,
      employeeId,
      status,
      parseInt(page),
      parseInt(limit)
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching training enrollments',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/enrollments:
 *   post:
 *     summary: Enroll employee in a training program
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - programId
 *               - employeeId
 *               - enrolledBy
 *             properties:
 *               programId:
 *                 type: string
 *                 description: Training program ID
 *               employeeId:
 *                 type: string
 *                 description: Employee ID to enroll
 *               enrolledBy:
 *                 type: string
 *                 description: Employee ID who enrolled the participant
 *               notes:
 *                 type: string
 *                 description: Additional enrollment notes
 *     responses:
 *       201:
 *         description: Employee enrolled successfully
 */
router.post('/enrollments', async (req, res) => {
  try {
    const { programId, employeeId, enrolledBy, notes } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_enroll_training', [
      programId,
      employeeId,
      enrolledBy,
      notes
    ]);
    
    if (result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error enrolling in training program',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/enrollments/{enrollmentId}/complete:
 *   put:
 *     summary: Mark training enrollment as completed
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: enrollmentId
 *         required: true
 *         schema:
 *           type: string
 *         description: Enrollment ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - completionDate
 *               - updatedBy
 *             properties:
 *               completionDate:
 *                 type: string
 *                 format: date
 *                 description: Training completion date
 *               grade:
 *                 type: string
 *                 description: Grade or score achieved
 *               feedback:
 *                 type: string
 *                 description: Training feedback
 *               certificateIssued:
 *                 type: boolean
 *                 description: Whether certificate was issued
 *               updatedBy:
 *                 type: string
 *                 description: Employee ID who marked completion
 *     responses:
 *       200:
 *         description: Training marked as completed
 */
router.put('/enrollments/:enrollmentId/complete', async (req, res) => {
  try {
    const { enrollmentId } = req.params;
    const { completionDate, grade, feedback, certificateIssued, updatedBy } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_complete_training', [
      enrollmentId,
      completionDate,
      grade,
      feedback,
      certificateIssued,
      updatedBy
    ]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error completing training enrollment',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/employee/{employeeId}/history:
 *   get:
 *     summary: Get training history for an employee
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *         description: Employee ID
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [enrolled, completed, dropped, pending]
 *         description: Filter by enrollment status
 *     responses:
 *       200:
 *         description: Employee training history
 */
router.get('/employee/:employeeId/history', async (req, res) => {
  try {
    const { employeeId } = req.params;
    const { status } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_employee_training_history', [
      employeeId,
      status
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching employee training history',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/training/reports/completion:
 *   get:
 *     summary: Get training completion report
 *     tags: [Training]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: programId
 *         schema:
 *           type: string
 *         description: Filter by specific program
 *       - in: query
 *         name: startDate
 *         schema:
 *           type: string
 *           format: date
 *         description: Start date for report period
 *       - in: query
 *         name: endDate
 *         schema:
 *           type: string
 *           format: date
 *         description: End date for report period
 *     responses:
 *       200:
 *         description: Training completion report
 */
router.get('/reports/completion', async (req, res) => {
  try {
    const { programId, startDate, endDate } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_training_completion_report', [
      programId,
      startDate,
      endDate
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error generating training completion report',
      error: error.message
    });
  }
});

/**
 * @swagger
 * components:
 *   schemas:
 *     TrainingProgram:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *         programName:
 *           type: string
 *         description:
 *           type: string
 *         category:
 *           type: string
 *         startDate:
 *           type: string
 *           format: date
 *         endDate:
 *           type: string
 *           format: date
 *         maxParticipants:
 *           type: integer
 *         enrolledCount:
 *           type: integer
 *         status:
 *           type: string
 *         trainerName:
 *           type: string
 *         location:
 *           type: string
 *     TrainingProgramDetail:
 *       allOf:
 *         - $ref: '#/components/schemas/TrainingProgram'
 *         - type: object
 *           properties:
 *             prerequisites:
 *               type: string
 *             objectives:
 *               type: string
 *             createdBy:
 *               type: string
 *             createdDate:
 *               type: string
 *               format: date
 *             enrollments:
 *               type: array
 *               items:
 *                 $ref: '#/components/schemas/TrainingEnrollment'
 *     TrainingEnrollment:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *         employeeName:
 *           type: string
 *         employeeEmail:
 *           type: string
 *         enrollmentDate:
 *           type: string
 *           format: date
 *         status:
 *           type: string
 *         completionDate:
 *           type: string
 *           format: date
 *         grade:
 *           type: string
 *         certificateIssued:
 *           type: boolean
 */

module.exports = router;
