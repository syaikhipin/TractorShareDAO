import { ethers } from 'ethers';
import { createLogger } from '../utils/logger.js';
import fs from 'fs';
import path from 'path';

const logger = createLogger('BlockchainService');

let provider;
let wallet;
let assetTrackerContract;
let paymentContract;
let daoContract;

const CONTRACT_ADDRESSES = {
  assetTracker: process.env.ASSET_TRACKER_ADDRESS,
  payment: process.env.X402_PAYMENT_ADDRESS,
  dao: process.env.DAO_ADDRESS
};

/**
 * Initialize blockchain connection
 */
export async function initializeBlockchain() {
  try {
    // Connect to RPC provider
    const rpcUrl = process.env.RPC_URL || 'http://127.0.0.1:8545';
    provider = new ethers.JsonRpcProvider(rpcUrl);

    // Create wallet
    const privateKey = process.env.PRIVATE_KEY;
    if (!privateKey) {
      throw new Error('PRIVATE_KEY not set in environment');
    }
    wallet = new ethers.Wallet(privateKey, provider);

    logger.info('Connected to blockchain', {
      network: await provider.getNetwork(),
      wallet: wallet.address
    });

    // Load contract ABIs and create instances
    await loadContracts();

    return true;
  } catch (error) {
    logger.error('Failed to initialize blockchain:', error);
    throw error;
  }
}

/**
 * Load smart contracts
 */
async function loadContracts() {
  try {
    // Load ABIs from artifacts
    const artifactsPath = path.join(process.cwd(), '../artifacts/contracts');

    // Asset Tracker
    if (CONTRACT_ADDRESSES.assetTracker) {
      const assetTrackerABI = JSON.parse(
        fs.readFileSync(
          path.join(artifactsPath, 'asset/AssetTracker.sol/AssetTracker.json'),
          'utf8'
        )
      ).abi;

      assetTrackerContract = new ethers.Contract(
        CONTRACT_ADDRESSES.assetTracker,
        assetTrackerABI,
        wallet
      );

      logger.info('Asset Tracker contract loaded', {
        address: CONTRACT_ADDRESSES.assetTracker
      });
    }

    // X402 Payment
    if (CONTRACT_ADDRESSES.payment) {
      const paymentABI = JSON.parse(
        fs.readFileSync(
          path.join(artifactsPath, 'payment/X402Payment.sol/X402Payment.json'),
          'utf8'
        )
      ).abi;

      paymentContract = new ethers.Contract(
        CONTRACT_ADDRESSES.payment,
        paymentABI,
        wallet
      );

      logger.info('Payment contract loaded', {
        address: CONTRACT_ADDRESSES.payment
      });
    }

    // DAO
    if (CONTRACT_ADDRESSES.dao) {
      const daoABI = JSON.parse(
        fs.readFileSync(
          path.join(artifactsPath, 'TractorShareDAO.sol/TractorShareDAO.json'),
          'utf8'
        )
      ).abi;

      daoContract = new ethers.Contract(
        CONTRACT_ADDRESSES.dao,
        daoABI,
        wallet
      );

      logger.info('DAO contract loaded', {
        address: CONTRACT_ADDRESSES.dao
      });
    }

  } catch (error) {
    logger.error('Failed to load contracts:', error);
    throw error;
  }
}

/**
 * Check out an asset
 */
export async function checkOutAsset(assetId, userAddress) {
  try {
    logger.info('Checking out asset', { assetId, userAddress });

    const tx = await assetTrackerContract.checkOutAsset(assetId, userAddress);
    const receipt = await tx.wait();

    logger.info('Asset checked out', {
      assetId,
      userAddress,
      txHash: receipt.hash
    });

    return {
      success: true,
      txHash: receipt.hash,
      blockNumber: receipt.blockNumber
    };
  } catch (error) {
    logger.error('Failed to check out asset:', error);
    throw error;
  }
}

/**
 * Check in an asset
 */
export async function checkInAsset(assetId) {
  try {
    logger.info('Checking in asset', { assetId });

    const tx = await assetTrackerContract.checkInAsset(assetId);
    const receipt = await tx.wait();

    // Parse events to get duration
    const event = receipt.logs.find(log => {
      try {
        const parsed = assetTrackerContract.interface.parseLog(log);
        return parsed.name === 'AssetCheckedIn';
      } catch {
        return false;
      }
    });

    let duration = 0;
    if (event) {
      const parsed = assetTrackerContract.interface.parseLog(event);
      duration = parsed.args.duration;
    }

    logger.info('Asset checked in', {
      assetId,
      duration,
      txHash: receipt.hash
    });

    return {
      success: true,
      txHash: receipt.hash,
      blockNumber: receipt.blockNumber,
      duration
    };
  } catch (error) {
    logger.error('Failed to check in asset:', error);
    throw error;
  }
}

/**
 * Get asset details
 */
export async function getAsset(assetId) {
  try {
    const asset = await assetTrackerContract.getAsset(assetId);
    return {
      id: asset.id.toString(),
      name: asset.name,
      category: asset.category,
      status: asset.status,
      currentUser: asset.currentUser,
      purchasePrice: ethers.formatEther(asset.purchasePrice),
      hourlyRate: ethers.formatEther(asset.hourlyRate),
      totalUsageHours: asset.totalUsageHours.toString(),
      lastCheckInTime: new Date(Number(asset.lastCheckInTime) * 1000).toISOString()
    };
  } catch (error) {
    logger.error('Failed to get asset:', error);
    throw error;
  }
}

/**
 * Create instant payment
 */
export async function createInstantPayment(payee, amount, reference) {
  try {
    logger.info('Creating instant payment', { payee, amount, reference });

    const tx = await paymentContract.instantPayment(payee, reference, {
      value: ethers.parseEther(amount.toString())
    });

    const receipt = await tx.wait();

    logger.info('Payment created', {
      payee,
      amount,
      txHash: receipt.hash
    });

    return {
      success: true,
      txHash: receipt.hash,
      blockNumber: receipt.blockNumber
    };
  } catch (error) {
    logger.error('Failed to create payment:', error);
    throw error;
  }
}

/**
 * Get DAO member
 */
export async function getMember(address) {
  try {
    const member = await daoContract.getMember(address);
    return {
      wallet: member.wallet,
      shares: member.shares.toString(),
      joinDate: new Date(Number(member.joinDate) * 1000).toISOString(),
      active: member.active,
      totalUsageHours: member.totalUsageHours.toString(),
      totalPaid: ethers.formatEther(member.totalPaid)
    };
  } catch (error) {
    logger.error('Failed to get member:', error);
    throw error;
  }
}

export function getProvider() {
  return provider;
}

export function getWallet() {
  return wallet;
}

export function getAssetTrackerContract() {
  return assetTrackerContract;
}

export function getPaymentContract() {
  return paymentContract;
}

export function getDAOContract() {
  return daoContract;
}
