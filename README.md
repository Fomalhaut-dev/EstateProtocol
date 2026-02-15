# EstateProtocol

A Clarity smart contract for resident ownership democracy, enabling tokenized occupant voting and collective association asset management for community regulation and neighborhood coordination.

## Overview

EstateProtocol is a decentralized governance system built on the Stacks blockchain that empowers residential communities to manage their neighborhoods democratically. The contract implements a token-based voting system where residents receive voting tokens proportional to their stake in the community, enabling transparent and fair decision-making for community affairs, asset management, and collective resources.

## Features

### Resident Management
- Register residents with unique unit identifiers and voting power allocation
- Track active membership status and participation history
- Deactivate residents when they leave the community
- Support for multiple units and varying voting power structures

### Democratic Governance
- Create and manage community governance proposals
- Transparent voting system with weighted voting power
- Configurable quorum requirements (30% participation threshold)
- Majority approval threshold (51% approval needed)
- Time-bound voting periods (approximately 10 days)
- Automated proposal execution based on vote outcomes

### Tokenized Voting Rights
- SIP-010 compliant fungible tokens representing voting power
- Transfer voting tokens between active residents
- Track individual voting power and token balances
- Token symbol: EPRT (EstateProtocol Resident Token)

### Community Asset Management
- Register and track community-owned assets
- Assign asset managers for specific resources
- Maintain asset valuations and descriptions
- Support for diverse asset types (facilities, equipment, common areas)

### Association Treasury
- Collective fund management for community needs
- Resident contributions to shared treasury
- STX-based treasury balance tracking
- Proposal-based fund allocation and spending

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 (Fungible Token)

### Smart Contract Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Voting Period | 1440 blocks | Approximately 10 days (assuming 10-minute blocks) |
| Quorum Percentage | 30% | Minimum voter participation required |
| Approval Threshold | 51% | Minimum approval percentage for proposals to pass |

### Data Structures

**Residents Map**
```clarity
{
  active: bool,
  voting-power: uint,
  joined-at: uint,
  unit-identifier: (string-ascii 50)
}
```

**Proposals Map**
```clarity
{
  proposer: principal,
  title: (string-utf8 100),
  description: (string-utf8 500),
  proposal-type: (string-ascii 20),
  start-block: uint,
  end-block: uint,
  yes-votes: uint,
  no-votes: uint,
  executed: bool,
  target-amount: uint
}
```

**Community Assets Map**
```clarity
{
  asset-type: (string-ascii 30),
  description: (string-utf8 200),
  value: uint,
  manager: principal
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v18 or higher) - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For contract deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EstateProtocol
```

2. Install dependencies:
```bash
cd EstateProtocol_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Generate test coverage report:
```bash
npm run test:report
```

5. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Registering a Resident

The contract owner registers a new resident with voting rights:

```clarity
(contract-call? .EstateProtocol register-resident
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "Unit-101"
  u100)
```

### Creating a Proposal

Active residents can create governance proposals:

```clarity
(contract-call? .EstateProtocol create-proposal
  u"Renovate Community Pool"
  u"Proposal to allocate funds for pool renovation including resurfacing and equipment upgrade"
  "infrastructure"
  u50000)
```

### Voting on a Proposal

Residents vote on active proposals:

```clarity
;; Vote YES
(contract-call? .EstateProtocol vote-on-proposal u0 true)

