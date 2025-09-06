const express = require('express');
const { body } = require('express-validator');
const {
  getAttendance,
  markAttendance,
  getAttendanceSummary,
  bulkAttendanceUpload
} = require('../controllers/attendanceController');
const { basicAuthMiddleware } = require('../middleware/auth');

const router = express.Router();

// Apply basic auth to all attendance routes
router.use(basicAuthMiddleware);

// Validation rules for attendance
const attendanceValidation = [
  body('employeeId').isUUID().withMessage('Valid employee ID is required'),
  body('date').isISO8601().withMessage('Valid date is required'),
  body('checkInTime').optional().matches(/^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$/).withMessage('Valid check-in time is required'),
  body('checkOutTime').optional().matches(/^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$/).withMessage('Valid check-out time is required'),
  body('status').optional().isIn(['Present', 'Absent', 'Half Day', 'Late', 'Early Exit']),
  body('attendanceType').optional().isIn(['Biometric', 'Manual', 'Remote'])
];

/**
 * @swagger
 * tags:
 *   name: Attendance
 *   description: Attendance management endpoints
 */

/**
 * @swagger
 * components:
 *   schemas:
 *     Attendance:
 *       type: object
 *       required:
 *         - employeeId
 *         - date
 *       properties:
 *         employeeId:
 *           type: string
 *           format: uuid
 *         date:
 *           type: string
 *           format: date
 *         checkInTime:
 *           type: string
 *           format: time
 *         checkOutTime:
 *           type: string
 *           format: time
 *         status:
 *           type: string
 *           enum: [Present, Absent, Half Day, Late, Early Exit]
 *         attendanceType:
 *           type: string
 *           enum: [Biometric, Manual, Remote]
 *         location:
 *           type: string
 *         latitude:
 *           type: number
 *         longitude:
 *           type: number
 *         notes:
 *           type: string
 */

/**
 * @swagger
 * /attendance:
 *   get:
 *     summary: Get attendance records
 *     tags: [Attendance]
 *     parameters:
 *       - in: query
 *         name: employeeId
 *         schema:
 *           type: string
 *           format: uuid
 *       - in: query
 *         name: dateFrom
 *         schema:
 *           type: string
 *           format: date
 *       - in: query
 *         name: dateTo
 *         schema:
 *           type: string
 *           format: date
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
 *         description: List of attendance records
 */
router.get('/', getAttendance);

/**
 * @swagger
 * /attendance:
 *   post:
 *     summary: Mark attendance
 *     tags: [Attendance]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             $ref: '#/components/schemas/Attendance'
 *     responses:
 *       201:
 *         description: Attendance marked successfully
 *       400:
 *         description: Validation error
 */
router.post('/', attendanceValidation, markAttendance);

/**
 * @swagger
 * /attendance/bulk:
 *   post:
 *     summary: Bulk attendance upload
 *     tags: [Attendance]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               attendanceRecords:
 *                 type: array
 *                 items:
 *                   $ref: '#/components/schemas/Attendance'
 *     responses:
 *       200:
 *         description: Bulk upload completed
 */
router.post('/bulk', bulkAttendanceUpload);

/**
 * @swagger
 * /attendance/{employeeId}/summary:
 *   get:
 *     summary: Get attendance summary for employee
 *     tags: [Attendance]
 *     parameters:
 *       - in: path
 *         name: employeeId
 *         required: true
 *         schema:
 *           type: string
 *           format: uuid
 *       - in: query
 *         name: month
 *         schema:
 *           type: integer
 *       - in: query
 *         name: year
 *         schema:
 *           type: integer
 *     responses:
 *       200:
 *         description: Attendance summary
 */
router.get('/:employeeId/summary', getAttendanceSummary);

module.exports = router;
