# DelegateGov

A proxy voting solution enabling remote shareholder participation in corporate decisions through tokenized voting rights and delegated voting mechanisms on the Stacks blockchain.

## Overview

DelegateGov is a comprehensive corporate governance smart contract that implements a tokenized voting system with delegation capabilities. Built with Clarity on the Stacks blockchain, it enables organizations to manage shareholder voting rights, create proposals, and facilitate both direct and delegated voting in a transparent and secure manner.

## Features

- **Tokenized Voting Rights**: Fungible token-based voting shares that represent shareholder voting power
- **Proposal Management**: Create, track, and manage corporate proposals with customizable voting periods
- **Direct Voting**: Shareholders can directly vote on proposals using their voting shares
- **Delegated Voting**: Shareholders can delegate their voting rights to trusted representatives
- **Vote Tracking**: Comprehensive tracking of all votes cast on proposals
- **Share Management**: Issue and transfer voting shares with owner controls
- **Proposal Analytics**: Real-time vote counting and proposal status tracking
- **Time-Based Voting**: Block height-based voting periods ensure fair participation windows
- **Double-Voting Prevention**: Built-in safeguards prevent duplicate voting on proposals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Name**: DelegateGov
- **Token Standard**: Fungible Token (SIP-010 compatible)

### Key Components

#### Fungible Token
- **voting-shares**: Represents voting power in the governance system

#### Data Structures

**Proposals**
- Unique ID-based proposal tracking
- Proposer, title, and description metadata
- Vote tallies (for/against)
- Start and end block heights
- Execution and active status flags

**Votes**
- Composite key tracking (proposal ID + voter)
- Vote direction (for/against)
- Number of shares used for voting

**Delegations**
- Delegator to delegate mapping
- Active/inactive delegation status

#### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller lacks required authorization |
| u102 | err-invalid-proposal | Proposal does not exist or is invalid |
| u103 | err-proposal-expired | Voting period has ended |
| u104 | err-proposal-not-active | Proposal is not currently active |
| u105 | err-already-voted | Voter has already cast a vote |
| u106 | err-insufficient-shares | Insufficient voting shares |
| u107 | err-invalid-delegation | Invalid or inactive delegation |
| u108 | err-proposal-ended | Proposal has already ended |
| u109 | err-invalid-amount | Invalid share amount provided |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DelegateGov
```

2. Install dependencies:
```bash
cd DelegateGov_contract
npm install
```

3. Verify the contract:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Contract

Initialize the contract with initial voting shares:

```clarity
(contract-call? .DelegateGov initialize u1000000)
```

### Issue Voting Shares

Owner can issue voting shares to shareholders:

```clarity
(contract-call? .DelegateGov issue-shares 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u10000)
```

### Transfer Shares

Shareholders can transfer their voting shares:

```clarity
(contract-call? .DelegateGov transfer-shares u500 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Create a Proposal

Any shareholder can create a proposal (voting period in blocks):

```clarity
(contract-call? .DelegateGov create-proposal
  "Increase Marketing Budget"
  "Proposal to allocate additional 100,000 USD for Q1 marketing initiatives"
  u144) ;; ~1 day voting period (144 blocks)
```

### Cast a Vote

Shareholders vote directly on proposals:

```clarity
;; Vote in favor
(contract-call? .DelegateGov cast-vote u1 true)

;; Vote against
(contract-call? .DelegateGov cast-vote u1 false)
```

### Delegate Voting Rights

Shareholders can delegate their voting power:

```clarity
(contract-call? .DelegateGov delegate-voting-rights 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Vote as Delegate

Delegates vote on behalf of delegators:

```clarity
(contract-call? .DelegateGov vote-as-delegate
  u1  ;; proposal-id
  true  ;; vote-for
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM) ;; delegator
```

### Revoke Delegation

Shareholders can revoke their delegation at any time:

```clarity
(contract-call? .DelegateGov revoke-delegation)
```

### Close a Proposal

Proposer or owner can close a proposal after voting ends:

```clarity
(contract-call? .DelegateGov close-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize**
```clarity
(define-public (initialize (initial-shares uint)))
```
Initializes the contract and mints initial voting shares to the contract owner.
- Parameters: `initial-shares` - Number of initial shares to mint
- Access: Contract owner only
- Returns: `(ok true)` on success

**issue-shares**
```clarity
(define-public (issue-shares (recipient principal) (amount uint)))
```
Issues new voting shares to a shareholder.
- Parameters:
  - `recipient` - Address to receive shares
  - `amount` - Number of shares to issue
- Access: Contract owner only
- Returns: `(ok true)` on success

**transfer-shares**
```clarity
(define-public (transfer-shares (amount uint) (recipient principal)))
```
Transfers voting shares from sender to recipient.
- Parameters:
  - `amount` - Number of shares to transfer
  - `recipient` - Address to receive shares
- Access: Any shareholder
- Returns: Standard FT transfer response

#### Proposal Functions

**create-proposal**
```clarity
(define-public (create-proposal (title (string-ascii 256)) (description (string-ascii 1024)) (voting-period uint)))
```
Creates a new governance proposal.
- Parameters:
  - `title` - Proposal title (max 256 characters)
  - `description` - Proposal description (max 1024 characters)
  - `voting-period` - Voting duration in blocks
- Access: Any shareholder
- Returns: `(ok proposal-id)` on success

**close-proposal**
```clarity
(define-public (close-proposal (proposal-id uint)))
```
Closes a proposal after the voting period ends.
- Parameters: `proposal-id` - ID of the proposal to close
- Access: Proposal creator or contract owner
- Returns: `(ok true)` on success

#### Voting Functions

**cast-vote**
```clarity
(define-public (cast-vote (proposal-id uint) (vote-for bool)))
```
Casts a direct vote on a proposal.
- Parameters:
  - `proposal-id` - ID of the proposal
  - `vote-for` - true for yes, false for no
- Access: Shareholders who have not delegated voting rights
- Returns: `(ok true)` on success

**vote-as-delegate**
```clarity
(define-public (vote-as-delegate (proposal-id uint) (vote-for bool) (delegator principal)))
```
Casts a vote on behalf of a delegator.
- Parameters:
  - `proposal-id` - ID of the proposal
  - `vote-for` - true for yes, false for no
  - `delegator` - Address of the principal who delegated voting rights
- Access: Designated delegates only
- Returns: `(ok true)` on success

#### Delegation Functions

**delegate-voting-rights**
```clarity
(define-public (delegate-voting-rights (delegate principal)))
```
Delegates voting rights to another address.
- Parameters: `delegate` - Address to delegate voting rights to
- Access: Any shareholder
- Returns: `(ok true)` on success

**revoke-delegation**
```clarity
(define-public (revoke-delegation))
```
Revokes an active delegation.
- Parameters: None
- Access: Shareholders with active delegations
- Returns: `(ok true)` on success

### Read-Only Functions

**get-proposal**
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Returns complete proposal information.
- Returns: Optional proposal data structure

**get-vote**
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Returns vote information for a specific voter on a proposal.
- Returns: Optional vote data structure

**get-shares**
```clarity
(define-read-only (get-shares (account principal)))
```
Returns voting share balance for an account.
- Returns: `(ok uint)` share balance

**get-delegation**
```clarity
(define-read-only (get-delegation (delegator principal)))
```
Returns delegation information for an account.
- Returns: Optional delegation data structure

**get-total-shares**
```clarity
(define-read-only (get-total-shares))
```
Returns total voting shares issued.
- Returns: `(ok uint)` total shares

**get-proposal-count**
```clarity
(define-read-only (get-proposal-count))
```
Returns the total number of proposals created.
- Returns: `(ok uint)` proposal count

**proposal-passed**
```clarity
(define-read-only (proposal-passed (proposal-id uint)))
```
Checks if a proposal has more votes for than against.
- Returns: `(ok bool)` true if passed

**get-proposal-status**
```clarity
(define-read-only (get-proposal-status (proposal-id uint)))
```
Returns comprehensive proposal status information.
- Returns: Object with active, ended, vote counts, and passed status

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `DelegateGov_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
cd DelegateGov_contract
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet console
```

### Mainnet Deployment

1. Configure your mainnet settings in `DelegateGov_contract/settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Deploy using Clarinet:
```bash
cd DelegateGov_contract
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Setup

1. Initialize the contract with initial shares:
```bash
stacks-cli call <contract-address> DelegateGov initialize <initial-shares>
```

2. Issue shares to initial shareholders as needed

3. Document the deployed contract address for frontend integration

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract owner can initialize the contract and issue new voting shares
- **Shareholder Requirements**: Proposal creation and voting require holding voting shares
- **Delegation Validation**: Votes through delegation are validated to ensure active delegation status

### Voting Integrity

- **Double-Voting Prevention**: The contract prevents any voter from casting multiple votes on the same proposal
- **Delegation Conflicts**: Shareholders cannot vote directly if they have active delegations
- **Time Constraints**: Proposals enforce start and end block heights to ensure fair voting periods
- **Share Snapshot**: Vote weight is determined by share balance at the time of voting

### Best Practices

1. **Proposal Duration**: Set reasonable voting periods to allow adequate participation time (recommended: 144-1008 blocks or 1-7 days)

2. **Delegation Management**: Review and manage delegations regularly; revoke delegations before voting directly

3. **Share Distribution**: Monitor total shares issued to prevent dilution of voting power

4. **Proposal Review**: Thoroughly review proposal details before voting

5. **Access Key Security**: Protect private keys with custody solutions appropriate for governance tokens

### Known Limitations

- Proposals cannot be modified after creation
- Vote weights are based on current balance, not snapshot at proposal creation
- No quorum requirements are enforced at the contract level
- Delegation is all-or-nothing (cannot delegate partial voting power)

### Audit Recommendations

Before production deployment, consider:
- Professional smart contract audit
- Formal verification of critical functions
- Comprehensive integration testing
- Community review period
- Gradual rollout with monitoring

## License

This project is licensed under the MIT License.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions and support, please open an issue in the project repository.
