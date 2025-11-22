# WorkplaceDAO

A decentralized autonomous organization (DAO) smart contract for workplace governance, enabling transparent company rule-making and employee handbook voting on the Stacks blockchain. The contract features participation incentives and transparent policy update mechanics to encourage active employee engagement in organizational decision-making.

## Overview

WorkplaceDAO transforms traditional workplace governance by implementing a blockchain-based voting system where employees can propose, vote on, and enact company policies democratically. The contract incentivizes participation through micro-STX rewards and ensures transparency by maintaining an immutable record of all proposals, votes, and enacted policies.

## Features

- **Employee Registry Management**: Contract owner can add and remove employees from the DAO
- **Democratic Proposal System**: Active employees can create policy proposals with detailed descriptions and categorization
- **Transparent Voting Mechanism**: One-employee-one-vote system with public vote recording
- **Quorum Requirements**: Minimum 30% participation threshold ensures legitimate policy changes
- **Automatic Execution**: Proposals are executed after voting period ends if quorum is met
- **Participation Rewards**: Employees earn 1 STX (1,000,000 micro-STX) for each vote cast
- **Policy Archive**: Permanent record of all enacted policies with timestamps and enactment details
- **Vote Tracking**: Individual vote history and employee participation statistics
- **Time-Bound Voting**: Voting periods last approximately 1 week (1,008 blocks)
- **Double-Vote Prevention**: Built-in safeguards against duplicate voting

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Contract Version**: 1.0.0

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| `VOTING-DURATION` | 1,008 blocks | Approximately 1 week (10 min/block) |
| `MIN-QUORUM` | 30% | Minimum participation for valid votes |
| `PARTICIPATION-REWARD` | 1,000,000 micro-STX | Reward per vote cast (1 STX) |

### Data Structures

#### Employees Map
```clarity
{
  active: bool,           // Employment status
  join-block: uint,       // Block height when added
  votes-cast: uint,       // Total votes participated in
  rewards-earned: uint    // Total micro-STX earned
}
```

#### Proposals Map
```clarity
{
  proposer: principal,              // Employee who created proposal
  title: (string-ascii 100),        // Proposal title
  description: (string-utf8 500),   // Detailed description
  policy-type: (string-ascii 50),   // Category/type of policy
  start-block: uint,                // Voting start block
  end-block: uint,                  // Voting end block
  votes-for: uint,                  // Number of yes votes
  votes-against: uint,              // Number of no votes
  executed: bool,                   // Whether proposal has been executed
  passed: bool                      // Whether proposal passed
}
```

#### Votes Map
```clarity
{
  vote: bool,           // true = for, false = against
  block-height: uint    // When vote was cast
}
```

#### Policies Map
```clarity
{
  proposal-id: uint,              // Reference to original proposal
  title: (string-ascii 100),      // Policy title
  content: (string-utf8 500),     // Policy content
  enacted-at: uint,               // Block height of enactment
  enacted-by: principal           // Who executed the proposal
}
```

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR-NOT-AUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR-PROPOSAL-NOT-FOUND` | Proposal ID doesn't exist |
| u102 | `ERR-ALREADY-VOTED` | Employee already voted on proposal |
| u103 | `ERR-VOTING-ENDED` | Voting period has concluded |
| u104 | `ERR-VOTING-ACTIVE` | Cannot execute while voting is active |
| u105 | `ERR-NOT-EMPLOYEE` | Caller is not an active employee |
| u106 | `ERR-ALREADY-EMPLOYEE` | Employee already registered |
| u107 | `ERR-INVALID-PARAMETERS` | Invalid function parameters |
| u108 | `ERR-INSUFFICIENT-VOTES` | Quorum not met |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v18 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorkplaceDAO
```

