import express from 'express';
import { createLogger } from '../utils/logger.js';
import {
  getAsset,
  getMember,
  createInstantPayment
} from './blockchainService.js';

const router = express.Router();
const logger = createLogger('BlockchainRouter');

/**
 * GET /api/blockchain/asset/:id
 * Get asset information
 */
router.get('/asset/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const asset = await getAsset(id);

    res.json({
      success: true,
      asset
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
 * GET /api/blockchain/member/:address
 * Get member information
 */
router.get('/member/:address', async (req, res) => {
  try {
    const { address } = req.params;
    const member = await getMember(address);

    res.json({
      success: true,
      member
    });

  } catch (error) {
    logger.error('Get member error:', error);
    res.status(500).json({
      error: 'Failed to get member',
      message: error.message
    });
  }
});

/**
 * POST /api/blockchain/payment
 * Create instant payment
 */
router.post('/payment', async (req, res) => {
  try {
    const { payee, amount, reference } = req.body;

    if (!payee || !amount) {
      return res.status(400).json({
        error: 'Missing required fields',
        required: ['payee', 'amount']
      });
    }

    const result = await createInstantPayment(
      payee,
      amount,
      reference || 'Payment'
    );

    res.json({
      success: true,
      ...result
    });

  } catch (error) {
    logger.error('Payment error:', error);
    res.status(500).json({
      error: 'Failed to create payment',
      message: error.message
    });
  }
});

export default router;
