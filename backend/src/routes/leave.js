const express = require('express');
const { body } = require('express-validator');
const {
  getLeaveApplications,
  applyLeave,
  approveLeave,
  rejectLeave,
  getLeaveBalance,
  getLeaveById,
  cancelLeave
} = require('../controllers/leaveController');
const { basicAuthMiddleware } = require('../middleware/auth');

const router = express.Router();

// Apply basic auth to all leave routes
router.use(basicAuthMiddleware);

// Validation rules for leave application
const leaveValidation = [
  body('employeeId').isUUID().withMessage('Valid employee ID is required'),
  body('leaveType').isIn(['CL', 'SL', 'PL', 'ML', 'LWP', 'Other']).withMessage('Valid leave type is required'),
  body('startDate').isISO8601().withMessage('Valid start date is required'),
  body('endDate').isISO8601().withMessage('Valid end date is required'),
  body('reason').notEmpty().trim().withMessage('Reason is required')
];

/**
 * @swagger
 * tags:
 *   name: Leave
 *   description: Leave management endpoints
 */

/**
 * @swagger
 * components:
 *   schemas:
 *     LeaveApplication:
 *       type: object
 *       required:
 *         - employeeId
 *         - leaveType
 *         - startDate
 *         - endDate
 *         - reason
 *       properties:
 *         employeeId:
 *           type: string
 *           format: uuid
 *         leaveType:
 *           type: string
 *           enum: [CL, SL, PL, ML, LWP, Other]
 *         startDate:
 *           type: string
 *           format: date
 *         endDate:
 *           type: string
 *           format: date
 *         reason:
 *           type: string
 *         isHalfDay:
 *           type: boolean
 *         halfDaySession:
 *           type: string
 *           enum: [First Half, Second Half]
 *         contactNumber:
 *           type: string
 *         emergencyContact:
 *           type: string
 */

/**
 * @swagger
 * /leave:
 *   get:
 *     summary: Get all leave applications
 *     tags: [Leave]
 *     parameters:
 *       - in: query
 *         name: employeeId
 *         schema:
 *           type: string
 *           format: uuid
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [Pending, Approved, Rejected, Cancelled]
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *     responses:
 *       200:
 *         description: List of leave applications
 */
router.get('/', getLeaveApplications);

/**
 * @swagger
 * /leave:
 *   post:
 *     summary: Apply for leave
 *     tags: [Leave]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             $ref: '#/components/schemas/LeaveApplication'
 *     responses:
 *       201:
 *         description: Leave application submitted successfully
 *       400:
 *         description: Validation error or insufficient leave balance
 */
router.post('/', leaveValidation, applyLeave);

/**
 * @swagger
 * /leave/{id}:
 *   get:
 *     summary: Get leave application by ID
 *     tags: [Leave]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *     responses:
 *       200:
 *         description: Leave application details
 *       404:
 *         description: Leave application not found
 */
router.get('/:id', getLeaveById);

/**
 * @swagger
 * /leave/{id}/approve:
 *   put:
 *     summary: Approve leave application
 *     tags: [Leave]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - approvedBy
 *             properties:
 *               approvedBy:
 *                 type: string
 *                 format: uuid
 *     responses:
 *       200:
 *         description: Leave approved successfully
 *       404:
 *         description: Leave application not found
 */
router.put('/:id/approve', approveLeave);

/**
 * @swagger
 * /leave/{id}/reject:
 *   put:
 *     summary: Reject leave application
 *     tags: [Leave]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - approvedBy
 *             properties:
 *               approvedBy:
 *                 type: string
 *                 format: uuid
 *               rejectionReason:
 *                 type: string
 *     responses:
 *       200:
 *         description: Leave rejected successfully
 *       404:
 *         description: Leave application not found
 */
router.put('/:id/reject', rejectLeave);

/**
 * @swagger
 * /leave/{id}/cancel:
 *   put:
 *     summary: Cancel leave application
 *     tags: [Leave]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *     responses:
 *       200:
 *         description: Leave cancelled successfully
 *       400:
 *         description: Leave cannot be cancelled
 */
router.put('/:id/cancel', cancelLeave);

/**
 * @swagger
 * /leave/balance/{employeeId}:
 *   get:
 *     summary: Get leave balance for employee
 *     tags: [Leave]
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *       - in: query
 *         name: year
 *         schema:
 *           type: integer
 *     responses:
 *       200:
 *         description: Leave balance details
 */
router.get('/balance/:employeeId', getLeaveBalance);

module.exports = router;
