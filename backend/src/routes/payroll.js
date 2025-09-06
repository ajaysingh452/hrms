const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const payrollController = require('../controllers/payrollController');

const router = express.Router();

// Apply basic auth to all payroll routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Payroll
 *   description: Payroll management endpoints
 */

/**
 * @swagger
 * components:
 *   schemas:
 *     PayrollRecord:
 *       type: object
 *       required:
 *         - employee_id
 *         - month
 *         - year
 *       properties:
 *         id:
 *           type: integer
 *           description: The auto-generated id of the payroll record
 *         employee_id:
 *           type: integer
 *           description: ID of the employee
 *         month:
 *           type: integer
 *           minimum: 1
 *           maximum: 12
 *           description: Payroll month (1-12)
 *         year:
 *           type: integer
 *           description: Payroll year
 *         basic_salary:
 *           type: number
 *           description: Basic salary amount
 *         overtime_hours:
 *           type: number
 *           description: Overtime hours worked
 *         overtime_pay:
 *           type: number
 *           description: Overtime payment amount
 *         bonus:
 *           type: number
 *           description: Bonus amount
 *         deductions:
 *           type: object
 *           description: Deductions in JSON format
 *         gross_salary:
 *           type: number
 *           description: Gross salary amount
 *         net_salary:
 *           type: number
 *           description: Net salary after deductions
 *         status:
 *           type: string
 *           enum: [Draft, Approved, Paid]
 *           description: Payroll status
 *         processed_date:
 *           type: string
 *           format: date-time
 *         created_at:
 *           type: string
 *           format: date-time
 *         updated_at:
 *           type: string
 *           format: date-time
 */

/**
 * @swagger
 * /payroll/generate:
 *   post:
 *     summary: Generate payroll for specified period
 *     tags: [Payroll]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - month
 *               - year
 *             properties:
 *               month:
 *                 type: integer
 *                 minimum: 1
 *                 maximum: 12
 *                 description: Month (1-12)
 *               year:
 *                 type: integer
 *                 description: Year
 *               department_id:
 *                 type: integer
 *                 description: Optional department ID filter
 *     responses:
 *       200:
 *         description: Payroll generated successfully
 *       400:
 *         description: Bad request
 */
router.post('/generate', payrollController.generatePayroll);

/**
 * @swagger
 * /payroll:
 *   get:
 *     summary: Get payroll records
 *     tags: [Payroll]
 *     parameters:
 *       - in: query
 *         name: employee_id
 *         schema:
 *           type: integer
 *         description: Filter by employee ID
 *       - in: query
 *         name: month
 *         schema:
 *           type: integer
 *           minimum: 1
 *           maximum: 12
 *         description: Filter by month
 *       - in: query
 *         name: year
 *         schema:
 *           type: integer
 *         description: Filter by year
 *       - in: query
 *         name: department_id
 *         schema:
 *           type: integer
 *         description: Filter by department ID
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *           default: 1
 *         description: Page number for pagination
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 10
 *         description: Number of items per page
 *     responses:
 *       200:
 *         description: List of payroll records
 */
router.get('/', payrollController.getPayrollRecords);

/**
 * @swagger
 * /payroll/{id}:
 *   get:
 *     summary: Get payroll record by ID
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Payroll record ID
 *     responses:
 *       200:
 *         description: Payroll record details
 *       404:
 *         description: Payroll record not found
 */
router.get('/:id', payrollController.getPayrollRecordById);

/**
 * @swagger
 * /payroll/{id}:
 *   put:
 *     summary: Update payroll record
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Payroll record ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               overtime_hours:
 *                 type: number
 *                 description: Overtime hours worked
 *               bonus:
 *                 type: number
 *                 description: Bonus amount
 *               deductions:
 *                 type: object
 *                 description: Deductions in JSON format
 *               status:
 *                 type: string
 *                 enum: [Draft, Approved, Paid]
 *                 description: Payroll status
 *     responses:
 *       200:
 *         description: Payroll record updated successfully
 *       400:
 *         description: Bad request
 *       404:
 *         description: Payroll record not found
 */
router.put('/:id', payrollController.updatePayrollRecord);

/**
 * @swagger
 * /payroll/{id}:
 *   delete:
 *     summary: Delete payroll record
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Payroll record ID
 *     responses:
 *       200:
 *         description: Payroll record deleted successfully
 *       404:
 *         description: Payroll record not found
 */
router.delete('/:id', payrollController.deletePayrollRecord);

/**
 * @swagger
 * /payroll/{id}/process:
 *   post:
 *     summary: Process payroll record (approve/finalize)
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Payroll record ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - action
 *             properties:
 *               action:
 *                 type: string
 *                 enum: [approve, finalize]
 *                 description: Action to perform (approve or finalize)
 *     responses:
 *       200:
 *         description: Payroll processed successfully
 *       400:
 *         description: Bad request
 */
router.post('/:id/process', payrollController.processPayroll);

/**
 * @swagger
 * /payroll/summary:
 *   get:
 *     summary: Get payroll summary
 *     tags: [Payroll]
 *     parameters:
 *       - in: query
 *         name: month
 *         required: true
 *         schema:
 *           type: integer
 *           minimum: 1
 *           maximum: 12
 *         description: Month (1-12)
 *       - in: query
 *         name: year
 *         required: true
 *         schema:
 *           type: integer
 *         description: Year
 *       - in: query
 *         name: department_id
 *         schema:
 *           type: integer
 *         description: Optional department ID filter
 *     responses:
 *       200:
 *         description: Payroll summary
 *       400:
 *         description: Bad request
 */
router.get('/summary', payrollController.getPayrollSummary);

/**
 * @swagger
 * /payroll/{id}/payslip:
 *   get:
 *     summary: Get payslip for payroll record
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Payroll record ID
 *     responses:
 *       200:
 *         description: Payslip details
 *       404:
 *         description: Payslip not found
 */
router.get('/:id/payslip', payrollController.getPayrollRecordById);

/**
 * @swagger
 * /payroll/employee/{employee_id}/payslip/{month}/{year}:
 *   get:
 *     summary: Get employee payslip by month/year
 *     tags: [Payroll]
 *     parameters:
 *       - in: path
 *         name: employee_id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Employee ID
 *       - in: path
 *         name: month
 *         required: true
 *         schema:
 *           type: integer
 *           minimum: 1
 *           maximum: 12
 *         description: Month (1-12)
 *       - in: path
 *         name: year
 *         required: true
 *         schema:
 *           type: integer
 *         description: Year
 *     responses:
 *       200:
 *         description: Employee payslip
 *       404:
 *         description: Payslip not found
 */
router.get('/employee/:employee_id/payslip/:month/:year', payrollController.getEmployeePayslip);

module.exports = router;
