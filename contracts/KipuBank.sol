// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title KipuBank
/// @author Victor Maximus (https://github.com/RiasMaximus)
/// @notice Simple ETH vault: you can deposit and withdraw up to a fixed limit per call.
/// @dev Follows checks-effects-interactions and uses custom errors instead of string requires.
contract KipuBank {
    // --- Constants ---
    string public constant NAME = "KipuBank";
    string public constant VERSION = "1.0.0";

    // --- Immutables set at deploy ---
    address public immutable DEPLOYER;            // who deployed (just for reference)
    uint256 public immutable bankCap;             // max total ETH the contract may hold
    uint256 public immutable withdrawLimitPerTx;  // limit of how much you can withdraw at once

    // --- Storage ---
    uint256 public totalDeposited;                        // total ETH held for all users
    mapping(address => uint256) private balances;         // user -> balance (wei)
    mapping(address => uint256) public depositCount;      // user -> # of deposits
    mapping(address => uint256) public withdrawCount;     // user -> # of withdrawals
    uint256 public totalDepositCount;                     // global counters
    uint256 public totalWithdrawCount;

    // --- Events ---
    event Deposited(address indexed account, uint256 amount, uint256 newBalance);
    event Withdrawn(address indexed account, uint256 amount, uint256 newBalance);

    // --- Custom errors (clear and cheap) ---
    error ZeroAddress();
    error ZeroAmount();
    error BankCapExceeded(uint256 attempted, uint256 cap);
    error WithdrawLimitExceeded(uint256 requested, uint256 limitPerTx);
    error InsufficientBalance(uint256 requested, uint256 available);
    error NativeTransferFailed();
    error DirectEthNotAllowed();

    // --- Common check ---
    modifier nonZero(uint256 amount) {
        if (amount == 0) revert ZeroAmount();
        _;
    }

    /// @param _bankCap Max total ETH (wei) allowed in the contract
    /// @param _withdrawLimitPerTx Per-tx withdraw limit (wei)
    constructor(uint256 _bankCap, uint256 _withdrawLimitPerTx) {
        if (_bankCap == 0 || _withdrawLimitPerTx == 0) revert ZeroAmount();
        DEPLOYER = msg.sender;
        bankCap = _bankCap;
        withdrawLimitPerTx = _withdrawLimitPerTx;
    }

    /// @notice Deposit native ETH to your personal vault
    /// @dev Must send value; direct sends to receive()/fallback() revert.
    function deposit() external payable nonZero(msg.value) {
        uint256 newTotal = totalDeposited + msg.value;
        if (newTotal > bankCap) revert BankCapExceeded(newTotal, bankCap);

        // effects
        balances[msg.sender] += msg.value;
        totalDeposited = newTotal;
        unchecked {
            depositCount[msg.sender] += 1;
            totalDepositCount += 1;
        }

        emit Deposited(msg.sender, msg.value, balances[msg.sender]);
    }

    /// @notice Withdraw some ETH from your balance (limited per tx)
    /// @param amount Amount in wei
    function withdraw(uint256 amount) external nonZero(amount) {
        if (amount > withdrawLimitPerTx) revert WithdrawLimitExceeded(amount, withdrawLimitPerTx);
        uint256 bal = balances[msg.sender];
        if (amount > bal) revert InsufficientBalance(amount, bal);

        // effects first (CEI)
        unchecked {
            balances[msg.sender] = bal - amount;
            totalDeposited -= amount;
            withdrawCount[msg.sender] += 1;
            totalWithdrawCount += 1;
        }

        // interaction
        _sendValue(msg.sender, amount);

        emit Withdrawn(msg.sender, amount, balances[msg.sender]);
    }

    /// @notice Returns the balance (wei) of any account
    function balanceOf(address account) external view returns (uint256) {
        return balances[account];
    }

    /// @notice Helper that returns balance and user counters in one go
    function accountStats(address account)
        external
        view
        returns (uint256 balance, uint256 deposits, uint256 withdrawals)
    {
        balance = balances[account];
        deposits = depositCount[account];
        withdrawals = withdrawCount[account];
    }

    // --- Private helpers ---
    function _sendValue(address to, uint256 amount) private {
        if (to == address(0)) revert ZeroAddress();
        (bool ok, ) = to.call{value: amount}("");
        if (!ok) revert NativeTransferFailed();
    }

    // --- Reject direct ETH ---
    receive() external payable { revert DirectEthNotAllowed(); }
    fallback() external payable { revert DirectEthNotAllowed(); }
}
