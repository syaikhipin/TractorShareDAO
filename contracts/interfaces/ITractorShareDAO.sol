// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title ITractorShareDAO
 * @notice Main DAO interface for governance and asset management
 */
interface ITractorShareDAO {
    enum ProposalType {
        ChangeHourlyRate,
        ChangeMaintenance,
        AddMember,
        RemoveMember,
        PurchaseAsset,
        RetireAsset,
        UpdateBillingCycle,
        Other
    }

    enum ProposalStatus {
        Pending,
        Active,
        Succeeded,
        Defeated,
        Executed,
        Cancelled
    }

    struct Proposal {
        uint256 id;
        address proposer;
        string description;
        ProposalType proposalType;
        uint256 startTime;
        uint256 endTime;
        uint256 forVotes;
        uint256 againstVotes;
        uint256 abstainVotes;
        ProposalStatus status;
        bytes executionData;
    }

    struct Member {
        address wallet;
        uint256 shares;
        uint256 joinDate;
        bool active;
        uint256 totalUsageHours;
        uint256 totalPaid;
    }

    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, ProposalType proposalType);
    event VoteCast(uint256 indexed proposalId, address indexed voter, uint8 support, uint256 weight);
    event ProposalExecuted(uint256 indexed proposalId);
    event MemberAdded(address indexed member, uint256 shares);
    event MemberRemoved(address indexed member);

    function propose(
        string memory description,
        ProposalType proposalType,
        bytes memory executionData
    ) external returns (uint256 proposalId);

    function castVote(uint256 proposalId, uint8 support) external;
    function executeProposal(uint256 proposalId) external;
    function addMember(address member, uint256 shares) external;
    function getMember(address member) external view returns (Member memory);
}
