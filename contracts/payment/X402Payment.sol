// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "../interfaces/IX402Payment.sol";

/**
 * @title X402Payment
 * @notice Implementation of X402 Protocol for instant micropayments
 * @dev Supports payment streams and instant settlements
 */
contract X402Payment is IX402Payment, AccessControl, ReentrancyGuard {
    bytes32 public constant PROTOCOL_ROLE = keccak256("PROTOCOL_ROLE");

    uint256 private _nextStreamId;
    mapping(uint256 => PaymentStream) private _streams;
    mapping(address => uint256[]) private _payerStreams;
    mapping(address => uint256[]) private _payeeStreams;

    // Protocol fee (1% = 100 basis points)
    uint256 public protocolFeeBps = 100;
    address public feeCollector;

    constructor(address _feeCollector) {
        require(_feeCollector != address(0), "Invalid fee collector");
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(PROTOCOL_ROLE, msg.sender);
        feeCollector = _feeCollector;
    }

    /**
     * @notice Create a payment stream for usage-based billing
     * @param payee Address receiving the stream
     * @param ratePerSecond Payment rate per second in wei
     * @return streamId The created stream ID
     */
    function createPaymentStream(address payee, uint256 ratePerSecond)
        external
        payable
        override
        nonReentrant
        returns (uint256 streamId)
    {
        require(payee != address(0), "Invalid payee");
        require(payee != msg.sender, "Cannot stream to self");
        require(ratePerSecond > 0, "Rate must be positive");
        require(msg.value > 0, "Must deposit funds");

        streamId = _nextStreamId++;

        _streams[streamId] = PaymentStream({
            payer: msg.sender,
            payee: payee,
            ratePerSecond: ratePerSecond,
            startTime: block.timestamp,
            lastClaimTime: block.timestamp,
            balance: msg.value,
            active: true
        });

        _payerStreams[msg.sender].push(streamId);
        _payeeStreams[payee].push(streamId);

        emit PaymentStreamCreated(streamId, msg.sender, payee, ratePerSecond);

        return streamId;
    }

    /**
     * @notice Claim accumulated funds from a stream
     * @param streamId Stream ID
     * @return amount Amount claimed
     */
    function claimStream(uint256 streamId)
        external
        override
        nonReentrant
        returns (uint256 amount)
    {
        PaymentStream storage stream = _streams[streamId];
        require(stream.active, "Stream not active");
        require(msg.sender == stream.payee, "Not the payee");

        amount = _calculateStreamAmount(streamId);
        require(amount > 0, "No funds to claim");
        require(stream.balance >= amount, "Insufficient stream balance");

        stream.lastClaimTime = block.timestamp;
        stream.balance -= amount;

        // Calculate and deduct protocol fee
        uint256 fee = (amount * protocolFeeBps) / 10000;
        uint256 netAmount = amount - fee;

        // Transfer to payee and fee collector
        payable(stream.payee).transfer(netAmount);
        if (fee > 0) {
            payable(feeCollector).transfer(fee);
        }

        emit PaymentStreamClaimed(streamId, netAmount);

        return netAmount;
    }

    /**
     * @notice Stop a payment stream and settle remaining balance
     * @param streamId Stream ID
     * @return finalAmount Final amount returned to payer
     */
    function stopStream(uint256 streamId)
        external
        override
        nonReentrant
        returns (uint256 finalAmount)
    {
        PaymentStream storage stream = _streams[streamId];
        require(stream.active, "Stream not active");
        require(msg.sender == stream.payer || msg.sender == stream.payee, "Unauthorized");

        // Calculate what's owed to payee
        uint256 owedAmount = _calculateStreamAmount(streamId);

        if (owedAmount > 0 && owedAmount <= stream.balance) {
            uint256 fee = (owedAmount * protocolFeeBps) / 10000;
            uint256 netAmount = owedAmount - fee;

            payable(stream.payee).transfer(netAmount);
            if (fee > 0) {
                payable(feeCollector).transfer(fee);
            }

            stream.balance -= owedAmount;
        }

        // Return remaining balance to payer
        finalAmount = stream.balance;
        if (finalAmount > 0) {
            payable(stream.payer).transfer(finalAmount);
        }

        stream.active = false;
        stream.balance = 0;

        emit PaymentStreamStopped(streamId, finalAmount);

        return finalAmount;
    }

    /**
     * @notice Make an instant payment
     * @param payee Payment recipient
     * @param reference Payment reference/memo
     */
    function instantPayment(address payee, string memory reference)
        external
        payable
        override
        nonReentrant
    {
        require(payee != address(0), "Invalid payee");
        require(payee != msg.sender, "Cannot pay self");
        require(msg.value > 0, "Payment required");

        uint256 fee = (msg.value * protocolFeeBps) / 10000;
        uint256 netAmount = msg.value - fee;

        payable(payee).transfer(netAmount);
        if (fee > 0) {
            payable(feeCollector).transfer(fee);
        }

        emit InstantPaymentMade(msg.sender, payee, netAmount, reference);
    }

    /**
     * @notice Get current claimable balance for a stream
     * @param streamId Stream ID
     * @return Claimable amount
     */
    function getStreamBalance(uint256 streamId) external view override returns (uint256) {
        return _calculateStreamAmount(streamId);
    }

    /**
     * @notice Get stream details
     * @param streamId Stream ID
     */
    function getStream(uint256 streamId) external view returns (PaymentStream memory) {
        return _streams[streamId];
    }

    /**
     * @notice Get all streams for a payer
     * @param payer Payer address
     */
    function getPayerStreams(address payer) external view returns (uint256[] memory) {
        return _payerStreams[payer];
    }

    /**
     * @notice Get all streams for a payee
     * @param payee Payee address
     */
    function getPayeeStreams(address payee) external view returns (uint256[] memory) {
        return _payeeStreams[payee];
    }

    /**
     * @notice Update protocol fee
     * @param newFeeBps New fee in basis points
     */
    function setProtocolFee(uint256 newFeeBps) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newFeeBps <= 500, "Fee too high"); // Max 5%
        protocolFeeBps = newFeeBps;
    }

    /**
     * @notice Update fee collector address
     * @param newCollector New fee collector
     */
    function setFeeCollector(address newCollector) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(newCollector != address(0), "Invalid collector");
        feeCollector = newCollector;
    }

    /**
     * @dev Calculate accumulated amount for a stream
     */
    function _calculateStreamAmount(uint256 streamId) private view returns (uint256) {
        PaymentStream storage stream = _streams[streamId];
        if (!stream.active) return 0;

        uint256 elapsed = block.timestamp - stream.lastClaimTime;
        uint256 accumulated = elapsed * stream.ratePerSecond;

        return accumulated > stream.balance ? stream.balance : accumulated;
    }

    /**
     * @notice Top up a payment stream
     * @param streamId Stream ID
     */
    function topUpStream(uint256 streamId) external payable {
        PaymentStream storage stream = _streams[streamId];
        require(stream.active, "Stream not active");
        require(msg.sender == stream.payer, "Not the payer");
        require(msg.value > 0, "Must send funds");

        stream.balance += msg.value;
    }
}
