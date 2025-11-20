// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/introspection/ERC165.sol";

/**
 * @title TRUSTCHAINAdapter
 * @notice Adapter contract for interoperability with NGI TRUSTCHAIN ecosystem
 * @dev Provides standard interfaces for integration with other TRUSTCHAIN projects
 */
contract TRUSTCHAINAdapter is ERC165 {

    // TRUSTCHAIN protocol version
    string public constant TRUSTCHAIN_VERSION = "1.0.0";

    // Project metadata
    struct ProjectMetadata {
        string name;
        string version;
        string description;
        string website;
        string documentation;
        bytes32 projectId;
    }

    ProjectMetadata public metadata;

    // Integration registry
    mapping(bytes32 => address) public integrations;
    mapping(bytes32 => bool) public supportedProtocols;

    event IntegrationRegistered(bytes32 indexed protocol, address indexed adapter);
    event IntegrationRemoved(bytes32 indexed protocol);

    constructor(
        string memory _name,
        string memory _version,
        string memory _description
    ) {
        metadata = ProjectMetadata({
            name: _name,
            version: _version,
            description: _description,
            website: "https://tractorshare.io",
            documentation: "https://docs.tractorshare.io",
            projectId: keccak256(abi.encodePacked(_name, block.chainid))
        });

        // Register supported protocols
        _registerProtocol("ERC20");
        _registerProtocol("ERC20_VOTES");
        _registerProtocol("DAO_GOVERNANCE");
        _registerProtocol("X402_PAYMENT");
        _registerProtocol("MQTT_EVENTS");
    }

    /**
     * @notice Register integration with another TRUSTCHAIN project
     * @param protocol Protocol identifier (e.g., keccak256("MS3_ADAPTER"))
     * @param adapter Address of the integration adapter
     */
    function registerIntegration(bytes32 protocol, address adapter) external virtual {
        require(adapter != address(0), "Invalid adapter");
        integrations[protocol] = adapter;
        emit IntegrationRegistered(protocol, adapter);
    }

    /**
     * @notice Remove integration
     * @param protocol Protocol identifier
     */
    function removeIntegration(bytes32 protocol) external virtual {
        delete integrations[protocol];
        emit IntegrationRemoved(protocol);
    }

    /**
     * @notice Check if protocol is supported
     * @param protocol Protocol identifier
     */
    function supportsProtocol(bytes32 protocol) external view returns (bool) {
        return supportedProtocols[protocol];
    }

    /**
     * @notice Get integration adapter for protocol
     * @param protocol Protocol identifier
     */
    function getIntegration(bytes32 protocol) external view returns (address) {
        return integrations[protocol];
    }

    /**
     * @notice Get project metadata
     */
    function getMetadata() external view returns (ProjectMetadata memory) {
        return metadata;
    }

    /**
     * @dev Register a supported protocol
     */
    function _registerProtocol(string memory protocol) internal {
        bytes32 protocolId = keccak256(abi.encodePacked(protocol));
        supportedProtocols[protocolId] = true;
    }

    /**
     * @dev See {IERC165-supportsInterface}
     */
    function supportsInterface(bytes4 interfaceId)
        public
        view
        virtual
        override
        returns (bool)
    {
        return interfaceId == type(TRUSTCHAINAdapter).interfaceId ||
               super.supportsInterface(interfaceId);
    }
}

/**
 * @title IMS3Compatible
 * @notice Interface for MS3 compatibility
 * @dev Enables integration with MS3 modular Web3 suite
 */
interface IMS3Compatible {
    /**
     * @notice Get contract capabilities
     * @return Array of capability identifiers
     */
    function getCapabilities() external view returns (bytes32[] memory);

    /**
     * @notice Check if capability is supported
     * @param capability Capability identifier
     */
    function hasCapability(bytes32 capability) external view returns (bool);

    /**
     * @notice Get adapter version
     */
    function getAdapterVersion() external view returns (string memory);
}

/**
 * @title ICreatorCredentialsCompatible
 * @notice Interface for Creator Credentials compatibility
 * @dev Enables verifiable credential verification for members
 */
interface ICreatorCredentialsCompatible {
    /**
     * @notice Verify a member's credential
     * @param memberDID Decentralized Identifier
     * @param credentialProof Credential proof data
     * @return bool Whether credential is valid
     */
    function verifyMemberCredential(
        string memory memberDID,
        bytes memory credentialProof
    ) external view returns (bool);

    /**
     * @notice Get required credential types for membership
     */
    function getRequiredCredentials() external view returns (string[] memory);
}

/**
 * @title TRUSTCHAINRegistry
 * @notice Global registry for TRUSTCHAIN project discovery
 * @dev Allows projects to register and discover each other
 */
contract TRUSTCHAINRegistry {

    struct RegisteredProject {
        address projectAddress;
        string name;
        bytes32 projectId;
        uint256 registeredAt;
        bool active;
    }

    mapping(bytes32 => RegisteredProject) public projects;
    bytes32[] public projectIds;

    event ProjectRegistered(bytes32 indexed projectId, address indexed projectAddress, string name);
    event ProjectDeactivated(bytes32 indexed projectId);

    /**
     * @notice Register a TRUSTCHAIN project
     * @param projectAddress Main contract address
     * @param name Project name
     */
    function registerProject(
        address projectAddress,
        string memory name
    ) external returns (bytes32 projectId) {
        require(projectAddress != address(0), "Invalid address");

        projectId = keccak256(abi.encodePacked(name, block.chainid));
        require(!projects[projectId].active, "Already registered");

        projects[projectId] = RegisteredProject({
            projectAddress: projectAddress,
            name: name,
            projectId: projectId,
            registeredAt: block.timestamp,
            active: true
        });

        projectIds.push(projectId);

        emit ProjectRegistered(projectId, projectAddress, name);

        return projectId;
    }

    /**
     * @notice Get project by ID
     * @param projectId Project identifier
     */
    function getProject(bytes32 projectId)
        external
        view
        returns (RegisteredProject memory)
    {
        return projects[projectId];
    }

    /**
     * @notice Get all registered project IDs
     */
    function getAllProjects() external view returns (bytes32[] memory) {
        return projectIds;
    }

    /**
     * @notice Get active projects count
     */
    function getActiveProjectsCount() external view returns (uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < projectIds.length; i++) {
            if (projects[projectIds[i]].active) {
                count++;
            }
        }
        return count;
    }
}
