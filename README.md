# Flash Loan Provider - Stacks Smart Contract

A decentralized flash loan protocol built on the Stacks blockchain using Clarity smart contracts. This protocol enables uncollateralized loans that must be borrowed and repaid within a single transaction block.

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Security Considerations](#security-considerations)
- [Testing](#testing)
- [Deployment](#deployment)
- [License](#license)

## 🔍 Overview

Flash loans are a powerful DeFi primitive that allows users to borrow assets without collateral, provided the loan is repaid within the same transaction. This implementation brings flash loan functionality to the Stacks ecosystem, enabling:

- **Arbitrage opportunities** across different DEXs
- **Collateral swapping** in lending protocols
- **Debt refinancing** without upfront capital
- **Liquidity provision** for various DeFi strategies

## ✨ Features

- **Zero Collateral Loans**: Borrow any available amount without collateral
- **Instant Execution**: Loans must be repaid in the same transaction
- **Liquidity Pool**: Users can provide liquidity and earn fees
- **Dynamic Fee Structure**: Configurable fee mechanism (default 0.3%)
- **Emergency Controls**: Pause functionality for security
- **Fee Collection**: Protocol fees distributed to contract owner
- **Transparent Operations**: All transactions are on-chain and verifiable

## 🏗️ Architecture

### Core Components

1. **Liquidity Pool**: Stores STX tokens provided by liquidity providers
2. **Flash Loan Engine**: Handles loan execution and repayment verification
3. **Fee Mechanism**: Calculates and collects fees on each loan
4. **Access Control**: Owner-only functions for protocol management

### State Variables

- `total-liquidity`: Total STX available for flash loans
- `flash-loan-fee`: Fee in basis points (default: 30 = 0.3%)
- `protocol-paused`: Emergency pause switch
- `total-fees-collected`: Accumulated protocol fees

### Data Maps

- `liquidity-providers`: Tracks individual provider balances
- `active-loans`: Prevents multiple concurrent loans per address

## 📦 Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli)

### Setup

```bash
# Clone the repository
git clone https://github.com/nnadi-cmd/flash-loan-provider.git
cd flash-loan-provider

# Install Clarinet (if not already installed)
curl --proto '=https' --tlsv1.2 -sSf https://raw.githubusercontent.com/hirosystems/clarinet/main/install.sh | sh

# Initialize project
clarinet integrate

# Run tests
clarinet test
```

## Usage

### For Liquidity Providers

#### Add Liquidity

```clarity
(contract-call? .flash-loan-provider add-liquidity u1000000000) ;; Add 1,000 STX
```

#### Remove Liquidity

```clarity
(contract-call? .flash-loan-provider remove-liquidity u500000000) ;; Remove 500 STX
```

#### Check Your Balance

```clarity
(contract-call? .flash-loan-provider get-provider-balance tx-sender)
```

### For Borrowers

#### Execute Flash Loan

```clarity
(contract-call? .flash-loan-provider execute-flash-loan u10000000000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Borrow 10,000 STX to specified recipient address
```

**Important**: The recipient contract must:
1. Receive the loaned STX
2. Execute the intended operations (arbitrage, swaps, etc.)
3. Repay the loan amount + fee in the same transaction

### For Administrators

#### Set Fee (Owner Only)

```clarity
(contract-call? .flash-loan-provider set-flash-loan-fee u50) ;; Set to 0.5%
```

#### Pause/Unpause Protocol

```clarity
(contract-call? .flash-loan-provider toggle-pause)
```

#### Withdraw Fees

```clarity
(contract-call? .flash-loan-provider withdraw-fees u100000000) ;; Withdraw 100 STX
```

## Contract Functions

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-total-liquidity` | None | `uint` | Total STX in the pool |
| `get-flash-loan-fee` | None | `uint` | Current fee in basis points |
| `get-provider-balance` | `principal` | `uint` | Provider's liquidity balance |
| `get-fees-collected` | None | `uint` | Total fees collected |
| `is-paused` | None | `bool` | Protocol pause status |
| `calculate-fee` | `uint` | `uint` | Calculate fee for amount |
| `has-active-loan` | `principal` | `bool` | Check if address has active loan |

### Public Functions

#### Liquidity Management

- **`add-liquidity`**: Deposit STX into the liquidity pool
- **`remove-liquidity`**: Withdraw STX from the liquidity pool

#### Flash Loan Operations

- **`execute-flash-loan`**: Borrow funds that must be repaid in same transaction

#### Admin Functions

- **`set-flash-loan-fee`**: Update the flash loan fee (max 10%)
- **`toggle-pause`**: Pause/unpause the protocol
- **`withdraw-fees`**: Withdraw collected protocol fees

## Security Considerations

### Built-in Protections

1. **Reentrancy Guard**: Active loan mapping prevents multiple concurrent loans
2. **Balance Verification**: Contract balance checked before and after loan execution
3. **Pause Mechanism**: Emergency stop functionality
4. **Fee Limits**: Maximum fee capped at 10%
5. **Access Control**: Owner-only administrative functions

### Best Practices for Integrators

- Always test flash loan logic in testnet first
- Ensure repayment logic is bulletproof
- Account for transaction fees in your calculations
- Implement proper error handling
- Use separate recipient contracts for complex operations

### Known Limitations

- Flash loans require recipient contract to handle funds
- Single-block execution constraint
- No insurance on failed transactions
- Gas costs must be considered in arbitrage calculations

## Testing

### Run Test Suite

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/flash-loan-provider_test.ts
```

### Example Test Cases

1. **Add/Remove Liquidity**: Verify liquidity provider operations
2. **Flash Loan Execution**: Test successful loan and repayment
3. **Repayment Failure**: Ensure loans fail without proper repayment
4. **Fee Calculation**: Validate fee computation accuracy
5. **Admin Controls**: Test owner-only functions
6. **Pause Functionality**: Verify emergency pause works

## 🚢 Deployment

### Testnet Deployment

```bash
# Configure testnet settings
clarinet settings set network testnet

# Deploy contract
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
# Review contract thoroughly
clarinet check

# Deploy to mainnet
clarinet deploy --mainnet
```

### Post-Deployment Checklist

- [ ] Verify contract on Stacks Explorer
- [ ] Test all functions on testnet
- [ ] Add initial liquidity
- [ ] Configure appropriate fee structure
- [ ] Set up monitoring and alerts
- [ ] Document contract address

## Economics

### Fee Structure

- **Default Fee**: 0.3% (30 basis points)
- **Fee Range**: 0% - 10% (configurable by owner)
- **Fee Distribution**: 100% to protocol owner

### Example Calculation

For a 10,000 STX flash loan with 0.3% fee:
- Loan Amount: 10,000 STX
- Fee: 30 STX (10,000 × 0.003)
- Total Repayment: 10,030 STX

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request