const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const { dbUtils } = require('../config/database');

const router = express.Router();

// Apply basic auth to all recruitment routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Recruitment
 *   description: Recruitment management and job posting endpoints
 */

/**
 * @swagger
 * /api/recruitment/jobs:
 *   get:
 *     summary: Get all job postings with filtering and pagination
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [active, closed, draft]
 *         description: Filter by job status
 *       - in: query
 *         name: department
 *         schema:
 *           type: string
 *         description: Filter by department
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
 *         description: List of job postings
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
 *                     $ref: '#/components/schemas/JobPosting'
 */
router.get('/jobs', async (req, res) => {
  try {
    const { status, department, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_job_postings', [
      status,
      department,
      parseInt(page),
      parseInt(limit)
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching job postings',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/jobs/{jobId}:
 *   get:
 *     summary: Get specific job posting details
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: jobId
 *         required: true
 *         schema:
 *           type: string
 *         description: Job posting ID
 *     responses:
 *       200:
 *         description: Job posting details
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 success:
 *                   type: boolean
 *                 data:
 *                   $ref: '#/components/schemas/JobPostingDetail'
 */
router.get('/jobs/:jobId', async (req, res) => {
  try {
    const { jobId } = req.params;
    
    const result = await dbUtils.callStoredProcedure('sp_get_job_posting_detail', [jobId]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching job posting details',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/jobs:
 *   post:
 *     summary: Create a new job posting
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - jobTitle
 *               - departmentId
 *               - jobDescription
 *               - requirements
 *               - location
 *               - employmentType
 *               - experienceLevel
 *               - salaryRange
 *             properties:
 *               jobTitle:
 *                 type: string
 *                 description: Job title
 *               departmentId:
 *                 type: string
 *                 description: Department ID
 *               jobDescription:
 *                 type: string
 *                 description: Job description
 *               requirements:
 *                 type: string
 *                 description: Job requirements
 *               location:
 *                 type: string
 *                 description: Job location
 *               employmentType:
 *                 type: string
 *                 enum: [full-time, part-time, contract, temporary]
 *               experienceLevel:
 *                 type: string
 *                 enum: [entry, mid, senior, executive]
 *               salaryRange:
 *                 type: string
 *                 description: Salary range
 *               applicationDeadline:
 *                 type: string
 *                 format: date
 *               postedBy:
 *                 type: string
 *                 description: Employee ID who posted the job
 *     responses:
 *       201:
 *         description: Job posting created successfully
 */
router.post('/jobs', async (req, res) => {
  try {
    const {
      jobTitle,
      departmentId,
      jobDescription,
      requirements,
      location,
      employmentType,
      experienceLevel,
      salaryRange,
      applicationDeadline,
      postedBy
    } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_create_job_posting', [
      jobTitle,
      departmentId,
      jobDescription,
      requirements,
      location,
      employmentType,
      experienceLevel,
      salaryRange,
      applicationDeadline,
      postedBy
    ]);
    
    if (result.success) {
      res.status(201).json(result);
    } else {
      res.status(400).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error creating job posting',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/jobs/{jobId}/status:
 *   put:
 *     summary: Update job posting status
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: jobId
 *         required: true
 *         schema:
 *           type: string
 *         description: Job posting ID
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
 *                 enum: [active, closed, draft]
 *               updatedBy:
 *                 type: string
 *                 description: Employee ID who updated the status
 *     responses:
 *       200:
 *         description: Job status updated successfully
 */
router.put('/jobs/:jobId/status', async (req, res) => {
  try {
    const { jobId } = req.params;
    const { status, updatedBy } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_update_job_status', [
      jobId,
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
      message: 'Error updating job status',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/applications:
 *   get:
 *     summary: Get all job applications with filtering
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: query
 *         name: jobId
 *         schema:
 *           type: string
 *         description: Filter by job posting ID
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [applied, under-review, shortlisted, interviewed, selected, rejected]
 *         description: Filter by application status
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
 *         description: List of job applications
 */
router.get('/applications', async (req, res) => {
  try {
    const { jobId, status, page = 1, limit = 10 } = req.query;
    
    const result = await dbUtils.callStoredProcedure('sp_get_job_applications', [
      jobId,
      status,
      parseInt(page),
      parseInt(limit)
    ]);
    
    res.json(result);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching job applications',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/applications/{applicationId}:
 *   get:
 *     summary: Get specific job application details
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: applicationId
 *         required: true
 *         schema:
 *           type: string
 *         description: Application ID
 *     responses:
 *       200:
 *         description: Application details
 */
router.get('/applications/:applicationId', async (req, res) => {
  try {
    const { applicationId } = req.params;
    
    const result = await dbUtils.callStoredProcedure('sp_get_application_detail', [applicationId]);
    
    if (result.success) {
      res.json(result);
    } else {
      res.status(404).json(result);
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching application details',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/applications/{applicationId}/status:
 *   put:
 *     summary: Update job application status
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     parameters:
 *       - in: path
 *         name: applicationId
 *         required: true
 *         schema:
 *           type: string
 *         description: Application ID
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
 *                 enum: [applied, under-review, shortlisted, interviewed, selected, rejected]
 *               updatedBy:
 *                 type: string
 *                 description: Employee ID who updated the status
 *               notes:
 *                 type: string
 *                 description: Additional notes about the status change
 *     responses:
 *       200:
 *         description: Application status updated successfully
 */
router.put('/applications/:applicationId/status', async (req, res) => {
  try {
    const { applicationId } = req.params;
    const { status, updatedBy, notes } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_update_application_status', [
      applicationId,
      status,
      updatedBy,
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
      message: 'Error updating application status',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /api/recruitment/interviews:
 *   post:
 *     summary: Schedule an interview for an application
 *     tags: [Recruitment]
 *     security:
 *       - basicAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - applicationId
 *               - interviewDate
 *               - interviewType
 *               - interviewerIds
 *               - scheduledBy
 *             properties:
 *               applicationId:
 *                 type: string
 *                 description: Application ID
 *               interviewDate:
 *                 type: string
 *                 format: date-time
 *                 description: Interview date and time
 *               interviewType:
 *                 type: string
 *                 enum: [phone, video, in-person, technical, hr]
 *               interviewerIds:
 *                 type: array
 *                 items:
 *                   type: string
 *                 description: List of interviewer employee IDs
 *               scheduledBy:
 *                 type: string
 *                 description: Employee ID who scheduled the interview
 *               location:
 *                 type: string
 *                 description: Interview location or meeting link
 *               notes:
 *                 type: string
 *                 description: Additional notes about the interview
 *     responses:
 *       201:
 *         description: Interview scheduled successfully
 */
router.post('/interviews', async (req, res) => {
  try {
    const {
      applicationId,
      interviewDate,
      interviewType,
      interviewerIds,
      scheduledBy,
      location,
      notes
    } = req.body;
    
    const result = await dbUtils.callStoredProcedure('sp_schedule_interview', [
      applicationId,
      interviewDate,
      interviewType,
      JSON.stringify(interviewerIds),
      scheduledBy,
      location,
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
      message: 'Error scheduling interview',
      error: error.message
    });
  }
});

/**
 * @swagger
 * components:
 *   schemas:
 *     JobPosting:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *         jobTitle:
 *           type: string
 *         departmentName:
 *           type: string
 *         location:
 *           type: string
 *         employmentType:
 *           type: string
 *         experienceLevel:
 *           type: string
 *         salaryRange:
 *           type: string
 *         status:
 *           type: string
 *         postedDate:
 *           type: string
 *           format: date
 *         applicationDeadline:
 *           type: string
 *           format: date
 *         applicationCount:
 *           type: integer
 *     JobPostingDetail:
 *       allOf:
 *         - $ref: '#/components/schemas/JobPosting'
 *         - type: object
 *           properties:
 *             jobDescription:
 *               type: string
 *             requirements:
 *               type: string
 *             postedBy:
 *               type: string
 *             applications:
 *               type: array
 *               items:
 *                 $ref: '#/components/schemas/JobApplication'
 *     JobApplication:
 *       type: object
 *       properties:
 *         id:
 *           type: string
 *         candidateName:
 *           type: string
 *         candidateEmail:
 *           type: string
 *         candidatePhone:
 *           type: string
 *         status:
 *           type: string
 *         appliedDate:
 *           type: string
 *           format: date
 *         resumeUrl:
 *           type: string
 *         coverLetter:
 *           type: string
 */

module.exports = router;
