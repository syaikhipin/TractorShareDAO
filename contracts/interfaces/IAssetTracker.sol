// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IAssetTracker
 * @notice Interface for tracking physical asset usage via NFC
 * @dev This integrates with AgriLINK Module 1 for verifiable usage tracking
 */
interface IAssetTracker {
    enum AssetStatus {
        Available,
        InUse,
        Maintenance,
        Retired
    }

    enum AssetCategory {
        Agriculture,
        Construction,
        Manufacturing,
        Transportation,
        Medical,
        Other
    }

    struct Asset {
        uint256 id;
        string name;
        AssetCategory category;
        AssetStatus status;
        address currentUser;
        uint256 purchasePrice;
        uint256 hourlyRate;
        uint256 totalUsageHours;
        uint256 lastCheckInTime;
        bool exists;
    }

    struct UsageSession {
        uint256 assetId;
        address user;
        uint256 checkOutTime;
        uint256 checkInTime;
        uint256 durationHours;
        uint256 cost;
        bool settled;
    }

    event AssetRegistered(uint256 indexed assetId, string name, AssetCategory category, uint256 purchasePrice);
    event AssetCheckedOut(uint256 indexed assetId, address indexed user, uint256 timestamp);
    event AssetCheckedIn(uint256 indexed assetId, address indexed user, uint256 timestamp, uint256 duration);
    event AssetStatusChanged(uint256 indexed assetId, AssetStatus oldStatus, AssetStatus newStatus);

    function registerAsset(
        string memory name,
        AssetCategory category,
        uint256 purchasePrice,
        uint256 hourlyRate
    ) external returns (uint256 assetId);

    function checkOutAsset(uint256 assetId, address user) external;
    function checkInAsset(uint256 assetId) external returns (uint256 duration);
    function updateAssetStatus(uint256 assetId, AssetStatus newStatus) external;
    function getAsset(uint256 assetId) external view returns (Asset memory);
    function getUserSessions(address user) external view returns (UsageSession[] memory);
}