2. Install dependencies:
```bash
cd WorkplaceDAO_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### Adding Employees

Only the contract owner can add employees to the DAO:

```clarity
(contract-call? .WorkplaceDAO add-employee 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Creating a Proposal

Active employees can create policy proposals:

```clarity
(contract-call? .WorkplaceDAO create-proposal
  "Remote Work Policy"
  "Employees may work remotely up to 3 days per week with manager approval. Core hours 10am-3pm must be maintained for collaboration."
  "Work Arrangements"
)
```

### Casting a Vote

Employees vote on active proposals (true = for, false = against):

```clarity
;; Vote in favor
(contract-call? .WorkplaceDAO cast-vote u1 true)

;; Vote against
(contract-call? .WorkplaceDAO cast-vote u1 false)
```

### Executing a Proposal

After the voting period ends, anyone can execute the proposal:

```clarity
(contract-call? .WorkplaceDAO execute-proposal u1)
```

### Querying Information

#### Get Employee Information
```clarity
(contract-call? .WorkplaceDAO get-employee 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Proposal Details
```clarity
(contract-call? .WorkplaceDAO get-proposal u1)
```

#### Check Proposal Status
```clarity
(contract-call? .WorkplaceDAO is-proposal-active u1)
```

#### Get Proposal Results
```clarity
(contract-call? .WorkplaceDAO get-proposal-results u1)
```

#### View Enacted Policy
```clarity
(contract-call? .WorkplaceDAO get-policy u1)
```

#### Get Statistics
```clarity
(contract-call? .WorkplaceDAO get-employee-count)
(contract-call? .WorkplaceDAO get-proposal-count)
(contract-call? .WorkplaceDAO get-policy-count)
(contract-call? .WorkplaceDAO get-total-rewards)
```

## Contract Functions Documentation

### Public Functions

#### `add-employee`
Adds a new employee to the DAO.

- **Parameters**: `employee: principal`
- **Authorization**: Contract owner only
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-ALREADY-EMPLOYEE`

#### `remove-employee`
Deactivates an employee in the DAO.

- **Parameters**: `employee: principal`
- **Authorization**: Contract owner only
- **Returns**: `(response bool uint)`
- **Errors**: `ERR-NOT-AUTHORIZED`, `ERR-NOT-EMPLOYEE`

#### `create-proposal`
Creates a new policy proposal for voting.

- **Parameters**:
  - `title: (string-ascii 100)` - Proposal title
  - `description: (string-utf8 500)` - Detailed description
  - `policy-type: (string-ascii 50)` - Category/type
- **Authorization**: Active employees only
- **Returns**: `(response uint uint)` - Proposal ID
- **Errors**: `ERR-NOT-EMPLOYEE`, `ERR-INVALID-PARAMETERS`

#### `cast-vote`
Records a vote on an active proposal.

- **Parameters**:
  - `proposal-id: uint` - ID of proposal to vote on
  - `vote-for: bool` - true for yes, false for no
- **Authorization**: Active employees only
- **Returns**: `(response bool uint)`
- **Side Effects**: Awards participation reward, updates vote counts
- **Errors**: `ERR-NOT-EMPLOYEE`, `ERR-PROPOSAL-NOT-FOUND`, `ERR-ALREADY-VOTED`, `ERR-VOTING-ENDED`

#### `execute-proposal`
Executes a proposal after voting ends, enacting it if passed.

- **Parameters**: `proposal-id: uint`
- **Authorization**: Anyone (after voting period)
- **Returns**: `(response {passed: bool, policy-id: uint} uint)`
- **Errors**: `ERR-PROPOSAL-NOT-FOUND`, `ERR-VOTING-ACTIVE`, `ERR-INSUFFICIENT-VOTES`, `ERR-INVALID-PARAMETERS`

### Read-Only Functions

#### `get-employee`
Retrieves employee information.

- **Parameters**: `employee: principal`
- **Returns**: `(response (optional employee-data) uint)`

#### `get-proposal`
Retrieves proposal details.

- **Parameters**: `proposal-id: uint`
- **Returns**: `(response (optional proposal-data) uint)`

#### `get-vote`
Retrieves vote information for a specific voter and proposal.

- **Parameters**: `proposal-id: uint`, `voter: principal`
- **Returns**: `(response (optional vote-data) uint)`

#### `get-policy`
Retrieves enacted policy details.

- **Parameters**: `policy-id: uint`
- **Returns**: `(response (optional policy-data) uint)`

#### `get-proposal-count`
Returns total number of proposals created.

- **Returns**: `(response uint uint)`

#### `get-employee-count`
Returns total number of active employees.

- **Returns**: `(response uint uint)`

#### `get-policy-count`
Returns total number of enacted policies.

- **Returns**: `(response uint uint)`

#### `get-total-rewards`
Returns total participation rewards distributed.

- **Returns**: `(response uint uint)`

#### `is-proposal-active`
Checks if a proposal is currently accepting votes.

- **Parameters**: `proposal-id: uint`
- **Returns**: `(response bool uint)`

#### `get-proposal-results`
Retrieves comprehensive voting results for a proposal.

- **Parameters**: `proposal-id: uint`
- **Returns**: `(response result-data uint)` with vote counts, quorum status, and outcome

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .WorkplaceDAO get-employee-count)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and audit contract code thoroughly

