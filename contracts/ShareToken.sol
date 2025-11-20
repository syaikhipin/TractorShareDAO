// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

/**
 * @title ShareToken
 * @notice ERC20 token representing ownership shares in the DAO
 * @dev Includes voting capabilities and access control
 */
contract ShareToken is ERC20, ERC20Votes, AccessControl {
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant DAO_ROLE = keccak256("DAO_ROLE");

    uint256 public constant MAX_SUPPLY = 1_000_000 * 10**18; // 1 million tokens max

    event SharesMinted(address indexed to, uint256 amount);
    event SharesBurned(address indexed from, uint256 amount);

    constructor(
        string memory name,
        string memory symbol,
        address daoAddress
    ) ERC20(name, symbol) EIP712(name, "1") {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(MINTER_ROLE, msg.sender);
        _grantRole(DAO_ROLE, daoAddress);
        _grantRole(MINTER_ROLE, daoAddress);
    }

    /**
     * @notice Mint new shares to a member
     * @param to Address to receive shares
     * @param amount Amount of shares to mint
     */
    function mint(address to, uint256 amount) external onlyRole(MINTER_ROLE) {
        require(totalSupply() + amount <= MAX_SUPPLY, "Max supply exceeded");
        _mint(to, amount);
        emit SharesMinted(to, amount);
    }

    /**
     * @notice Burn shares from a member
     * @param from Address to burn shares from
     * @param amount Amount of shares to burn
     */
    function burn(address from, uint256 amount) external onlyRole(DAO_ROLE) {
        _burn(from, amount);
        emit SharesBurned(from, amount);
    }

    // Override required functions
    function _update(address from, address to, uint256 amount)
        internal
        override(ERC20, ERC20Votes)
    {
        super._update(from, to, amount);
    }

    function nonces(address owner)
        public
        view
        override(ERC20Permits, Nonces)
        returns (uint256)
    {
        return super.nonces(owner);
    }
}
