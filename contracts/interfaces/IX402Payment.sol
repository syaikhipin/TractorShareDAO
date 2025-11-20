// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IX402Payment
 * @notice Interface for X402 Protocol instant micropayments
 * @dev Enables streaming payments and instant settlement
 */
interface IX402Payment {
    struct PaymentStream {
        address payer;
        address payee;
        uint256 ratePerSecond;
        uint256 startTime;
        uint256 lastClaimTime;
        uint256 balance;
        bool active;
    }

    event PaymentStreamCreated(
        uint256 indexed streamId,
        address indexed payer,
        address indexed payee,
        uint256 ratePerSecond
    );
    event PaymentStreamClaimed(uint256 indexed streamId, uint256 amount);
    event PaymentStreamStopped(uint256 indexed streamId, uint256 finalAmount);
    event InstantPaymentMade(address indexed from, address indexed to, uint256 amount, string reference);

    function createPaymentStream(
        address payee,
        uint256 ratePerSecond
    ) external payable returns (uint256 streamId);

    function claimStream(uint256 streamId) external returns (uint256 amount);
    function stopStream(uint256 streamId) external returns (uint256 finalAmount);
    function instantPayment(address payee, string memory reference) external payable;
    function getStreamBalance(uint256 streamId) external view returns (uint256);
}
