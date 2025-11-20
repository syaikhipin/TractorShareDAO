// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./interfaces/ITractorShareDAO.sol";
import "./interfaces/IAssetTracker.sol";
import "./ShareToken.sol";

/**
 * @title TractorShareDAO
 * @notice Main DAO contract for decentralized asset cooperative management
 * @dev Implements governance, membership, and proposal execution
 */
contract TractorShareDAO is ITractorShareDAO, AccessControl, ReentrancyGuard {
    bytes32 public constant EXECUTOR_ROLE = keccak256("EXECUTOR_ROLE");

    ShareToken public governanceToken;
    IAssetTracker public assetTracker;

    string public daoName;
    uint256 public proposalCount;
    uint256 public votingPeriod = 7 days;
    uint256 public proposalThreshold = 1000 * 10**18; // Min tokens to propose
    uint256 public quorumPercentage = 20; // 20% quorum

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    mapping(uint256 => mapping(address => uint8)) public voteChoice;
    mapping(address => Member) public members;

    address[] public memberList;
    uint256 public totalShares;

    event DAOInitialized(string name, address governanceToken);
    event SharesIssued(address indexed member, uint256 amount);
    event ParameterUpdated(string parameter, uint256 oldValue, uint256 newValue);

    constructor(
        string memory _daoName,
        string memory _tokenName,
        string memory _tokenSymbol,
        address _assetTracker
    ) {
        require(_assetTracker != address(0), "Invalid asset tracker");

        daoName = _daoName;
        assetTracker = IAssetTracker(_assetTracker);

        governanceToken = new ShareToken(_tokenName, _tokenSymbol, address(this));

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(EXECUTOR_ROLE, msg.sender);

        emit DAOInitialized(_daoName, address(governanceToken));
    }

    /**
     * @notice Create a new proposal
     * @param description Proposal description
     * @param proposalType Type of proposal
     * @param executionData Encoded execution data
     * @return proposalId New proposal ID
     */
    function propose(
        string memory description,
        ProposalType proposalType,
        bytes memory executionData
    ) external override returns (uint256 proposalId) {
        require(
            governanceToken.balanceOf(msg.sender) >= proposalThreshold,
            "Below proposal threshold"
        );
        require(members[msg.sender].active, "Not an active member");

        proposalId = proposalCount++;

        proposals[proposalId] = Proposal({
            id: proposalId,
            proposer: msg.sender,
            description: description,
            proposalType: proposalType,
            startTime: block.timestamp,
            endTime: block.timestamp + votingPeriod,
            forVotes: 0,
            againstVotes: 0,
            abstainVotes: 0,
            status: ProposalStatus.Active,
            executionData: executionData
        });

        emit ProposalCreated(proposalId, msg.sender, proposalType);

        return proposalId;
    }

    /**
     * @notice Cast a vote on a proposal
     * @param proposalId Proposal ID
     * @param support Vote: 0=Against, 1=For, 2=Abstain
     */
    function castVote(uint256 proposalId, uint8 support) external override {
        require(proposalId < proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[proposalId];

        require(proposal.status == ProposalStatus.Active, "Proposal not active");
        require(block.timestamp <= proposal.endTime, "Voting ended");
        require(!hasVoted[proposalId][msg.sender], "Already voted");
        require(members[msg.sender].active, "Not an active member");
        require(support <= 2, "Invalid vote");

        uint256 weight = governanceToken.balanceOf(msg.sender);
        require(weight > 0, "No voting power");

        hasVoted[proposalId][msg.sender] = true;
        voteChoice[proposalId][msg.sender] = support;

        if (support == 0) {
            proposal.againstVotes += weight;
        } else if (support == 1) {
            proposal.forVotes += weight;
        } else {
            proposal.abstainVotes += weight;
        }

        emit VoteCast(proposalId, msg.sender, support, weight);

        // Check if voting should end early
        _updateProposalStatus(proposalId);
    }

    /**
     * @notice Execute a successful proposal
     * @param proposalId Proposal ID
     */
    function executeProposal(uint256 proposalId) external override nonReentrant {
        require(proposalId < proposalCount, "Invalid proposal");
        Proposal storage proposal = proposals[proposalId];

        require(
            proposal.status == ProposalStatus.Succeeded ||
            (proposal.status == ProposalStatus.Active && block.timestamp > proposal.endTime),
            "Cannot execute"
        );

        _updateProposalStatus(proposalId);
        require(proposal.status == ProposalStatus.Succeeded, "Proposal not successful");

        proposal.status = ProposalStatus.Executed;

        // Execute based on proposal type
        _executeProposalLogic(proposalId);

        emit ProposalExecuted(proposalId);
    }

    /**
     * @notice Add a new member to the DAO
     * @param member Member address
     * @param shares Number of shares to issue
     */
    function addMember(address member, uint256 shares) external override onlyRole(EXECUTOR_ROLE) {
        require(member != address(0), "Invalid address");
        require(!members[member].active, "Already a member");
        require(shares > 0, "Shares must be positive");

        members[member] = Member({
            wallet: member,
            shares: shares,
            joinDate: block.timestamp,
            active: true,
            totalUsageHours: 0,
            totalPaid: 0
        });

        memberList.push(member);
        totalShares += shares;

        governanceToken.mint(member, shares);

        emit MemberAdded(member, shares);
        emit SharesIssued(member, shares);
    }

    /**
     * @notice Remove a member from the DAO
     * @param member Member address
     */
    function removeMember(address member) external onlyRole(EXECUTOR_ROLE) {
        require(members[member].active, "Not an active member");

        members[member].active = false;
        totalShares -= members[member].shares;

        emit MemberRemoved(member);
    }

    /**
     * @notice Get member details
     * @param member Member address
     */
    function getMember(address member) external view override returns (Member memory) {
        return members[member];
    }

    /**
     * @notice Get proposal details
     * @param proposalId Proposal ID
     */
    function getProposal(uint256 proposalId) external view returns (Proposal memory) {
        require(proposalId < proposalCount, "Invalid proposal");
        return proposals[proposalId];
    }

    /**
     * @notice Get all members
     */
    function getAllMembers() external view returns (address[] memory) {
        return memberList;
    }

    /**
     * @notice Get active members count
     */
    function getActiveMembersCount() external view returns (uint256) {
        uint256 count = 0;
        for (uint256 i = 0; i < memberList.length; i++) {
            if (members[memberList[i]].active) {
                count++;
            }
        }
        return count;
    }

    /**
     * @notice Update voting period
     * @param newPeriod New voting period in seconds
     */
    function setVotingPeriod(uint256 newPeriod) external onlyRole(EXECUTOR_ROLE) {
        require(newPeriod >= 1 days && newPeriod <= 30 days, "Invalid period");
        uint256 oldPeriod = votingPeriod;
        votingPeriod = newPeriod;
        emit ParameterUpdated("votingPeriod", oldPeriod, newPeriod);
    }

    /**
     * @notice Update proposal threshold
     * @param newThreshold New threshold
     */
    function setProposalThreshold(uint256 newThreshold) external onlyRole(EXECUTOR_ROLE) {
        uint256 oldThreshold = proposalThreshold;
        proposalThreshold = newThreshold;
        emit ParameterUpdated("proposalThreshold", oldThreshold, newThreshold);
    }

    /**
     * @notice Update quorum percentage
     * @param newQuorum New quorum percentage (0-100)
     */
    function setQuorumPercentage(uint256 newQuorum) external onlyRole(EXECUTOR_ROLE) {
        require(newQuorum > 0 && newQuorum <= 100, "Invalid quorum");
        uint256 oldQuorum = quorumPercentage;
        quorumPercentage = newQuorum;
        emit ParameterUpdated("quorumPercentage", oldQuorum, newQuorum);
    }

    /**
     * @dev Update proposal status based on votes and time
     */
    function _updateProposalStatus(uint256 proposalId) private {
        Proposal storage proposal = proposals[proposalId];

        if (proposal.status != ProposalStatus.Active) {
            return;
        }

        uint256 totalVotes = proposal.forVotes + proposal.againstVotes + proposal.abstainVotes;
        uint256 requiredQuorum = (totalShares * quorumPercentage) / 100;

        if (block.timestamp > proposal.endTime) {
            if (totalVotes >= requiredQuorum && proposal.forVotes > proposal.againstVotes) {
                proposal.status = ProposalStatus.Succeeded;
            } else {
                proposal.status = ProposalStatus.Defeated;
            }
        }
    }

    /**
     * @dev Execute proposal logic based on type
     */
    function _executeProposalLogic(uint256 proposalId) private {
        Proposal storage proposal = proposals[proposalId];

        if (proposal.proposalType == ProposalType.ChangeHourlyRate) {
            // Decode and execute hourly rate change
            (uint256 assetId, uint256 newRate) = abi.decode(proposal.executionData, (uint256, uint256));
            // This would require additional functions in AssetTracker
        } else if (proposal.proposalType == ProposalType.AddMember) {
            (address newMember, uint256 shares) = abi.decode(proposal.executionData, (address, uint256));
            if (!members[newMember].active) {
                addMember(newMember, shares);
            }
        } else if (proposal.proposalType == ProposalType.RemoveMember) {
            address memberToRemove = abi.decode(proposal.executionData, (address));
            if (members[memberToRemove].active) {
                removeMember(memberToRemove);
            }
        }
        // Add more execution logic for other proposal types
    }

    /**
     * @notice Emergency pause function
     */
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        // Implement pause logic
    }

    receive() external payable {}
}
