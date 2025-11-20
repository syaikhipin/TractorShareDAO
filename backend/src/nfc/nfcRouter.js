import express from 'express';
import { createLogger } from '../utils/logger.js';
import {
  simulateNFCTap,
  getPendingSessions,
  onNFCEvent
} from './nfcListener.js';
import { getAsset } from '../blockchain/blockchainService.js';

const router = express.Router();
const logger = createLogger('NFCRouter');

/**
 * POST /api/nfc/tap
 * Simulate or trigger an NFC tap event
 */
router.post('/tap', async (req, res) => {
  try {
    const { assetId, userId, userAddress, action } = req.body;

    if (!assetId || !userId || !userAddress || !action) {
      return res.status(400).json({
        error: 'Missing required fields',
        required: ['assetId', 'userId', 'userAddress', 'action']
      });
    }

    if (!['checkout', 'checkin'].includes(action)) {
      return res.status(400).json({
        error: 'Invalid action',
        valid: ['checkout', 'checkin']
      });
    }

    const event = await simulateNFCTap(assetId, userId, userAddress, action);

    res.json({
      success: true,
      event,
      message: `${action} event processed`
    });

  } catch (error) {
    logger.error('NFC tap error:', error);
    res.status(500).json({
      error: 'Failed to process NFC tap',
      message: error.message
    });
  }
});

/**
 * GET /api/nfc/sessions
 * Get all pending sessions
 */
router.get('/sessions', (req, res) => {
  try {
    const sessions = getPendingSessions();
    res.json({
      success: true,
      count: sessions.length,
      sessions
    });
  } catch (error) {
    logger.error('Get sessions error:', error);
    res.status(500).json({
      error: 'Failed to get sessions',
      message: error.message
    });
  }
});

/**
 * GET /api/nfc/asset/:id
 * Get asset details with current session
 */
router.get('/asset/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const asset = await getAsset(id);

    const sessions = getPendingSessions();
    const currentSession = sessions.find(s => s.assetId === id);

    res.json({
      success: true,
      asset,
      currentSession: currentSession || null
    });

  } catch (error) {
    logger.error('Get asset error:', error);
    res.status(500).json({
      error: 'Failed to get asset',
      message: error.message
    });
  }
});

/**
 * GET /api/nfc/events (SSE - Server-Sent Events)
 * Stream real-time NFC events
 */
router.get('/events', (req, res) => {
  res.setHeader('Content-Type', 'text/event-stream');
  res.setHeader('Cache-Control', 'no-cache');
  res.setHeader('Connection', 'keep-alive');

  // Send initial connection message
  res.write('data: {"type":"connected","message":"NFC event stream connected"}\n\n');

  // Listen to NFC events
  const checkoutHandler = (data) => {
    res.write(`data: ${JSON.stringify({ type: 'checkout', ...data })}\n\n`);
  };

  const checkinHandler = (data) => {
    res.write(`data: ${JSON.stringify({ type: 'checkin', ...data })}\n\n`);
  };

  const errorHandler = (data) => {
    res.write(`data: ${JSON.stringify({ type: 'error', ...data })}\n\n`);
  };

  onNFCEvent('checkout', checkoutHandler);
  onNFCEvent('checkin', checkinHandler);
  onNFCEvent('error', errorHandler);

  // Heartbeat
  const heartbeat = setInterval(() => {
    res.write('data: {"type":"heartbeat"}\n\n');
  }, 30000);

  // Cleanup on disconnect
  req.on('close', () => {
    clearInterval(heartbeat);
    logger.info('Client disconnected from NFC event stream');
  });
});

export default router;
