// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "../interfaces/IAssetTracker.sol";
import "../interfaces/IX402Payment.sol";

/**
 * @title BillingManager
 * @notice Manages billing cycles and automated payment collection
 * @dev Integrates with AssetTracker and X402Payment for automated billing
 */
contract BillingManager is AccessControl, ReentrancyGuard {
    bytes32 public constant BILLING_ROLE = keccak256("BILLING_ROLE");
    bytes32 public constant DAO_ROLE = keccak256("DAO_ROLE");

    IAssetTracker public assetTracker;
    IX402Payment public paymentProcessor;

    uint256 public billingCycle = 30 days;
    uint256 public maintenanceFeePercentage = 10; // 10% of usage cost
    uint256 public platformFeePercentage = 2; // 2% platform fee

    struct Bill {
        address member;
        uint256 period;
        uint256 usageHours;
        uint256 usageCost;
        uint256 maintenanceFee;
        uint256 platformFee;
        uint256 totalAmount;
        uint256 dueDate;
        bool paid;
        uint256 paidAt;
    }

    mapping(address => Bill[]) public memberBills;
    mapping(address => uint256) public memberBalances;
    mapping(uint256 => Bill[]) public periodBills; // period => bills

    uint256 public currentPeriod;
    uint256 public lastBillingTime;

    event BillingCycleExecuted(uint256 indexed period, uint256 timestamp);
    event BillGenerated(address indexed member, uint256 indexed period, uint256 amount);
    event BillPaid(address indexed member, uint256 indexed period, uint256 amount);
    event MaintenanceFeeUpdated(uint256 oldFee, uint256 newFee);
    event PlatformFeeUpdated(uint256 oldFee, uint256 newFee);

    constructor(
        address _assetTracker,
        address _paymentProcessor
    ) {
        require(_assetTracker != address(0), "Invalid asset tracker");
        require(_paymentProcessor != address(0), "Invalid payment processor");

        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(BILLING_ROLE, msg.sender);

        assetTracker = IAssetTracker(_assetTracker);
        paymentProcessor = IX402Payment(_paymentProcessor);
        lastBillingTime = block.timestamp;
    }

    /**
     * @notice Execute billing cycle for all members
     * @param members List of member addresses to bill
     */
    function executeBillingCycle(address[] calldata members)
        external
        onlyRole(BILLING_ROLE)
        nonReentrant
    {
        require(block.timestamp >= lastBillingTime + billingCycle, "Too early");

        currentPeriod++;
        lastBillingTime = block.timestamp;

        for (uint256 i = 0; i < members.length; i++) {
            _generateBillForMember(members[i]);
        }

        emit BillingCycleExecuted(currentPeriod, block.timestamp);
    }

    /**
     * @notice Generate bill for a specific member
     * @param member Member address
     */
    function _generateBillForMember(address member) private {
        IAssetTracker.UsageSession[] memory sessions = assetTracker.getUserSessions(member);

        uint256 usageHours = 0;
        uint256 usageCost = 0;

        // Calculate usage since last billing
        for (uint256 i = 0; i < sessions.length; i++) {
            if (sessions[i].checkInTime >= lastBillingTime - billingCycle &&
                sessions[i].checkInTime < lastBillingTime &&
                !sessions[i].settled) {
                usageHours += sessions[i].durationHours;
                usageCost += sessions[i].cost;
            }
        }

        if (usageCost > 0) {
            uint256 maintenanceFee = (usageCost * maintenanceFeePercentage) / 100;
            uint256 platformFee = (usageCost * platformFeePercentage) / 100;
            uint256 totalAmount = usageCost + maintenanceFee + platformFee;

            Bill memory bill = Bill({
                member: member,
                period: currentPeriod,
                usageHours: usageHours,
                usageCost: usageCost,
                maintenanceFee: maintenanceFee,
                platformFee: platformFee,
                totalAmount: totalAmount,
                dueDate: block.timestamp + 14 days,
                paid: false,
                paidAt: 0
            });

            memberBills[member].push(bill);
            periodBills[currentPeriod].push(bill);

            emit BillGenerated(member, currentPeriod, totalAmount);
        }
    }

    /**
     * @notice Pay a bill using X402 instant payment
     * @param period Billing period
     */
    function payBill(uint256 period) external payable nonReentrant {
        Bill[] storage bills = memberBills[msg.sender];
        require(bills.length > 0, "No bills found");

        bool found = false;
        uint256 billIndex;

        for (uint256 i = 0; i < bills.length; i++) {
            if (bills[i].period == period && !bills[i].paid) {
                found = true;
                billIndex = i;
                break;
            }
        }

        require(found, "Bill not found or already paid");
        require(msg.value >= bills[billIndex].totalAmount, "Insufficient payment");

        bills[billIndex].paid = true;
        bills[billIndex].paidAt = block.timestamp;

        memberBalances[msg.sender] += bills[billIndex].totalAmount;

        // Use X402 for instant payment processing
        paymentProcessor.instantPayment{value: msg.value}(
            address(this),
            string(abi.encodePacked("Bill payment - Period ", toString(period)))
        );

        emit BillPaid(msg.sender, period, bills[billIndex].totalAmount);

        // Refund excess
        if (msg.value > bills[billIndex].totalAmount) {
            payable(msg.sender).transfer(msg.value - bills[billIndex].totalAmount);
        }
    }

    /**
     * @notice Get member's outstanding bills
     * @param member Member address
     */
    function getOutstandingBills(address member) external view returns (Bill[] memory) {
        Bill[] memory allBills = memberBills[member];
        uint256 outstandingCount = 0;

        for (uint256 i = 0; i < allBills.length; i++) {
            if (!allBills[i].paid) {
                outstandingCount++;
            }
        }

        Bill[] memory outstanding = new Bill[](outstandingCount);
        uint256 index = 0;

        for (uint256 i = 0; i < allBills.length; i++) {
            if (!allBills[i].paid) {
                outstanding[index++] = allBills[i];
            }
        }

        return outstanding;
    }

    /**
     * @notice Get bills for a specific period
     * @param period Billing period
     */
    function getPeriodBills(uint256 period) external view returns (Bill[] memory) {
        return periodBills[period];
    }

    /**
     * @notice Update maintenance fee percentage
     * @param newPercentage New percentage
     */
    function setMaintenanceFee(uint256 newPercentage) external onlyRole(DAO_ROLE) {
        require(newPercentage <= 50, "Fee too high");
        uint256 oldFee = maintenanceFeePercentage;
        maintenanceFeePercentage = newPercentage;
        emit MaintenanceFeeUpdated(oldFee, newPercentage);
    }

    /**
     * @notice Update platform fee percentage
     * @param newPercentage New percentage
     */
    function setPlatformFee(uint256 newPercentage) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newPercentage <= 10, "Fee too high");
        uint256 oldFee = platformFeePercentage;
        platformFeePercentage = newPercentage;
        emit PlatformFeeUpdated(oldFee, newPercentage);
    }

    /**
     * @notice Update billing cycle duration
     * @param newCycle New cycle duration in seconds
     */
    function setBillingCycle(uint256 newCycle) external onlyRole(DAO_ROLE) {
        require(newCycle >= 1 days && newCycle <= 90 days, "Invalid cycle");
        billingCycle = newCycle;
    }

    /**
     * @dev Convert uint to string
     */
    function toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) {
            return "0";
        }
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits -= 1;
            buffer[digits] = bytes1(uint8(48 + uint256(value % 10)));
            value /= 10;
        }
        return string(buffer);
    }

    receive() external payable {}
}