2. Configure mainnet settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Steps

1. **Initialize Employee Registry**: Add initial employees using `add-employee`
2. **Fund Contract**: Ensure contract has sufficient STX for participation rewards
3. **Create First Proposal**: Test the workflow with a sample proposal
4. **Document Contract Address**: Record the deployed contract identifier
5. **Set Up Monitoring**: Track contract activity and participation metrics

## Security Considerations

### Access Control
- Only contract owner can add/remove employees
- Only active employees can create proposals and vote
- Proposal execution is permissionless but time-gated

### Voting Integrity
- One vote per employee per proposal enforced via map checks
- Votes are immutable once cast
- Voting period is strictly enforced via block height checks
- Double-voting prevented with explicit error handling

### Economic Security
- Participation rewards are fixed and transparent
- Quorum requirements prevent minority rule
- No fund extraction mechanisms exist
- Contract owner has no access to employee rewards

### Best Practices
- **Regular Audits**: Review employee registry periodically
- **Proposal Guidelines**: Establish clear proposal formatting standards
- **Quorum Monitoring**: Track participation rates to ensure engagement
- **Reward Funding**: Maintain adequate STX balance for rewards
- **Emergency Procedures**: Document process for critical policy updates

### Known Limitations
- Contract owner is set at deployment and cannot be changed
- Voting duration and quorum percentage are immutable constants
- Employee removal doesn't affect their historical votes
- Participation rewards are fixed and cannot be adjusted
- No proposal amendment mechanism exists

### Recommendations
- Test thoroughly on testnet before mainnet deployment
- Implement off-chain governance documentation
- Establish clear guidelines for proposal creation
- Monitor contract balance for reward distribution
- Consider multi-sig wallet for contract owner role
- Document all policy decisions and rationale
- Regular security audits recommended

## Governance Workflow

1. **Employee Onboarding**: Contract owner adds new employees via `add-employee`
2. **Proposal Creation**: Employee identifies policy need and creates proposal
3. **Voting Period**: 1,008 blocks (~1 week) for employees to cast votes
4. **Quorum Check**: Minimum 30% of employees must participate
5. **Proposal Execution**: After voting ends, proposal is executed
6. **Policy Enactment**: If passed, policy is recorded in permanent archive
7. **Participation Rewards**: Voters receive their STX rewards automatically

## License

ISC

## Contributing

Contributions are welcome. Please ensure all tests pass before submitting pull requests.

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Version History

- **1.0.0** - Initial release with core DAO functionality
  - Employee management
  - Proposal creation and voting
  - Automatic execution with quorum requirements
  - Participation incentives
  - Policy archive system
