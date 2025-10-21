# SovRisk

A decentralized risk-weighted synthetic token system for tracking and trading sovereign risk exposure on the Stacks blockchain. SovRisk enables users to take long or short positions on country-specific risk metrics, combining political stability scores, sovereign credit events, and conflict indices into composite risk assessments.

## Overview

SovRisk creates a transparent, immutable framework for monitoring sovereign risk through blockchain technology. The system allows authorized oracles to update risk metrics for registered countries, while users can speculate on or hedge against changes in sovereign risk profiles through synthetic positions.

## Features

- **Multi-Factor Risk Assessment**: Combines three weighted risk components:
  - Political Stability Score (40% weight)
  - Credit Event Score (35% weight)
  - Conflict Index Score (25% weight)

- **Synthetic Position Trading**:
  - Open long positions (betting risk will decrease)
  - Open short positions (betting risk will increase)
  - Close positions with automatic P&L calculation

- **Country Risk Tracking**: Register and monitor multiple countries with metadata including country codes, names, and regions

- **Oracle System**: Whitelist-based oracle authorization for secure risk score updates

- **SIP-010 Fungible Token**: Native sovrisk-token for position tracking and settlements

- **Administrative Controls**:
  - Contract pause/unpause functionality
  - Risk adjustment factor configuration
  - Country activation/deactivation
  - Oracle authorization management

- **Real-Time P&L Calculation**: Track profit and loss based on risk score movements relative to entry positions

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Token Standard**: SIP-010 (Fungible Token)

### Risk Scoring System

- **Score Range**: 0-100 (lower scores indicate higher risk)
- **Risk Weights**:
  - Political Stability: 40%
  - Credit Events: 35%
  - Conflict Index: 25%

### Contract Architecture

**Data Structures**:
- `country-risk-data`: Stores individual and composite risk scores per country
- `user-positions`: Tracks long/short positions per user per country
- `authorized-oracles`: Manages oracle whitelist
- `country-metadata`: Country registration information

**Token**:
- Fungible token (`sovrisk-token`) minted when positions are opened
- Burned when positions are closed

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v14 or higher)
- npm or yarn

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SovRisk
```

2. Navigate to the contract directory:
```bash
cd SovRisk_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Country

Only the contract owner can register new countries:

```clarity
(contract-call? .SovRisk register-country "USA" "United States" "North America")
(contract-call? .SovRisk register-country "GBR" "United Kingdom" "Europe")
(contract-call? .SovRisk register-country "JPN" "Japan" "Asia")
```

### Authorizing an Oracle

The contract owner must authorize oracles before they can update risk scores:

```clarity
(contract-call? .SovRisk authorize-oracle 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Updating Risk Scores

Authorized oracles update country risk metrics:

```clarity
(contract-call? .SovRisk update-risk-scores
  "USA"    ;; country-code
  u75      ;; political-stability-score
  u80      ;; credit-event-score
  u85)     ;; conflict-index-score
