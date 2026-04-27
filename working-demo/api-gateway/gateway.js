const express = require('express');
const { createProxyMiddleware } = require('http-proxy-middleware');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');

const app = express();
const PORT = process.env.PORT || 8080;

// Middleware
app.use(helmet());
app.use(cors());
app.use(morgan('combined'));
app.use(express.json());

// Service URLs
const services = {
  userService: process.env.USER_SERVICE_URL || 'http://user-service:3001',
  productService: process.env.PRODUCT_SERVICE_URL || 'http://product-service:3002',
  orderService: process.env.ORDER_SERVICE_URL || 'http://order-service:3003'
};

// Health check endpoint
app.get('/health', (req, res) => {
  res.status(200).json({ 
    status: 'UP', 
    service: 'api-gateway',
    timestamp: new Date().toISOString()
  });
});

// Proxy middleware configurations
const userProxy = createProxyMiddleware({
  target: services.userService,
  changeOrigin: true,
  pathRewrite: {
    '^/api/users': '/users',
    '^/api/users/health': '/health'
  },
  onError: (err, req, res) => {
    console.error('User Service Error:', err.message);
    res.status(503).json({ error: 'User Service unavailable' });
  }
});

const productProxy = createProxyMiddleware({
  target: services.productService,
  changeOrigin: true,
  pathRewrite: {
    '^/api/products': '/products',
    '^/api/products/health': '/health'
  },
  onError: (err, req, res) => {
    console.error('Product Service Error:', err.message);
    res.status(503).json({ error: 'Product Service unavailable' });
  }
});

const orderProxy = createProxyMiddleware({
  target: services.orderService,
  changeOrigin: true,
  pathRewrite: {
    '^/api/orders': '/api/orders',
    '^/api/orders/health': '/health'
  },
  onError: (err, req, res) => {
    console.error('Order Service Error:', err.message);
    res.status(503).json({ error: 'Order Service unavailable' });
  }
});

// Route requests to appropriate services
app.use('/api/users', userProxy);
app.use('/api/products', productProxy);
app.use('/api/orders', orderProxy);

// Service health endpoints
app.get('/health/services', async (req, res) => {
  const healthChecks = await Promise.allSettled([
    fetch(`${services.userService}/health`),
    fetch(`${services.productService}/health`),
    fetch(`${services.orderService}/health`)
  ]);

  const servicesHealth = {
    userService: healthChecks[0].status === 'fulfilled' ? 'UP' : 'DOWN',
    productService: healthChecks[1].status === 'fulfilled' ? 'UP' : 'DOWN',
    orderService: healthChecks[2].status === 'fulfilled' ? 'UP' : 'DOWN'
  };

  res.json({
    gateway: 'UP',
    services: servicesHealth,
    timestamp: new Date().toISOString()
  });
});

// API documentation endpoint
app.get('/api/docs', (req, res) => {
  res.json({
    title: 'Microservices API Gateway',
    version: '1.0.0',
    endpoints: {
      users: {
        base: '/api/users',
        methods: ['GET', 'POST', 'PUT', 'DELETE'],
        description: 'User management operations'
      },
      products: {
        base: '/api/products',
        methods: ['GET', 'POST', 'PUT', 'DELETE'],
        description: 'Product management operations'
      },
      orders: {
        base: '/api/orders',
        methods: ['GET', 'POST', 'PUT', 'DELETE'],
        description: 'Order management operations'
      }
    }
  });
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Something went wrong in the gateway!' });
});

// 404 handler
app.use('*', (req, res) => {
  res.status(404).json({ 
    error: 'Endpoint not found',
    availableEndpoints: ['/health', '/api/docs', '/api/users/*', '/api/products/*', '/api/orders/*']
  });
});

app.listen(PORT, () => {
  console.log(`API Gateway running on port ${PORT}`);
  console.log(`User Service: ${services.userService}`);
  console.log(`Product Service: ${services.productService}`);
  console.log(`Order Service: ${services.orderService}`);
});
