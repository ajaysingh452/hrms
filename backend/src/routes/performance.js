const express = require('express');
const { basicAuthMiddleware } = require('../middleware/auth');
const performanceController = require('../controllers/performanceController');

const router = express.Router();

// Apply basic auth to all performance routes
router.use(basicAuthMiddleware);

/**
 * @swagger
 * tags:
 *   name: Performance
 *   description: Performance management endpoints
 */

/**
 * @swagger
 * components:
 *   schemas:
 *     PerformanceReview:
 *       type: object
 *       required:
 *         - employee_id
 *         - reviewer_id
 *         - review_period
 *         - review_type
 *       properties:
 *         id:
 *           type: integer
 *           description: The auto-generated id of the performance review
 *         employee_id:
 *           type: integer
 *           description: ID of the employee being reviewed
 *         reviewer_id:
 *           type: integer
 *           description: ID of the reviewer
 *         review_period:
 *           type: string
 *           description: Review period (e.g., Q1 2024, 2024)
 *         review_type:
 *           type: string
 *           enum: [Quarterly, Annual, Mid-Year, Probation]
 *           description: Type of performance review
 *         goals:
 *           type: object
 *           description: Employee goals in JSON format
 *         achievements:
 *           type: object
 *           description: Employee achievements in JSON format
 *         areas_for_improvement:
 *           type: object
 *           description: Areas for improvement in JSON format
 *         overall_rating:
 *           type: number
 *           minimum: 1
 *           maximum: 5
 *           description: Overall performance rating (1-5)
 *         comments:
 *           type: string
 *           description: Reviewer comments
 *         status:
 *           type: string
 *           enum: [Draft, In Progress, Completed, Approved]
 *           description: Review status
 *         created_at:
 *           type: string
 *           format: date-time
 *         updated_at:
 *           type: string
 *           format: date-time
 */

/**
 * @swagger
 * /performance:
 *   get:
 *     summary: Get performance reviews
 *     tags: [Performance]
 *     parameters:
 *       - in: query
 *         name: employee_id
 *         schema:
 *           type: integer
 *         description: Filter by employee ID
 *       - in: query
 *         name: review_period
 *         schema:
 *           type: string
 *         description: Filter by review period
 *       - in: query
 *         name: status
 *         schema:
 *           type: string
 *           enum: [Draft, In Progress, Completed, Approved]
 *         description: Filter by status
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
 *         description: List of performance reviews
 */
router.get('/', performanceController.getPerformanceReviews);

/**
 * @swagger
 * /performance:
 *   post:
 *     summary: Create a new performance review
 *     tags: [Performance]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required:
 *               - employee_id
 *               - reviewer_id
 *               - review_period
 *               - review_type
 *             properties:
 *               employee_id:
 *                 type: integer
 *                 description: ID of the employee being reviewed
 *               reviewer_id:
 *                 type: integer
 *                 description: ID of the reviewer
 *               review_period:
 *                 type: string
 *                 description: Review period (e.g., Q1 2024, 2024)
 *               review_type:
 *                 type: string
 *                 enum: [Quarterly, Annual, Mid-Year, Probation]
 *                 description: Type of performance review
 *               goals:
 *                 type: object
 *                 description: Employee goals in JSON format
 *               achievements:
 *                 type: object
 *                 description: Employee achievements in JSON format
 *               areas_for_improvement:
 *                 type: object
 *                 description: Areas for improvement in JSON format
 *               overall_rating:
 *                 type: number
 *                 minimum: 1
 *                 maximum: 5
 *                 description: Overall performance rating (1-5)
 *               comments:
 *                 type: string
 *                 description: Reviewer comments
 *     responses:
 *       201:
 *         description: Performance review created successfully
 *       400:
 *         description: Bad request
 */
router.post('/', performanceController.createPerformanceReview);

/**
 * @swagger
 * /performance/{id}:
 *   get:
 *     summary: Get performance review by ID
 *     tags: [Performance]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Performance review ID
 *     responses:
 *       200:
 *         description: Performance review details
 *       404:
 *         description: Performance review not found
 */
router.get('/:id', performanceController.getPerformanceReviewById);

/**
 * @swagger
 * /performance/{id}:
 *   put:
 *     summary: Update performance review
 *     tags: [Performance]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Performance review ID
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               goals:
 *                 type: object
 *                 description: Employee goals in JSON format
 *               achievements:
 *                 type: object
 *                 description: Employee achievements in JSON format
 *               areas_for_improvement:
 *                 type: object
 *                 description: Areas for improvement in JSON format
 *               overall_rating:
 *                 type: number
 *                 minimum: 1
 *                 maximum: 5
 *                 description: Overall performance rating (1-5)
 *               comments:
 *                 type: string
 *                 description: Reviewer comments
 *               status:
 *                 type: string
 *                 enum: [Draft, In Progress, Completed, Approved]
 *                 description: Review status
 *     responses:
 *       200:
 *         description: Performance review updated successfully
 *       400:
 *         description: Bad request
 *       404:
 *         description: Performance review not found
 */
router.put('/:id', performanceController.updatePerformanceReview);

/**
 * @swagger
 * /performance/{id}:
 *   delete:
 *     summary: Delete performance review
 *     tags: [Performance]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Performance review ID
 *     responses:
 *       200:
 *         description: Performance review deleted successfully
 *       404:
 *         description: Performance review not found
 */
router.delete('/:id', performanceController.deletePerformanceReview);

/**
 * @swagger
 * /performance/employee/{employee_id}/summary:
 *   get:
 *     summary: Get employee performance summary
 *     tags: [Performance]
 *     parameters:
 *       - in: path
 *         name: employee_id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Employee ID
 *     responses:
 *       200:
 *         description: Employee performance summary
 */
router.get('/employee/:employee_id/summary', performanceController.getEmployeePerformanceSummary);

/**
 * @swagger
 * /performance/analytics:
 *   get:
 *     summary: Get performance analytics
 *     tags: [Performance]
 *     parameters:
 *       - in: query
 *         name: department_id
 *         schema:
 *           type: integer
 *         description: Filter by department ID
 *       - in: query
 *         name: start_date
 *         schema:
 *           type: string
 *           format: date
 *         description: Start date for analytics
 *       - in: query
 *         name: end_date
 *         schema:
 *           type: string
 *           format: date
 *         description: End date for analytics
 *     responses:
 *       200:
 *         description: Performance analytics data
 */
router.get('/analytics', performanceController.getPerformanceAnalytics);

module.exports = router;