;; Vote NO
(contract-call? .EstateProtocol vote-on-proposal u0 false)
```

### Executing a Proposal

After the voting period ends and requirements are met:

```clarity
(contract-call? .EstateProtocol execute-proposal u0)
```

### Contributing to Treasury

Residents contribute STX to the community treasury:

```clarity
(contract-call? .EstateProtocol contribute-to-treasury u10000)
```

### Transferring Voting Tokens

Active residents can transfer voting power:

```clarity
(contract-call? .EstateProtocol transfer-voting-tokens
  u25
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Contract Functions Documentation

### Public Functions

#### register-resident
```clarity
(define-public (register-resident
  (resident principal)
  (unit-id (string-ascii 50))
  (initial-voting-power uint)))
```
Registers a new resident with voting rights. Only callable by contract owner.

**Parameters:**
- `resident`: Principal address of the new resident
- `unit-id`: Unique identifier for the residential unit
- `initial-voting-power`: Number of voting tokens to allocate

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-already-resident` (u102): Address is already registered
- `err-invalid-amount` (u108): Invalid voting power amount

---

#### deactivate-resident
```clarity
(define-public (deactivate-resident (resident principal)))
```
Deactivates a resident's membership. Only callable by contract owner.

**Parameters:**
- `resident`: Principal address to deactivate

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner
- `err-not-resident` (u101): Address is not a registered resident

---

#### create-proposal
```clarity
(define-public (create-proposal
  (title (string-utf8 100))
  (description (string-utf8 500))
  (proposal-type (string-ascii 20))
  (target-amount uint)))
```
Creates a new governance proposal. Only active residents can create proposals.

**Parameters:**
- `title`: Proposal title (max 100 characters)
- `description`: Detailed proposal description (max 500 characters)
- `proposal-type`: Category of proposal (e.g., "infrastructure", "policy")
- `target-amount`: Associated amount for financial proposals

**Returns:** `(ok proposal-id)` with the new proposal ID

**Errors:**
- `err-not-resident` (u101): Caller is not an active resident

---

#### vote-on-proposal
```clarity
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool)))
```
Casts a vote on an active proposal. Voting power is weighted by resident's token balance.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-yes`: true for YES vote, false for NO vote

**Returns:** `(ok true)` on success

**Errors:**
- `err-proposal-not-found` (u104): Proposal does not exist
- `err-not-resident` (u101): Caller is not an active resident
- `err-proposal-expired` (u105): Voting period has ended
- `err-proposal-concluded` (u106): Proposal already executed
- `err-already-voted` (u107): Voter already cast a vote

---

#### execute-proposal
```clarity
(define-public (execute-proposal (proposal-id uint)))
```
Executes a proposal after voting period ends, if quorum and approval thresholds are met.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `err-proposal-not-found` (u104): Proposal does not exist
- `err-proposal-expired` (u105): Voting period has not ended
- `err-proposal-concluded` (u106): Proposal already executed
- `err-insufficient-votes` (u103): Quorum or approval threshold not met

---

#### contribute-to-treasury
```clarity
(define-public (contribute-to-treasury (amount uint)))
```
Transfers STX from resident to community treasury.

**Parameters:**
- `amount`: Amount of STX to contribute (in micro-STX)

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-resident` (u101): Caller is not an active resident
- `err-invalid-amount` (u108): Invalid contribution amount

---

#### register-asset
```clarity
(define-public (register-asset
  (asset-id (string-ascii 50))
  (asset-type (string-ascii 30))
  (description (string-utf8 200))
  (value uint)
  (manager principal)))
```
Registers a community asset. Only callable by contract owner.

**Parameters:**
- `asset-id`: Unique identifier for the asset
- `asset-type`: Category of asset
- `description`: Asset description
- `value`: Estimated value in STX
- `manager`: Principal responsible for managing the asset

**Returns:** `(ok true)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not the contract owner

---

#### transfer-voting-tokens
```clarity
(define-public (transfer-voting-tokens (amount uint) (recipient principal)))
```
Transfers voting tokens from sender to another resident.

