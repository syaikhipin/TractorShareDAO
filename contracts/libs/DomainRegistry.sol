// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title DomainRegistry
 * @notice Registry for multi-domain asset categories and configurations
 * @dev Enables TractorShare to extend beyond agriculture to multiple industries
 */
contract DomainRegistry is AccessControl {
    bytes32 public constant DOMAIN_ADMIN_ROLE = keccak256("DOMAIN_ADMIN_ROLE");

    enum Domain {
        Agriculture,
        Construction,
        Manufacturing,
        Transportation,
        Medical,
        Logistics,
        Mining,
        Hospitality,
        Custom
    }

    struct DomainConfig {
        string name;
        string description;
        bool active;
        uint256 minHourlyRate;
        uint256 maxHourlyRate;
        uint256 defaultMaintenanceFee; // in basis points (100 = 1%)
        string[] requiredCertifications;
        uint256 registeredAt;
    }

    struct AssetTypeTemplate {
        string name;
        Domain domain;
        string description;
        uint256 suggestedHourlyRate;
        uint256 estimatedLifespanHours;
        string[] maintenanceSchedule;
        bool active;
    }

    mapping(Domain => DomainConfig) public domainConfigs;
    mapping(Domain => bool) public domainEnabled;
    mapping(Domain => uint256) public domainAssetCount;
    mapping(string => AssetTypeTemplate) public assetTypeTemplates;

    string[] public registeredAssetTypes;
    Domain[] public activeDomains;

    event DomainRegistered(Domain indexed domain, string name);
    event DomainEnabled(Domain indexed domain, bool enabled);
    event AssetTypeRegistered(string indexed assetType, Domain domain);
    event DomainConfigUpdated(Domain indexed domain);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(DOMAIN_ADMIN_ROLE, msg.sender);

        // Initialize default domains
        _registerDefaultDomains();
    }

    /**
     * @notice Register a new domain
     * @param domain Domain enum value
     * @param name Domain name
     * @param description Domain description
     * @param minHourlyRate Minimum hourly rate
     * @param maxHourlyRate Maximum hourly rate
     * @param defaultMaintenanceFee Default maintenance fee in basis points
     */
    function registerDomain(
        Domain domain,
        string memory name,
        string memory description,
        uint256 minHourlyRate,
        uint256 maxHourlyRate,
        uint256 defaultMaintenanceFee
    ) external onlyRole(DOMAIN_ADMIN_ROLE) {
        require(!domainEnabled[domain], "Domain already registered");
        require(maxHourlyRate >= minHourlyRate, "Invalid rate range");
        require(defaultMaintenanceFee <= 5000, "Maintenance fee too high"); // Max 50%

        string[] memory emptyCerts;

        domainConfigs[domain] = DomainConfig({
            name: name,
            description: description,
            active: true,
            minHourlyRate: minHourlyRate,
            maxHourlyRate: maxHourlyRate,
            defaultMaintenanceFee: defaultMaintenanceFee,
            requiredCertifications: emptyCerts,
            registeredAt: block.timestamp
        });

        domainEnabled[domain] = true;
        activeDomains.push(domain);

        emit DomainRegistered(domain, name);
    }

    /**
     * @notice Register an asset type template
     * @param assetType Unique identifier for asset type
     * @param domain Domain this asset type belongs to
     * @param name Display name
     * @param description Description
     * @param suggestedHourlyRate Suggested hourly rate
     * @param estimatedLifespanHours Estimated lifespan in hours
     */
    function registerAssetType(
        string memory assetType,
        Domain domain,
        string memory name,
        string memory description,
        uint256 suggestedHourlyRate,
        uint256 estimatedLifespanHours
    ) external onlyRole(DOMAIN_ADMIN_ROLE) {
        require(domainEnabled[domain], "Domain not enabled");
        require(!assetTypeTemplates[assetType].active, "Asset type exists");

        string[] memory emptySchedule;

        assetTypeTemplates[assetType] = AssetTypeTemplate({
            name: name,
            domain: domain,
            description: description,
            suggestedHourlyRate: suggestedHourlyRate,
            estimatedLifespanHours: estimatedLifespanHours,
            maintenanceSchedule: emptySchedule,
            active: true
        });

        registeredAssetTypes.push(assetType);

        emit AssetTypeRegistered(assetType, domain);
    }

    /**
     * @notice Update domain configuration
     * @param domain Domain to update
     * @param minHourlyRate New minimum hourly rate
     * @param maxHourlyRate New maximum hourly rate
     * @param defaultMaintenanceFee New default maintenance fee
     */
    function updateDomainConfig(
        Domain domain,
        uint256 minHourlyRate,
        uint256 maxHourlyRate,
        uint256 defaultMaintenanceFee
    ) external onlyRole(DOMAIN_ADMIN_ROLE) {
        require(domainEnabled[domain], "Domain not enabled");
        require(maxHourlyRate >= minHourlyRate, "Invalid rate range");

        DomainConfig storage config = domainConfigs[domain];
        config.minHourlyRate = minHourlyRate;
        config.maxHourlyRate = maxHourlyRate;
        config.defaultMaintenanceFee = defaultMaintenanceFee;

        emit DomainConfigUpdated(domain);
    }

    /**
     * @notice Enable or disable a domain
     * @param domain Domain to toggle
     * @param enabled Enable or disable
     */
    function setDomainEnabled(Domain domain, bool enabled)
        external
        onlyRole(DEFAULT_ADMIN_ROLE)
    {
        domainEnabled[domain] = enabled;
        domainConfigs[domain].active = enabled;
        emit DomainEnabled(domain, enabled);
    }

    /**
     * @notice Get all active domains
     */
    function getActiveDomains() external view returns (Domain[] memory) {
        return activeDomains;
    }

    /**
     * @notice Get all registered asset types
     */
    function getRegisteredAssetTypes() external view returns (string[] memory) {
        return registeredAssetTypes;
    }

    /**
     * @notice Get asset type template
     * @param assetType Asset type identifier
     */
    function getAssetTypeTemplate(string memory assetType)
        external
        view
        returns (AssetTypeTemplate memory)
    {
        return assetTypeTemplates[assetType];
    }

    /**
     * @notice Check if rate is valid for domain
     * @param domain Domain to check
     * @param rate Rate to validate
     */
    function isValidRateForDomain(Domain domain, uint256 rate)
        external
        view
        returns (bool)
    {
        DomainConfig memory config = domainConfigs[domain];
        return rate >= config.minHourlyRate && rate <= config.maxHourlyRate;
    }

    /**
     * @dev Register default domains
     */
    function _registerDefaultDomains() private {
        // Agriculture
        string[] memory emptyCerts;
        domainConfigs[Domain.Agriculture] = DomainConfig({
            name: "Agriculture",
            description: "Agricultural machinery and equipment",
            active: true,
            minHourlyRate: 0.01 ether,
            maxHourlyRate: 1 ether,
            defaultMaintenanceFee: 1000, // 10%
            requiredCertifications: emptyCerts,
            registeredAt: block.timestamp
        });
        domainEnabled[Domain.Agriculture] = true;
        activeDomains.push(Domain.Agriculture);

        // Construction
        domainConfigs[Domain.Construction] = DomainConfig({
            name: "Construction",
            description: "Construction equipment and machinery",
            active: true,
            minHourlyRate: 0.02 ether,
            maxHourlyRate: 2 ether,
            defaultMaintenanceFee: 1500, // 15%
            requiredCertifications: emptyCerts,
            registeredAt: block.timestamp
        });
        domainEnabled[Domain.Construction] = true;
        activeDomains.push(Domain.Construction);

        // Medical
        domainConfigs[Domain.Medical] = DomainConfig({
            name: "Medical",
            description: "Medical equipment and devices",
            active: true,
            minHourlyRate: 0.05 ether,
            maxHourlyRate: 5 ether,
            defaultMaintenanceFee: 2000, // 20%
            requiredCertifications: emptyCerts,
            registeredAt: block.timestamp
        });
        domainEnabled[Domain.Medical] = true;
        activeDomains.push(Domain.Medical);
    }
}
