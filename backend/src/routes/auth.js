const express = require('express');
const bcrypt = require('bcryptjs');
const Employee = require('../models/Employee');

const router = express.Router();

/**
 * @swagger
 * components:
 *   schemas:
 *     LoginRequest:
 *       type: object
 *       required:
 *         - username
 *         - password
 *       properties:
 *         username:
 *           type: string
 *         password:
 *           type: string
 *     LoginResponse:
 *       type: object
 *       properties:
 *         success:
 *           type: boolean
 *         message:
 *           type: string
 *         user:
 *           type: object
 */

/**
 * @swagger
 * /auth/login:
 *   post:
 *     summary: User login (for frontend forms)
 *     tags: [Authentication]
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             $ref: '#/components/schemas/LoginRequest'
 *     responses:
 *       200:
 *         description: Login successful
 *         content:
 *           application/json:
 *             schema:
 *               $ref: '#/components/schemas/LoginResponse'
 *       401:
 *         description: Invalid credentials
 */
router.post('/login', async (req, res) => {
  try {
    const { username, password } = req.body;
    
    // Basic validation
    if (!username || !password) {
      return res.status(400).json({
        success: false,
        message: 'Username and password are required'
      });
    }
    
    // Check if credentials match environment variables
    const validUsername = process.env.BASIC_AUTH_USERNAME || 'admin';
    const validPassword = process.env.BASIC_AUTH_PASSWORD || 'password';
    
    if (username === validUsername && password === validPassword) {
      // Set session or create a simple token for frontend
      const sessionToken = Buffer.from(`${username}:${password}`).toString('base64');
      
      res.json({
        success: true,
        message: 'Login successful',
        user: {
          username: username,
          role: 'admin'
        },
        token: sessionToken // For frontend to store and use in subsequent requests
      });
    } else {
      res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Login error',
      error: error.message
    });
  }
});

/**
 * @swagger
 * /auth/logout:
 *   post:
 *     summary: User logout
 *     tags: [Authentication]
 *     responses:
 *       200:
 *         description: Logout successful
 */
router.post('/logout', (req, res) => {
  // In basic auth, we don't maintain server-side sessions
  // This is mainly for frontend to handle logout
  res.json({
    success: true,
    message: 'Logout successful'
  });
});

/**
 * @swagger
 * /auth/profile:
 *   get:
 *     summary: Get current user profile
 *     tags: [Authentication]
 *     security:
 *       - basicAuth: []
 *     responses:
 *       200:
 *         description: Current user profile
 *       401:
 *         description: Unauthorized
 */
router.get('/profile', (req, res) => {
  // Extract basic auth credentials
  const authHeader = req.headers.authorization;
  
  if (!authHeader || !authHeader.startsWith('Basic ')) {
    return res.status(401).json({
      success: false,
      message: 'Authorization header required'
    });
  }
  
  try {
    const base64Credentials = authHeader.split(' ')[1];
    const credentials = Buffer.from(base64Credentials, 'base64').toString('ascii');
    const [username, password] = credentials.split(':');
    
    const validUsername = process.env.BASIC_AUTH_USERNAME || 'admin';
    const validPassword = process.env.BASIC_AUTH_PASSWORD || 'password';
    
    if (username === validUsername && password === validPassword) {
      res.json({
        success: true,
        user: {
          username: username,
          role: 'admin',
          loginTime: new Date().toISOString()
        }
      });
    } else {
      res.status(401).json({
        success: false,
        message: 'Invalid credentials'
      });
    }
  } catch (error) {
    res.status(401).json({
      success: false,
      message: 'Invalid authorization header'
    });
  }
});

/**
 * @swagger
 * /auth/validate:
 *   get:
 *     summary: Validate authentication
 *     tags: [Authentication]
 *     security:
 *       - basicAuth: []
 *     responses:
 *       200:
 *         description: Authentication valid
 *       401:
 *         description: Authentication invalid
 */
router.get('/validate', (req, res) => {
  // This route is protected by basic auth middleware in server.js
  res.json({
    success: true,
    message: 'Authentication valid',
    timestamp: new Date().toISOString()
  });
});

module.exports = router;
