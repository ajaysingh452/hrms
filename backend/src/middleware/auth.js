const basicAuth = require('express-basic-auth');

const basicAuthMiddleware = basicAuth({
  users: { 
    [process.env.BASIC_AUTH_USERNAME || 'admin']: process.env.BASIC_AUTH_PASSWORD || 'password'
  },
  challenge: true,
  realm: 'HRMS System',
  unauthorizedResponse: (req) => {
    return {
      error: 'Unauthorized',
      message: 'Invalid credentials',
      timestamp: new Date().toISOString()
    };
  }
});

// Custom middleware for API documentation access
const apiDocsAuth = basicAuth({
  users: { 
    [process.env.BASIC_AUTH_USERNAME || 'admin']: process.env.BASIC_AUTH_PASSWORD || 'password'
  },
  challenge: true,
  realm: 'HRMS API Documentation'
});

module.exports = {
  basicAuthMiddleware,
  apiDocsAuth
};
