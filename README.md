# CurriculumVote

Educational pathway governance protocol for academic program development and course offering prioritization via stakeholder voting and curriculum oracles.

## Overview

CurriculumVote is a decentralized governance smart contract built on the Stacks blockchain using the Clarity language. It enables educational institutions to democratize curriculum decisions by allowing stakeholders (students, faculty, administrators, and industry partners) to propose and vote on academic program changes with weighted voting power and external oracle validation.

## Features

### Stakeholder Management
- **Multi-tier stakeholder system**: Support for four stakeholder types (Student, Faculty, Admin, Industry)
- **Weighted voting**: Configurable voting weights (1-100) per stakeholder
- **Registration tracking**: Block-height-based registration timestamps
- **Active status management**: Ability to activate/deactivate stakeholders

### Proposal System
- **Five proposal types supported**:
  - New Course Creation
  - Course Modification
  - Course Removal
  - New Program Creation
  - Program Modification
- **Comprehensive proposal metadata**: Title, description, course code, and department tracking
- **Configurable voting duration**: Minimum voting period enforcement
- **Dual-metric voting**: Tracks both vote counts and weighted totals

### Curriculum Oracles
- **External validation system**: Authorized oracles can validate proposals
- **Oracle management**: Add/revoke oracle authorization
- **Validation tracking**: Notes and timestamps for each validation
- **Validation statistics**: Track validation count per oracle

### Voting Mechanics
- **Weighted majority voting**: Approval based on weighted vote totals
- **One vote per stakeholder**: Prevents double voting
- **Time-bound voting**: Block-height-based voting periods
- **Finalization requirements**: Oracle validation required for approval

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Default Voting Period | 144 blocks (~1 day) |
| Default Quorum | 30% |
| Max Voting Weight | 100 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not the contract owner |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-ALREADY-VOTED | Stakeholder has already voted on this proposal |
| u103 | ERR-VOTING-CLOSED | Voting period has ended |
| u104 | ERR-VOTING-STILL-OPEN | Cannot finalize while voting is open |
| u105 | ERR-INVALID-PROPOSAL | Invalid proposal type or parameters |
| u106 | ERR-NOT-STAKEHOLDER | Caller is not a registered/active stakeholder |
| u107 | ERR-ORACLE-NOT-AUTHORIZED | Oracle is not authorized |
| u108 | ERR-ALREADY-FINALIZED | Proposal has already been finalized |
| u109 | ERR-INVALID-WEIGHT | Invalid voting weight value |

### Constants

**Stakeholder Types:**
- `STAKEHOLDER-STUDENT` (u1)
- `STAKEHOLDER-FACULTY` (u2)
- `STAKEHOLDER-ADMIN` (u3)
- `STAKEHOLDER-INDUSTRY` (u4)

**Proposal Types:**
- `PROPOSAL-NEW-COURSE` (u1)
- `PROPOSAL-MODIFY-COURSE` (u2)
- `PROPOSAL-REMOVE-COURSE` (u3)
- `PROPOSAL-NEW-PROGRAM` (u4)
- `PROPOSAL-MODIFY-PROGRAM` (u5)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/CurriculumVote.git
cd CurriculumVote
```

2. Install dependencies:
```bash
cd CurriculumVote_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Stakeholder (Admin Only)

```clarity
;; Register a faculty member with voting weight of 50
(contract-call? .CurriculumVote register-stakeholder
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u2  ;; STAKEHOLDER-FACULTY
    u50 ;; voting weight
)
```

### Create a Curriculum Proposal

```clarity
;; Create a new course proposal
(contract-call? .CurriculumVote create-proposal
    "Introduction to Blockchain"           ;; title
    "A foundational course covering blockchain technology, consensus mechanisms, and smart contracts"  ;; description
    u1                                      ;; PROPOSAL-NEW-COURSE
    "CS301"                                 ;; course code
    "Computer Science"                      ;; department
    u288                                    ;; voting duration (~2 days)
)
```

### Cast a Vote

```clarity
;; Vote in favor of proposal #1
(contract-call? .CurriculumVote cast-vote u1 true)

;; Vote against proposal #1
(contract-call? .CurriculumVote cast-vote u1 false)
```

### Authorize an Oracle

```clarity
;; Authorize an accreditation body as oracle
(contract-call? .CurriculumVote authorize-oracle
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    "Regional Accreditation Board"
)
```

### Oracle Validates a Proposal

