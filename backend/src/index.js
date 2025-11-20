import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import dotenv from 'dotenv';
import { createLogger } from './utils/logger.js';
import nfcRouter from './nfc/nfcRouter.js';
import blockchainRouter from './blockchain/blockchainRouter.js';
import { initializeBlockchain } from './blockchain/blockchainService.js';
import { startNFCListener } from './nfc/nfcListener.js';

dotenv.config();

const app = express();
const logger = createLogger('Main');
const PORT = process.env.PORT || 3001;

// Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Request logging
app.use((req, res, next) => {
  logger.info(`${req.method} ${req.path}`, {
    ip: req.ip,
    userAgent: req.get('user-agent')
  });
  next();
});

// Routes
app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    service: 'TractorShare NFC Gateway',
    version: '1.0.0',
    timestamp: new Date().toISOString()
  });
});

app.use('/api/nfc', nfcRouter);
app.use('/api/blockchain', blockchainRouter);

// Error handling
app.use((err, req, res, next) => {
  logger.error('Unhandled error:', err);
  res.status(500).json({
    error: 'Internal server error',
    message: err.message
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    error: 'Not found',
    path: req.path
  });
});

// Initialize services
async function initialize() {
  try {
    logger.info('Initializing TractorShare NFC Gateway...');

    // Initialize blockchain connection
    await initializeBlockchain();
    logger.info('Blockchain connection established');

    // Start NFC listener
    await startNFCListener();
    logger.info('NFC listener started');

    // Start server
    app.listen(PORT, () => {
      logger.info(`Server running on port ${PORT}`);
      logger.info(`Environment: ${process.env.NODE_ENV || 'development'}`);
    });

  } catch (error) {
    logger.error('Failed to initialize:', error);
    process.exit(1);
  }
}

// Graceful shutdown
process.on('SIGTERM', () => {
  logger.info('SIGTERM received, shutting down gracefully...');
  process.exit(0);
});

process.on('SIGINT', () => {
  logger.info('SIGINT received, shutting down gracefully...');
  process.exit(0);
});

initialize();
