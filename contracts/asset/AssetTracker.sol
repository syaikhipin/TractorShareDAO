// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "../interfaces/IAssetTracker.sol";

/**
 * @title AssetTracker
 * @notice Tracks physical asset usage with NFC integration (AgriLINK Module 1)
 * @dev Multi-domain support for various asset categories
 */
contract AssetTracker is IAssetTracker, AccessControl, ReentrancyGuard {
    bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");
    bytes32 public constant DAO_ROLE = keccak256("DAO_ROLE");
    bytes32 public constant NFC_GATEWAY_ROLE = keccak256("NFC_GATEWAY_ROLE");

    uint256 private _nextAssetId;
    mapping(uint256 => Asset) private _assets;
    mapping(address => uint256[]) private _userAssets;
    mapping(uint256 => UsageSession[]) private _assetSessions;
    mapping(address => UsageSession[]) private _userSessions;

    // Multi-domain configuration
    mapping(AssetCategory => uint256) public categoryCount;
    mapping(AssetCategory => bool) public categoryEnabled;

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(OPERATOR_ROLE, msg.sender);

        // Enable all categories by default
        categoryEnabled[AssetCategory.Agriculture] = true;
        categoryEnabled[AssetCategory.Construction] = true;
        categoryEnabled[AssetCategory.Manufacturing] = true;
        categoryEnabled[AssetCategory.Transportation] = true;
        categoryEnabled[AssetCategory.Medical] = true;
        categoryEnabled[AssetCategory.Other] = true;
    }

    /**
     * @notice Register a new asset
     * @param name Asset name
     * @param category Asset category for multi-domain support
     * @param purchasePrice Initial purchase price
     * @param hourlyRate Usage rate per hour
     */
    function registerAsset(
        string memory name,
        AssetCategory category,
        uint256 purchasePrice,
        uint256 hourlyRate
    ) external override onlyRole(OPERATOR_ROLE) returns (uint256 assetId) {
        require(categoryEnabled[category], "Category not enabled");
        require(bytes(name).length > 0, "Name required");
        require(hourlyRate > 0, "Hourly rate must be positive");

        assetId = _nextAssetId++;

        _assets[assetId] = Asset({
            id: assetId,
            name: name,
            category: category,
            status: AssetStatus.Available,
            currentUser: address(0),
            purchasePrice: purchasePrice,
            hourlyRate: hourlyRate,
            totalUsageHours: 0,
            lastCheckInTime: block.timestamp,
            exists: true
        });

        categoryCount[category]++;
        emit AssetRegistered(assetId, name, category, purchasePrice);

        return assetId;
    }

    /**
     * @notice Check out an asset (NFC tap to start)
     * @param assetId Asset ID
     * @param user User address
     */
    function checkOutAsset(uint256 assetId, address user)
        external
        override
        nonReentrant
        onlyRole(NFC_GATEWAY_ROLE)
    {
        Asset storage asset = _assets[assetId];
        require(asset.exists, "Asset does not exist");
        require(asset.status == AssetStatus.Available, "Asset not available");
        require(user != address(0), "Invalid user");

        asset.status = AssetStatus.InUse;
        asset.currentUser = user;

        UsageSession memory session = UsageSession({
            assetId: assetId,
            user: user,
            checkOutTime: block.timestamp,
            checkInTime: 0,
            durationHours: 0,
            cost: 0,
            settled: false
        });

        _assetSessions[assetId].push(session);
        _userSessions[user].push(session);

        emit AssetCheckedOut(assetId, user, block.timestamp);
    }

    /**
     * @notice Check in an asset (NFC tap to stop)
     * @param assetId Asset ID
     */
    function checkInAsset(uint256 assetId)
        external
        override
        nonReentrant
        onlyRole(NFC_GATEWAY_ROLE)
        returns (uint256 duration)
    {
        Asset storage asset = _assets[assetId];
        require(asset.exists, "Asset does not exist");
        require(asset.status == AssetStatus.InUse, "Asset not in use");

        uint256 sessionIndex = _assetSessions[assetId].length - 1;
        UsageSession storage session = _assetSessions[assetId][sessionIndex];

        require(!session.settled, "Session already settled");

        session.checkInTime = block.timestamp;
        duration = (session.checkInTime - session.checkOutTime) / 3600; // Convert to hours
        session.durationHours = duration;
        session.cost = duration * asset.hourlyRate;

        asset.status = AssetStatus.Available;
        asset.currentUser = address(0);
        asset.totalUsageHours += duration;
        asset.lastCheckInTime = block.timestamp;

        // Update user sessions
        for (uint256 i = _userSessions[session.user].length; i > 0; i--) {
            if (_userSessions[session.user][i - 1].checkOutTime == session.checkOutTime &&
                _userSessions[session.user][i - 1].assetId == assetId) {
                _userSessions[session.user][i - 1] = session;
                break;
            }
        }

        emit AssetCheckedIn(assetId, session.user, block.timestamp, duration);

        return duration;
    }

    /**
     * @notice Update asset status
     * @param assetId Asset ID
     * @param newStatus New status
     */
    function updateAssetStatus(uint256 assetId, AssetStatus newStatus)
        external
        override
        onlyRole(OPERATOR_ROLE)
    {
        Asset storage asset = _assets[assetId];
        require(asset.exists, "Asset does not exist");

        AssetStatus oldStatus = asset.status;
        asset.status = newStatus;

        if (newStatus != AssetStatus.InUse) {
            asset.currentUser = address(0);
        }

        emit AssetStatusChanged(assetId, oldStatus, newStatus);
    }

    /**
     * @notice Get asset details
     * @param assetId Asset ID
     */
    function getAsset(uint256 assetId) external view override returns (Asset memory) {
        require(_assets[assetId].exists, "Asset does not exist");
        return _assets[assetId];
    }

    /**
     * @notice Get user sessions
     * @param user User address
     */
    function getUserSessions(address user) external view override returns (UsageSession[] memory) {
        return _userSessions[user];
    }

    /**
     * @notice Get asset sessions
     * @param assetId Asset ID
     */
    function getAssetSessions(uint256 assetId) external view returns (UsageSession[] memory) {
        return _assetSessions[assetId];
    }

    /**
     * @notice Enable/disable asset category
     * @param category Asset category
     * @param enabled Enable or disable
     */
    function setCategoryEnabled(AssetCategory category, bool enabled)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        categoryEnabled[category] = enabled;
    }

    /**
     * @notice Get total number of assets
     */
    function getTotalAssets() external view returns (uint256) {
        return _nextAssetId;
    }

    /**
     * @notice Get assets by category
     * @param category Asset category
     */
    function getAssetsByCategory(AssetCategory category) external view returns (uint256[] memory) {
        uint256[] memory assetIds = new uint256[](categoryCount[category]);
        uint256 index = 0;

        for (uint256 i = 0; i < _nextAssetId; i++) {
            if (_assets[i].exists && _assets[i].category == category) {
                assetIds[index++] = i;
            }
        }

        return assetIds;
    }
}