```clarity
;; Oracle validates proposal #1
(contract-call? .CurriculumVote validate-proposal
    u1    ;; proposal-id
    true  ;; is-valid
    "Meets accreditation standards for credit hours and prerequisites"
)
```

### Finalize a Proposal

```clarity
;; Finalize proposal after voting ends
(contract-call? .CurriculumVote finalize-proposal u1)
```

### Query Functions

```clarity
;; Get proposal details
(contract-call? .CurriculumVote get-proposal u1)

;; Check if voting is still open
(contract-call? .CurriculumVote is-voting-open u1)

;; Get stakeholder information
(contract-call? .CurriculumVote get-stakeholder 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get vote details
(contract-call? .CurriculumVote get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-stakeholder` | `account: principal, stakeholder-type: uint, voting-weight: uint` | Register a new stakeholder (admin only) |
| `deactivate-stakeholder` | `account: principal` | Deactivate an existing stakeholder (admin only) |

#### Proposal Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title, description, proposal-type, course-code, department, voting-duration` | Create a new curriculum proposal |
| `cast-vote` | `proposal-id: uint, vote-for: bool` | Cast a vote on an active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize a proposal after voting ends |

#### Oracle Management

| Function | Parameters | Description |
|----------|------------|-------------|
| `authorize-oracle` | `oracle: principal, name: string-ascii` | Authorize a new curriculum oracle (admin only) |
| `revoke-oracle` | `oracle: principal` | Revoke oracle authorization (admin only) |
| `validate-proposal` | `proposal-id: uint, is-valid: bool, notes: string-ascii` | Oracle validates a proposal |

#### Configuration

| Function | Parameters | Description |
|----------|------------|-------------|
| `set-min-voting-period` | `new-period: uint` | Update minimum voting period (admin only) |
| `set-quorum-percentage` | `new-quorum: uint` | Update quorum percentage (admin only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Proposal details or none |
| `get-stakeholder` | `account: principal` | Stakeholder info or none |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote details or none |
| `get-oracle` | `oracle: principal` | Oracle info or none |
| `get-oracle-validation` | `proposal-id: uint, oracle: principal` | Validation details or none |
| `get-proposal-count` | none | Current proposal counter |
| `get-total-stakeholders` | none | Total active stakeholders |
| `get-min-voting-period` | none | Minimum voting period in blocks |
| `get-quorum-percentage` | none | Required quorum percentage |
| `is-voting-open` | `proposal-id: uint` | Boolean indicating if voting is active |
| `is-contract-owner` | `account: principal` | Boolean indicating ownership |

## Deployment Guide

### Local Development (Devnet)

1. Start the local Clarinet console:
```bash
cd CurriculumVote_contract
clarinet console
```

2. The contract is automatically deployed in the console environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or create a `Testnet.toml`:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "<your-testnet-mnemonic>"
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Create `settings/Mainnet.toml` with your mainnet configuration:
```toml
[network]
name = "mainnet"
deployment_fee_rate = 10

[accounts.deployer]
mnemonic = "<your-mainnet-mnemonic>"
```

2. Generate and review the deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Apply the deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deploying, the contract owner should:

1. Register initial stakeholders with appropriate types and weights
2. Authorize trusted curriculum oracles
3. Configure voting parameters if defaults are not suitable

## Security Notes

### Access Control
- Contract ownership is set at deployment time to `tx-sender`
- Only the contract owner can register/deactivate stakeholders
- Only the contract owner can authorize/revoke oracles
- Only the contract owner can modify voting parameters

### Voting Integrity
- Each stakeholder can only vote once per proposal
- Votes cannot be changed once cast
- Voting is only allowed during the active voting period
- Proposals cannot be finalized until the voting period ends

### Oracle Validation
- Proposals require oracle validation to be approved
- Multiple oracles can validate the same proposal
- Oracle authorization can be revoked but past validations remain

### Known Limitations
- No delegation of voting power
- No proposal amendment mechanism
- Stakeholder weights are fixed after registration (require deactivation/re-registration to change)
- Quorum percentage is configured but not enforced in finalization logic

### Best Practices
- Use separate accounts for contract ownership and regular operations
- Regularly audit oracle authorizations
- Monitor proposal activity for unusual voting patterns
- Consider implementing time-locks for administrative actions in production environments

## Project Structure

```
CurriculumVote/
├── README.md
├── .gitignore
└── CurriculumVote_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── CurriculumVote.clar
    ├── settings/
    │   └── [network configurations]
    └── tests/
        └── [test files]
```

## License

This project is open source. Please refer to the LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with clear descriptions of changes and ensure all tests pass before submission.
