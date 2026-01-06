
A decentralized autonomous organization built for creative communities to collectively manage revenue streams, NFT royalties, and shared resources. This smart contract enables artists to pool their earnings, vote on distributions, and maintain transparent governance over their cooperative's treasury.

## Overview

The Artist Cooperative DAO provides a complete framework for artists to form collectives where:

- Members contribute NFT sales and royalties to a shared treasury
- Revenue is tracked per member and distributed based on governance decisions
- Voting mechanisms allow democratic control over fund allocation
- Proposals can be created for spending, member additions, or revenue splits
- Full transparency of all financial transactions and voting records

## Core Features

### Membership Management
- Add new cooperative members through governance votes
- Remove inactive or non-compliant members via proposals
- Track member contributions and allocations
- Member reputation based on participation and contributions

### Revenue Collection
- Direct deposit of NFT sale proceeds into cooperative treasury
- Automatic royalty collection tracking
- Member contribution history maintained on-chain
- Support for multiple revenue streams per member

### DAO Governance
- Create proposals for treasury spending, distributions, or policy changes
- Time-bound voting periods with configurable thresholds
- One-member-one-vote system with optional weighted voting
- Proposal execution after successful vote completion
- Veto power for critical operational changes

### Treasury Management
- Secure holding of cooperative funds
- Distribution mechanisms for approved payouts
- Emergency withdrawal protection
- Transparent accounting of all transactions

### Revenue Distribution
- Flexible split models (equal, proportional, custom)
- Scheduled distribution rounds
- Claim-based withdrawal system
- Historical distribution records

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain, ensuring:
- Immutable governance rules
- Transparent financial operations
- Secure multi-signature-style controls through voting
- Full auditability of all cooperative activities

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Deploy to Stacks testnet or mainnet using Clarinet deployment tools.

## Usage Examples

### Joining the Cooperative
Members are added through governance proposals voted on by existing members.

### Contributing Revenue
Artists deposit their NFT sales or royalty payments directly to the cooperative contract.

### Creating Proposals
Any member can propose spending initiatives, distribution plans, or governance changes.

### Voting on Decisions
All members participate in voting to approve or reject proposals during active voting periods.

### Claiming Distributions
After approved distributions, members claim their allocated shares from the treasury.

## Smart Contract Architecture

The contract maintains several key data structures:
- Member registry with contribution tracking
- Proposal queue with voting status
- Treasury balance and transaction log
- Distribution schedules and claim records
- Governance parameters and thresholds

## Security Considerations

- Only members can create proposals and vote
- Proposals require majority approval before execution
- Treasury withdrawals only through approved proposals
- No external contract calls to minimize attack surface
- All state changes emit events for monitoring

## License

MIT License - Open source for creative communities worldwide.