**Parameters:**
- `amount`: Number of tokens to transfer
- `recipient`: Receiving resident's principal

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-resident` (u101): Sender or recipient is not an active resident
- `err-not-enough-tokens` (u110): Insufficient token balance

---

### Read-Only Functions

#### get-resident-info
```clarity
(define-read-only (get-resident-info (resident principal)))
```
Retrieves information about a resident.

**Returns:** `(ok (some resident-data))` or `(ok none)`

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves details of a specific proposal.

**Returns:** `(ok (some proposal-data))` or `(ok none)`

---

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves a specific vote record.

**Returns:** `(ok (some vote-data))` or `(ok none)`

---

#### get-asset
```clarity
(define-read-only (get-asset (asset-id (string-ascii 50))))
```
Retrieves information about a community asset.

**Returns:** `(ok (some asset-data))` or `(ok none)`

---

#### get-total-residents
```clarity
(define-read-only (get-total-residents))
```
Returns the total number of active residents.

**Returns:** `(ok uint)`

---

#### get-treasury-balance
```clarity
(define-read-only (get-treasury-balance))
```
Returns the current association treasury balance.

**Returns:** `(ok uint)`

---

#### get-proposal-count
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.

**Returns:** `(ok uint)`

---

#### check-quorum
```clarity
(define-read-only (check-quorum (proposal-id uint)))
```
Checks if a proposal has reached the required quorum.

**Returns:** `(ok bool)`

**Errors:**
- `err-proposal-not-found` (u104): Proposal does not exist

---

#### check-approval
```clarity
(define-read-only (check-approval (proposal-id uint)))
```
Checks if a proposal has reached the approval threshold.

**Returns:** `(ok bool)`

**Errors:**
- `err-proposal-not-found` (u104): Proposal does not exist

---

#### get-balance
```clarity
(define-read-only (get-balance (account principal)))
```
Returns the voting token balance for an account.

**Returns:** `(ok uint)`

---

#### get-token-name
```clarity
(define-read-only (get-token-name))
```
Returns the name of the voting token.

**Returns:** `(ok "EstateProtocol Resident Token")`

---

#### get-token-symbol
```clarity
(define-read-only (get-token-symbol))
```
Returns the symbol of the voting token.

**Returns:** `(ok "EPRT")`

---

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`

2. Check the deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

4. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

### Using Stacks CLI

1. Build the contract:
```bash
clarinet check
```

2. Deploy using the Stacks CLI:
```bash
stx deploy_contract EstateProtocol EstateProtocol.clar \
  --network testnet \
  --private-key <your-private-key>
```

### Post-Deployment Steps

1. Verify the contract deployment on a Stacks explorer
2. Register initial residents using the `register-resident` function
3. Configure community assets if applicable
4. Communicate contract address to residents for wallet integration

## Security Notes

### Access Control
- Only the contract owner can register/deactivate residents
- Only the contract owner can register community assets
- Only active residents can create proposals and vote
- Only active residents can transfer voting tokens

### Voting Security
- One vote per resident per proposal
- Votes cannot be changed once cast
- Voting power is recorded at the time of voting
- Proposals cannot be executed until voting period ends

### Financial Security
- Treasury contributions are irreversible
- STX transfers use the built-in `stx-transfer?` function
- All transfers are recorded on-chain

### Known Limitations

1. **Voting Power Calculation**: The `calculate-total-voting-power` function uses a simplified approach. For production deployments, consider implementing a more precise calculation that iterates through all active residents.

2. **No Vote Delegation**: The current implementation does not support delegating voting power to other residents.

3. **Immutable Proposals**: Once created, proposals cannot be modified or cancelled.

4. **Static Voting Period**: The voting period is hardcoded and cannot be adjusted per proposal.

5. **No Partial Execution**: Proposals are binary (executed or not) without support for partial implementation.

### Best Practices

- Regularly audit resident membership and voting power allocations
- Maintain off-chain records of proposal discussions and decisions
- Test all proposals on testnet before mainnet deployment
- Implement proper key management for the contract owner account
- Consider implementing time-locks for critical governance actions
- Document all community rules and voting procedures
- Establish clear processes for dispute resolution

### Recommendations for Production

1. Enhance the voting power calculation for accurate quorum checks
2. Implement proposal cancellation mechanism for the proposer
3. Add proposal amendment functionality before voting begins
4. Consider implementing vote delegation features
5. Add events/logging for all critical state changes
6. Implement emergency pause functionality for security incidents
7. Add support for different proposal types with varying requirements
8. Consider implementing gradual voting power decay or renewal

## License

Please refer to the license file in this repository for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs, feature requests, or improvements.

## Support

For questions, issues, or discussions about EstateProtocol, please open an issue in this repository.

---

**Version**: 1.0.0
**Contract Language**: Clarity
**Blockchain**: Stacks
