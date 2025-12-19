# EduLoan Smart Contract 🎓

A decentralized educational loan platform built on Solidity and deployed on the Mantle network. This contract enables borrowers to apply for loans with transparent terms and enables admins to manage the lending process.

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Installation](#installation)
- [Testing](#testing)
- [Gas Optimizations](#gas-optimizations)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Events](#events)
- [Development Commands](#development-commands)
- [Error Messages](#error-messages)
- [Security](#security-considerations)
- [License](#license)

---

## 🎯 Overview

EduLoan is a smart contract that facilitates peer-to-peer educational lending with the following key characteristics:

- **Decentralized**: No intermediary required
- **Transparent**: All loan terms recorded on-chain
- **Secure**: Admin-controlled with status-based lifecycle
- **Optimized**: Gas-efficient implementation
- **Indonesian-friendly**: Error messages in Indonesian (Bahasa Indonesia)

### Quick Facts
- **Network**: Mantle Sepolia Testnet
- **Language**: Solidity ^0.8.30
- **Framework**: Foundry
- **Test Coverage**: 26 comprehensive tests (100% passing ✅)
- **Compiler**: Solidity 0.8.30
- **Optimizer**: Enabled (200 runs)

---

## ✨ Features

### Loan Management System
- ✅ Apply for loans with custom amounts and purposes
- ✅ Admin approval/rejection workflow
- ✅ Automatic interest calculation (5% fixed rate)
- ✅ Flexible payment system with partial payments
- ✅ Automatic default detection
- ✅ Comprehensive loan status tracking

### Loan Economics
| Parameter | Value |
|-----------|-------|
| **Minimum Loan** | 0.01 ETH |
| **Maximum Loan** | 10 ETH |
| **Interest Rate** | 5% (500 basis points) |
| **Loan Duration** | 365 days |
| **Calculation Method** | Fixed Interest + Principal |

### Admin Capabilities
- 💰 Deposit funds to contract
- ✅ Approve loan applications
- ❌ Reject loan applications
- 🏦 Disburse approved loans
- 🪙 Withdraw contract funds
- 👑 Transfer admin privileges

### Borrower Capabilities
- 📝 Apply for loans
- 👁️ View loan details
- 💵 Make payments (partial or full)
- 📊 Check remaining balance
- 📋 View own loan history

---

## 🏗️ Architecture

### Loan Status Lifecycle
```
                    ┌─────────────┐
                    │   Pending   │
                    └──────┬──────┘
                           │
                 ┌─────────┴─────────┐
                 │                   │
            ┌────▼────┐         ┌────▼────┐
            │Approved │         │Rejected  │
            └────┬────┘         └──────────┘
                 │
            ┌────▼────┐
            │  Active │
            └────┬────┘
                 │
        ┌────────┴────────┐
        │                 │
    ┌───▼──┐         ┌────▼──────┐
    │Repaid│         │ Defaulted │
    └──────┘         └───────────┘
```

---

## 🚀 Installation

### Prerequisites
- [Foundry](https://book.getfoundry.sh/getting-started/installation) installed
- Git
- Node.js (optional)

### Setup Steps

```bash
# 1. Clone repository
git clone <repository-url>
cd eduloan-sc-foundry

# 2. Install dependencies
forge install

# 3. Build contracts
forge build

# 4. Verify build
forge build --sizes
```

---

## 🧪 Testing

### Run All Tests
```bash
# Basic test run
forge test

# With verbose output (show logs)
forge test -vvv

# Very verbose (show function calls)
forge test -vvvv
```

### Test Coverage
The project includes **26 comprehensive tests**:

✅ Constructor tests
✅ Deposit/Withdrawal tests
✅ Loan application tests
✅ Approval/Rejection tests
✅ Disbursement tests
✅ Payment processing tests
✅ Default checking tests
✅ Error handling tests (8 revert cases)
✅ Fuzz testing (applyLoan, makePayment)

**Test Status**: All 26 tests passing ✅

### View Gas Reports

```bash
# Generate gas report
forge test --gas-report

# Show specific contract gas usage
forge test --match-contract EduLoanTest --gas-report
```

---

## ⚡ Gas Optimizations

The contract has been optimized for minimal gas consumption:

### Key Optimizations Implemented

| Optimization | Benefit | Savings |
|---|---|---|
| **Struct Packing** | Reordered fields by size to use fewer storage slots | ~7.6% on reads |
| **Storage Caching** | Used `storage` keyword to reduce redundant reads | Up to 35.5% |
| **Inline Calculations** | Removed function calls, inlined with unchecked arithmetic | ~1.0% on applyLoan |
| **Ternary Operators** | Replaced if-else with ternary conditionals | ~8% on views |
| **Unchecked Arithmetic** | Safe math operations in unchecked blocks | ~3-8% on updates |

### Function Gas Usage (Optimized)

| Function | Min | Avg | Max |
|---|---|---|---|
| applyLoan | 23,100 | 253,615 | 254,543 |
| approveLoan | 23,741 | 57,086 | 57,212 |
| disburseLoan | 30,346 | 66,947 | 67,087 |
| makePayment | 23,797 | 53,157 | 57,565 |
| depositFunds | 23,516 | 24,835 | 24,845 |
| withdrawFunds | 23,817 | 28,088 | 32,359 |

**Deployment Cost**: 1,614,206 gas (7,160 bytes)

---

## 📚 Contract Functions

### Admin Functions

#### `depositFunds()`
Deposit ETH into the contract to fund loans.
```solidity
function depositFunds() public payable onlyAdmin
```
- **Requirements**: Must be admin, msg.value > 0
- **Emits**: `FundsDeposited(sender, amount)`

#### `withdrawFunds(uint256 _amount)`
Withdraw ETH from the contract.
```solidity
function withdrawFunds(uint256 _amount) public onlyAdmin
```
- **Parameters**: `_amount` - Amount to withdraw (wei)
- **Requirements**: Must be admin, sufficient balance
- **Emits**: `FundsWithdrawn(admin, amount)`

#### `approveLoan(uint256 _loanId)`
Approve a pending loan application.
```solidity
function approveLoan(uint256 _loanId) public onlyAdmin
```
- **Parameters**: `_loanId` - ID of loan to approve
- **Requirements**: Must be admin, loan must be Pending
- **Emits**: `LoanApproved(loanId, borrower, totalAmount)`

#### `rejectLoan(uint256 _loanId, string memory _reason)`
Reject a pending loan application.
```solidity
function rejectLoan(uint256 _loanId, string memory _reason) public onlyAdmin
```
- **Parameters**: `_loanId`, `_reason` - Rejection reason
- **Emits**: `LoanRejected(loanId, borrower, reason)`

#### `disburseLoan(uint256 _loanId)`
Disburse funds to approved loan.
```solidity
function disburseLoan(uint256 _loanId) public onlyAdmin
```
- **Requirements**: Must be admin, loan Approved, sufficient funds
- **Emits**: `LoanDisbursed(loanId, borrower, amount)`

#### `transferAdmin(address _newAdmin)`
Transfer admin privileges to another address.
```solidity
function transferAdmin(address _newAdmin) public onlyAdmin
```
- **Requirements**: _newAdmin != address(0)

### Borrower Functions

#### `applyLoan(uint256 _amount, string memory _purpose)`
Apply for a new loan.
```solidity
function applyLoan(uint256 _amount, string memory _purpose) public
```
- **Parameters**: `_amount` - Loan amount (wei), `_purpose` - Loan purpose
- **Requirements**: 
  - Amount >= 0.01 ETH (MIN_LOAN_AMOUNT)
  - Amount <= 10 ETH (MAX_LOAN_AMOUNT)
- **Emits**: `LoanApplied(loanId, borrower, amount, purpose)`

#### `makePayment(uint256 _loanId)`
Make a payment on an active loan.
```solidity
function makePayment(uint256 _loanId) public payable onlyBorrower(_loanId)
```
- **Requirements**: Loan must be Active, msg.value > 0
- **Emits**: `PaymentMade(loanId, borrower, amount, remaining)`
- **Auto-triggers**: Status change to Repaid when fully paid

### Public Functions

#### `getLoanDetails(uint256 _loanId)`
Get complete loan information.
```solidity
function getLoanDetails(uint256 _loanId) public view returns (Loan)
```

#### `getRemainingAmount(uint256 _loanId)`
Get remaining payment amount for a loan.
```solidity
function getRemainingAmount(uint256 _loanId) public view returns (uint256)
```

#### `getMyLoans()`
Get all loan IDs for the caller.
```solidity
function getMyLoans() public view returns (uint256[])
```

#### `calculateInterest(uint256 _principal)`
Calculate interest on a principal amount.
```solidity
function calculateInterest(uint256 _principal) public pure returns (uint256)
```
- **Formula**: (principal × 500) / 10000 = 5%

#### `checkDefault(uint256 _loanId)`
Check and mark loan as defaulted if deadline passed.
```solidity
function checkDefault(uint256 _loanId) public
```
- **Auto-triggers**: Status to Defaulted if deadline exceeded

---

## 🌐 Deployment

### Mantle Sepolia Testnet Configuration

The contract is configured for deployment on Mantle Sepolia:

```toml
[rpc_endpoints]
mantle_sepolia = "https://rpc.sepolia.mantle.xyz"
```

### Deployed Contract

**Network**: Mantle Sepolia Testnet
**Contract Address**: `0x8560E47488C92aE356d22a216DBB58FddbBa000A`
**Block Explorer**: [View on Explorer](https://explorer.sepolia.mantle.xyz/address/0x8560E47488C92aE356d22a216DBB58FddbBa000A)

### Environment Setup

Create a `.env` file:
```bash
PRIVATE_KEY=your_private_key_here
MANTLE_SEPOLIA_RPC=https://rpc.sepolia.mantle.xyz
```

### Verify Deployed Contract

```bash
# Check admin
cast call 0x8560E47488C92aE356d22a216DBB58FddbBa000A "admin()" \
  --rpc-url https://rpc.sepolia.mantle.xyz

# Check contract balance
cast call 0x8560E47488C92aE356d22a216DBB58FddbBa000A "getContractBalance()" \
  --rpc-url https://rpc.sepolia.mantle.xyz

# Get total loans
cast call 0x8560E47488C92aE356d22a216DBB58FddbBa000A "getTotalLoans()" \
  --rpc-url https://rpc.sepolia.mantle.xyz
```

### Interact with Deployed Contract

```bash
# Deposit funds
cast send 0x8560E47488C92aE356d22a216DBB58FddbBa000A "depositFunds()" \
  --value 10ether \
  --private-key $PRIVATE_KEY \
  --rpc-url https://rpc.sepolia.mantle.xyz

# Apply for loan (from borrower account)
cast send 0x8560E47488C92aE356d22a216DBB58FddbBa000A "applyLoan(uint256,string)" \
  1000000000000000000 "SPP Semester 5" \
  --private-key $BORROWER_PRIVATE_KEY \
  --rpc-url https://rpc.sepolia.mantle.xyz

# Approve loan (from admin account)
cast send 0x8560E47488C92aE356d22a216DBB58FddbBa000A "approveLoan(uint256)" 1 \
  --private-key $PRIVATE_KEY \
  --rpc-url https://rpc.sepolia.mantle.xyz

# Disburse loan
cast send 0x8560E47488C92aE356d22a216DBB58FddbBa000A "disburseLoan(uint256)" 1 \
  --private-key $PRIVATE_KEY \
  --rpc-url https://rpc.sepolia.mantle.xyz
```

---

## 📊 Events

The contract emits the following events:

```solidity
event LoanApplied(uint256 indexed loanId, address indexed borrower, uint256 amount, string purpose);
event LoanApproved(uint256 indexed loanId, address indexed borrower, uint256 totalAmount);
event LoanRejected(uint256 indexed loanId, address indexed borrower, string reason);
event LoanDisbursed(uint256 indexed loanId, address indexed borrower, uint256 amount);
event PaymentMade(uint256 indexed loanId, address indexed borrower, uint256 amount, uint256 remaining);
event LoanRepaid(uint256 indexed loanId, address indexed borrower);
event LoanDefaulted(uint256 indexed loanId, address indexed borrower);
event FundsDeposited(address indexed sender, uint256 amount);
event FundsWithdrawn(address indexed admin, uint256 amount);
```

---

## 🔧 Development Commands

```bash
# Build
forge build

# Test
forge test

# Test with coverage
forge coverage

# Format code
forge fmt

# Get code size
forge inspect src/EduLoan.sol:EduLoan bytecode-size

# Gas snapshot
forge snapshot
```

---

## 📝 Error Messages

All error messages are in Indonesian for better user experience:

| Error | Message |
|---|---|
| Non-admin action | "Hanya admin!" |
| Non-borrower action | "Bukan borrower!" |
| Loan too small | "Pinjaman terlalu kecil! Min 0.01 ETH" |
| Loan too large | "Pinjaman terlalu besar! Max 10 ETH" |
| Insufficient balance | "Saldo tidak cukup!" |
| Contract insufficient funds | "Saldo contract tidak cukup!" |
| Zero deposit | "Deposit harus lebih dari 0!" |
| Invalid status | "Invalid loan status!" |
| Loan not found | "Loan does not exist!" |

---

## 🔐 Security Considerations

1. **Admin Privileges**: Centralized admin control for loan approvals
2. **Status Checks**: All state-changing operations validate loan status
3. **Amount Validation**: Loan amounts constrained to MIN/MAX bounds
4. **Safe Transfers**: Uses low-level call for ETH transfers with success checks
5. **Reentrancy Safe**: No complex external calls before state updates
6. **Unchecked Arithmetic**: Used only in safe mathematical contexts

---

## 📄 License

MIT License - See LICENSE file for details

---

**Author**: Khai
