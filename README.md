# FarmScore

A decentralized protocol built on the Stacks blockchain that scores yield farming addresses based on strategy performance and sustainability, creating synthetic yield derivative tokens.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security](#security)
- [License](#license)

## Overview

FarmScore is a DeFi protocol that evaluates yield farming strategies across multiple performance dimensions and tokenizes farming performance into synthetic yield derivatives. The protocol enables farmers to register their strategies, receive performance scores calculated through weighted metrics, and earn `farm-score-token` rewards based on their tier ranking.

### How It Works

1. **Registration**: Farmers register with the protocol to create their profile
2. **Strategy Creation**: Farmers define their yield farming strategies
3. **Performance Tracking**: Authorized oracles submit performance metrics for each strategy
4. **Score Calculation**: The protocol calculates weighted composite scores based on APY, consistency, risk, and longevity
5. **Token Rewards**: Farmers mint synthetic yield tokens based on their performance tier

## Features

- **Multi-Dimensional Scoring**: Evaluates strategies across four key metrics (APY, Consistency, Risk, Longevity) with configurable weights
- **Tiered Reward System**: Four performance tiers (Elite, Good, Average, Low) with different token minting rates
- **Synthetic Yield Tokens**: Fungible tokens (`farm-score-token`) representing tokenized farming performance
- **Strategy Management**: Create, track, and deactivate multiple farming strategies per farmer
- **Score History**: Complete audit trail of all score updates with timestamps and reasons
- **Oracle Integration**: Decentralized performance data submission through authorized oracles
- **Cooldown Mechanism**: 144-block (~24 hour) cooldown between score updates to prevent manipulation
- **Protocol Governance**: Owner-controlled protocol enable/disable and oracle management

## Technical Specifications

### Blockchain

- **Network**: Stacks (Bitcoin Layer 2)
- **Language**: Clarity
- **Version**: 1.0.0

### Scoring System

| Metric | Weight | Description |
|--------|--------|-------------|
| APY Score | 30% | Annual percentage yield performance |
| Consistency Score | 25% | Stability and reliability of returns |
| Risk Score | 25% | Risk-adjusted performance metrics |
| Longevity Score | 20% | Duration and sustainability of strategy |

### Performance Tiers

| Tier | Score Threshold | Token Mint Rate |
|------|-----------------|-----------------|
| Elite | >= 800 | 100 tokens |
| Good | >= 600 | 50 tokens |
| Average | >= 400 | 25 tokens |
| Low | < 400 | 10 tokens |

### Constants

- **Maximum Score**: 1000
- **Minimum Score**: 0
- **Score Update Cooldown**: 144 blocks (~24 hours)

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-FARMER-NOT-FOUND | Farmer address not registered |
| u102 | ERR-INVALID-SCORE | Score value out of valid range |
| u103 | ERR-STRATEGY-NOT-FOUND | Strategy does not exist |
| u104 | ERR-ALREADY-REGISTERED | Farmer already registered |
| u105 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u106 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u107 | ERR-COOLDOWN-ACTIVE | Score update cooldown in effect |
| u108 | ERR-STRATEGY-EXISTS | Strategy ID already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/FarmScore.git
cd FarmScore
```

2. Install dependencies:

```bash
cd FarmScore_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

Execute the test suite using Vitest:

```bash
npm test
```

Or run tests with Clarinet:

```bash
clarinet test
```

## Usage

### Registering as a Farmer

```clarity
(contract-call? .FarmScore register-farmer)
```

### Creating a Strategy

```clarity
(contract-call? .FarmScore create-strategy u1 "My DeFi Strategy")
```

### Recording a Deposit

```clarity
(contract-call? .FarmScore record-deposit u1 u1000000)
```

### Minting Yield Tokens

After your strategy has been scored by an oracle:

```clarity
(contract-call? .FarmScore mint-yield-tokens)
```

### Transferring Tokens

```clarity
(contract-call? .FarmScore transfer-tokens u50 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Querying Your Score

```clarity
(contract-call? .FarmScore get-farmer-score tx-sender)
```

### Previewing a Score Calculation

```clarity
(contract-call? .FarmScore preview-score u850 u700 u600 u500)
```

## Contract Functions

### Public Functions

#### Farmer Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-farmer` | None | Register the caller as a new farmer |
| `create-strategy` | `strategy-id: uint`, `name: string-ascii` | Create a new farming strategy |
| `deactivate-strategy` | `strategy-id: uint` | Deactivate an existing strategy |
| `record-deposit` | `strategy-id: uint`, `amount: uint` | Record a deposit into a strategy |

#### Scoring and Tokens

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint-yield-tokens` | None | Mint synthetic tokens based on current score |
| `transfer-tokens` | `amount: uint`, `recipient: principal` | Transfer tokens to another address |

#### Oracle Functions (Restricted)

| Function | Parameters | Description |
|----------|------------|-------------|
| `update-strategy-metrics` | `farmer`, `strategy-id`, `apy-score`, `consistency-score`, `risk-score`, `longevity-score`, `tvl` | Update strategy performance metrics |
| `update-farmer-score` | `farmer: principal`, `strategy-id: uint` | Calculate and update farmer's composite score |

#### Admin Functions (Owner Only)

| Function | Parameters | Description |
|----------|------------|-------------|
| `add-oracle` | `oracle: principal` | Authorize a new oracle address |
| `remove-oracle` | `oracle: principal` | Revoke oracle authorization |
| `transfer-ownership` | `new-owner: principal` | Transfer contract ownership |
| `set-protocol-enabled` | `enabled: bool` | Enable or disable the protocol |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-farmer` | `farmer-data` | Get complete farmer profile |
| `get-strategy` | `strategy-data` | Get strategy details |
| `get-farmer-score` | `uint` | Get farmer's current score |
| `get-farmer-tier` | `string-ascii` | Get farmer's current tier |
| `get-score-history-entry` | `history-entry` | Get specific score history entry |
| `get-farmer-update-count` | `uint` | Get total score updates for farmer |
| `get-protocol-stats` | `stats-tuple` | Get protocol-wide statistics |
| `is-registered-farmer` | `bool` | Check if address is registered |
| `is-authorized-oracle` | `bool` | Check if address is authorized oracle |
| `get-token-balance` | `uint` | Get token balance for an account |
| `get-total-supply` | `uint` | Get total token supply |
| `preview-score` | `uint` | Calculate score without updating state |
| `get-tier-thresholds` | `thresholds-tuple` | Get all tier threshold values |
| `get-scoring-weights` | `weights-tuple` | Get all scoring weights |
| `get-contract-owner` | `principal` | Get current contract owner |

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd FarmScore_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy to mainnet:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add authorized oracles:

```clarity
(contract-call? .FarmScore add-oracle 'SP_ORACLE_ADDRESS)
```

2. Verify protocol is enabled:

```clarity
(contract-call? .FarmScore get-protocol-stats)
```

## Security

### Access Control

- **Owner Functions**: Only the contract owner can manage oracles, transfer ownership, and enable/disable the protocol
- **Oracle Functions**: Only authorized oracles (or the owner) can update strategy metrics and farmer scores
- **User Functions**: Any registered farmer can manage their own strategies and mint tokens

### Security Considerations

1. **Oracle Trust**: The protocol relies on trusted oracles to submit accurate performance data. Oracle addresses should be carefully vetted before authorization.

2. **Cooldown Protection**: The 144-block cooldown between score updates prevents rapid score manipulation.

3. **Score Validation**: All score inputs are validated to be within the valid range (0-1000).

4. **Protocol Kill Switch**: The owner can disable the protocol in case of emergencies using `set-protocol-enabled`.

5. **No External Calls**: The contract does not make external contract calls that could introduce reentrancy vulnerabilities.

### Audit Status

This contract has not been formally audited. Use at your own risk. A professional security audit is recommended before mainnet deployment with significant value.

### Best Practices

- Regularly rotate oracle keys
- Monitor protocol statistics for anomalies
- Keep the contract owner key in cold storage
- Test all deployments thoroughly on testnet first

## Data Structures

### Farmer Profile

```clarity
{
  registered-at: uint,
  total-deposits: uint,
  current-score: uint,
  lifetime-earnings: uint,
  strategies-count: uint,
  last-score-update: uint,
  tier: (string-ascii 10)
}
```

### Strategy

```clarity
{
  name: (string-ascii 50),
  created-at: uint,
  apy-score: uint,
  consistency-score: uint,
  risk-score: uint,
  longevity-score: uint,
  total-value-locked: uint,
  is-active: bool
}
```

### Score History Entry

```clarity
{
  score: uint,
  block-height: uint,
  reason: (string-ascii 100)
}
```

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions and support, please open an issue in the repository.