```

This will calculate a composite score: (75 * 0.40) + (80 * 0.35) + (85 * 0.25) = 78.25

### Opening Positions

**Long Position** (expecting risk to decrease / scores to improve):
```clarity
(contract-call? .SovRisk open-long-position "USA" u1000)
```

**Short Position** (expecting risk to increase / scores to deteriorate):
```clarity
(contract-call? .SovRisk open-short-position "USA" u1000)
```

### Closing Positions

```clarity
(contract-call? .SovRisk close-long-position "USA" u500)
(contract-call? .SovRisk close-short-position "USA" u500)
```

### Querying Data

**Get Country Risk Score**:
```clarity
(contract-call? .SovRisk get-country-risk-score "USA")
```

**Get Full Country Data**:
```clarity
(contract-call? .SovRisk get-country-data "USA")
```

**Get User Position**:
```clarity
(contract-call? .SovRisk get-user-position 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "USA")
```

**Calculate Position P&L**:
```clarity
(contract-call? .SovRisk calculate-position-pnl 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "USA")
```

**Get Token Balance**:
```clarity
(contract-call? .SovRisk get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Get Contract State**:
```clarity
(contract-call? .SovRisk get-contract-state)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions (Owner Only)

**`register-country`**
```clarity
(register-country (country-code (string-ascii 3))
                 (country-name (string-ascii 50))
                 (region (string-ascii 30)))
```
Registers a new country for risk tracking with default scores of 50.

**`authorize-oracle`**
```clarity
(authorize-oracle (oracle principal))
```
Grants oracle privileges to an address for updating risk scores.

**`revoke-oracle`**
```clarity
(revoke-oracle (oracle principal))
```
Removes oracle privileges from an address.

**`set-contract-paused`**
```clarity
(set-contract-paused (paused bool))
```
Pauses or unpauses the contract, preventing position operations when paused.

**`set-risk-adjustment-factor`**
```clarity
(set-risk-adjustment-factor (factor uint))
```
Sets the global risk adjustment factor (100 = 1.0x multiplier).

**`deactivate-country`**
```clarity
(deactivate-country (country-code (string-ascii 3)))
```
Deactivates a country, preventing new positions.

#### Oracle Functions

**`update-risk-scores`**
```clarity
(update-risk-scores (country-code (string-ascii 3))
                   (political-score uint)
                   (credit-score uint)
                   (conflict-score uint))
```
Updates risk scores for a country. All scores must be 0-100. Returns the calculated composite score.

#### Position Management Functions

**`open-long-position`**
```clarity
(open-long-position (country-code (string-ascii 3)) (amount uint))
```
Opens a long position, minting sovrisk-tokens. Profits when risk scores increase.

**`open-short-position`**
```clarity
(open-short-position (country-code (string-ascii 3)) (amount uint))
```
Opens a short position, minting sovrisk-tokens. Profits when risk scores decrease.

**`close-long-position`**
```clarity
(close-long-position (country-code (string-ascii 3)) (amount uint))
```
Closes a long position, burning sovrisk-tokens.

**`close-short-position`**
```clarity
(close-short-position (country-code (string-ascii 3)) (amount uint))
```
Closes a short position, burning sovrisk-tokens.

### Read-Only Functions

**`get-country-risk-score`**
```clarity
(get-country-risk-score (country-code (string-ascii 3)))
```
Returns the composite risk score for a country.

**`get-country-data`**
```clarity
(get-country-data (country-code (string-ascii 3)))
```
Returns all risk data for a country including individual component scores.

**`get-country-metadata`**
```clarity
(get-country-metadata (country-code (string-ascii 3)))
```
Returns metadata (name, region, registration status) for a country.

**`get-user-position`**
```clarity
(get-user-position (user principal) (country-code (string-ascii 3)))
```
Returns position details for a specific user and country.

**`calculate-position-pnl`**
```clarity
(calculate-position-pnl (user principal) (country-code (string-ascii 3)))
```
Calculates current P&L for a user's position based on risk score changes.

**`is-authorized-oracle`**
```clarity
(is-authorized-oracle (oracle principal))
```
Checks if an address is an authorized oracle.

**`get-balance`**
```clarity
(get-balance (account principal))
```
Returns sovrisk-token balance for an account.

**`get-total-supply`**
```clarity
(get-total-supply)
```
Returns total supply of sovrisk-tokens.

**`get-contract-state`**
```clarity
(get-contract-state)
```
Returns contract configuration including pause status, total countries, and risk adjustment factor.

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-authorized | Oracle authorization required |
| u102 | err-invalid-country | Country code not registered |
| u103 | err-invalid-score | Score outside valid range (0-100) |
| u104 | err-insufficient-balance | Insufficient position balance |
| u105 | err-already-exists | Country already registered |
| u106 | err-not-found | Resource not found |
| u107 | err-invalid-amount | Amount must be greater than zero |
| u108 | err-paused | Contract is paused |

## Deployment Guide

### Local Development (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .SovRisk get-contract-state)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure comprehensive testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Important post-deployment steps:
   - Authorize production oracles
   - Register initial countries
   - Verify all administrative controls
   - Monitor initial transactions

## Security Notes

### Critical Security Considerations

1. **Oracle Trust Model**: The system relies on authorized oracles for accurate risk data. Compromised oracles can manipulate scores and affect positions. Implement multi-oracle consensus mechanisms in production.

2. **Owner Privileges**: The contract owner has significant control including:
   - Pausing the contract
   - Authorizing/revoking oracles
   - Adjusting risk factors
   - Consider implementing a multi-sig wallet or DAO governance for the owner role.

3. **No Price Oracle**: The contract does not include price oracles or automated settlements. P&L is calculated but not automatically realized.

4. **Token Minting**: Tokens are minted when positions are opened. Ensure proper controls on position sizes to prevent excessive token supply.

5. **Integer Arithmetic**: Clarity uses integer arithmetic. Score calculations involving division may result in rounding. The composite risk calculation truncates decimals.

6. **Position Tracking**: User positions track entry risk scores but do not implement automatic liquidation or margin requirements.

7. **Country Deactivation**: Deactivating a country does not automatically close existing positions. Users must manually close positions.

### Best Practices

- **Oracle Selection**: Use reputable, independent data providers as oracles
- **Regular Audits**: Conduct periodic security audits of the contract
- **Monitoring**: Implement off-chain monitoring for unusual activity
- **Testing**: Thoroughly test all edge cases before mainnet deployment
- **Documentation**: Maintain clear documentation of oracle data sources and update frequencies
- **Rate Limiting**: Consider implementing rate limits for position operations
- **Emergency Procedures**: Define clear procedures for pausing the contract in emergencies

### Known Limitations

- No automatic position settlement or liquidation
- No built-in dispute resolution mechanism
- Oracle updates are not time-locked
- No maximum position size limits
- Country codes are limited to 3 ASCII characters
- Risk adjustment factor changes affect all countries globally

## License

Specify your license here.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Contact

For questions, issues, or oracle partnership inquiries, please contact the project maintainers.

## Disclaimer

This smart contract system is provided as-is for tracking sovereign risk exposure. Users should conduct their own due diligence and understand the risks involved in using decentralized synthetic position systems. The risk scores and position outcomes depend on oracle data accuracy and blockchain operation. This is not financial advice.
