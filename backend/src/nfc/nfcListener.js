import mqtt from 'mqtt';
import { EventEmitter } from 'events';
import { createLogger } from '../utils/logger.js';
import { checkOutAsset, checkInAsset } from '../blockchain/blockchainService.js';

const logger = createLogger('NFCListener');

class NFCEventEmitter extends EventEmitter {}
const nfcEvents = new NFCEventEmitter();

let mqttClient;
const pendingSessions = new Map(); // assetId -> { userAddress, checkOutTime }

/**
 * Start NFC listener
 * Connects to MQTT broker for real-time NFC events
 */
export async function startNFCListener() {
  try {
    const mqttUrl = process.env.MQTT_BROKER_URL || 'mqtt://localhost:1883';
    const topic = process.env.NFC_TOPIC || 'nfc/events';

    logger.info('Connecting to MQTT broker', { url: mqttUrl, topic });

    mqttClient = mqtt.connect(mqttUrl, {
      clientId: `tractorshare-gateway-${Math.random().toString(16).substr(2, 8)}`,
      clean: true,
      reconnectPeriod: 5000
    });

    mqttClient.on('connect', () => {
      logger.info('Connected to MQTT broker');
      mqttClient.subscribe(topic, (err) => {
        if (err) {
          logger.error('Failed to subscribe to topic:', err);
        } else {
          logger.info(`Subscribed to topic: ${topic}`);
        }
      });
    });

    mqttClient.on('message', async (topic, message) => {
      try {
        const data = JSON.parse(message.toString());
        await handleNFCEvent(data);
      } catch (error) {
        logger.error('Failed to process NFC message:', error);
      }
    });

    mqttClient.on('error', (error) => {
      logger.error('MQTT error:', error);
    });

    mqttClient.on('close', () => {
      logger.warn('MQTT connection closed');
    });

    return true;
  } catch (error) {
    logger.error('Failed to start NFC listener:', error);
    throw error;
  }
}

/**
 * Handle NFC event
 * @param {Object} data - NFC event data
 * @param {string} data.assetId - Asset ID
 * @param {string} data.userId - User NFC ID
 * @param {string} data.userAddress - User blockchain address
 * @param {string} data.action - 'checkout' or 'checkin'
 * @param {number} data.timestamp - Unix timestamp
 */
async function handleNFCEvent(data) {
  logger.info('NFC event received', data);

  const { assetId, userId, userAddress, action, timestamp } = data;

  // Validate data
  if (!assetId || !userId || !userAddress || !action) {
    logger.error('Invalid NFC event data', data);
    return;
  }

  try {
    if (action === 'checkout') {
      await handleCheckOut(assetId, userAddress, timestamp);
    } else if (action === 'checkin') {
      await handleCheckIn(assetId, userAddress, timestamp);
    } else {
      logger.error('Unknown action', { action });
    }
  } catch (error) {
    logger.error('Failed to handle NFC event:', error);
    nfcEvents.emit('error', { data, error: error.message });
  }
}

/**
 * Handle check-out event
 */
async function handleCheckOut(assetId, userAddress, timestamp) {
  try {
    // Check if already checked out
    if (pendingSessions.has(assetId)) {
      logger.warn('Asset already checked out', { assetId });
      return;
    }

    // Record check-out on blockchain
    const result = await checkOutAsset(assetId, userAddress);

    // Store pending session
    pendingSessions.set(assetId, {
      userAddress,
      checkOutTime: timestamp || Date.now(),
      txHash: result.txHash
    });

    nfcEvents.emit('checkout', {
      assetId,
      userAddress,
      timestamp,
      txHash: result.txHash
    });

    logger.info('Check-out processed', {
      assetId,
      userAddress,
      txHash: result.txHash
    });

  } catch (error) {
    logger.error('Check-out failed:', error);
    throw error;
  }
}

/**
 * Handle check-in event
 */
async function handleCheckIn(assetId, userAddress, timestamp) {
  try {
    // Verify there's a pending session
    const session = pendingSessions.get(assetId);
    if (!session) {
      logger.warn('No pending session for asset', { assetId });
      return;
    }

    // Verify user matches
    if (session.userAddress.toLowerCase() !== userAddress.toLowerCase()) {
      logger.error('User mismatch', {
        expected: session.userAddress,
        actual: userAddress
      });
      return;
    }

    // Record check-in on blockchain
    const result = await checkInAsset(assetId);

    // Calculate session details
    const duration = timestamp
      ? (timestamp - session.checkOutTime) / 1000
      : result.duration;

    // Remove pending session
    pendingSessions.delete(assetId);

    nfcEvents.emit('checkin', {
      assetId,
      userAddress,
      timestamp,
      duration,
      txHash: result.txHash
    });

    logger.info('Check-in processed', {
      assetId,
      userAddress,
      duration,
      txHash: result.txHash
    });

  } catch (error) {
    logger.error('Check-in failed:', error);
    throw error;
  }
}

/**
 * Simulate NFC tap (for testing)
 */
export async function simulateNFCTap(assetId, userId, userAddress, action) {
  const event = {
    assetId: String(assetId),
    userId,
    userAddress,
    action,
    timestamp: Date.now()
  };

  logger.info('Simulating NFC tap', event);
  await handleNFCEvent(event);

  return event;
}

/**
 * Get pending sessions
 */
export function getPendingSessions() {
  return Array.from(pendingSessions.entries()).map(([assetId, session]) => ({
    assetId,
    ...session
  }));
}

/**
 * Subscribe to NFC events
 */
export function onNFCEvent(event, callback) {
  nfcEvents.on(event, callback);
}

/**
 * Stop NFC listener
 */
export function stopNFCListener() {
  if (mqttClient) {
    mqttClient.end();
    logger.info('NFC listener stopped');
  }
}
