
GrantEdu is a decentralized academic grants management platform built on the Stacks blockchain using Clarity smart contracts. The platform enables transparent tracking and controlled release of research funding for academic institutions, researchers, and grant administrators.

## Features

### Core Functionality
- **Grant Creation**: Administrators can create grants with defined budgets, milestones, and recipient details
- **Milestone-Based Fund Release**: Funds are released incrementally as researchers complete and submit milestone deliverables
- **Multi-Role Access Control**: Supports grant administrators, researchers, and reviewers with distinct permissions
- **Grant Lifecycle Management**: Track grants from proposal to completion with status updates
- **Transparent Audit Trail**: All transactions and milestone approvals are recorded on-chain

### Key Components
1. **Grant Management**: Create, update, and track research grants
2. **Milestone System**: Define research phases with specific funding allocations
3. **Fund Distribution**: Secure, milestone-based release of funds to researchers
4. **Review Process**: Multi-party approval system for milestone completion
5. **Analytics**: Query grant status, funding history, and performance metrics

## Smart Contract Structure

The `grant-platform` contract manages:
- Grant registration and metadata
- Milestone definition and tracking
- Fund deposits and withdrawals
- Access control and permissions
- Status transitions and validations

## Use Cases

- **Universities**: Manage internal research funding programs
- **Research Foundations**: Distribute grants to multiple institutions
- **Government Agencies**: Transparent public fund allocation
- **Corporate R&D**: Track sponsored research projects
- **International Collaborations**: Cross-border research funding

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
cd GrantEdu

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy
```

## Contract Functions

### Administrative Functions
- `create-grant`: Initialize a new research grant
- `add-milestone`: Define funding milestones
- `approve-milestone`: Review and approve completed work
- `cancel-grant`: Terminate a grant with proper reconciliation

### Researcher Functions
- `submit-milestone`: Submit completed milestone for review
- `withdraw-funds`: Claim approved milestone payments
- `update-research-progress`: Provide status updates

### Query Functions
- `get-grant-details`: Retrieve grant information
- `get-milestone-status`: Check milestone progress
- `get-total-funding`: View grant financial summary
- `get-researcher-grants`: List grants by researcher

## Security Features

- Role-based access control
- Fund locking mechanisms
- Multi-signature approval options
- Emergency pause functionality
- Reentrancy protection

## Project Structure

```
GrantEdu/
├── contracts/
│   └── grant-platform.clar
├── tests/
│   └── grant-platform.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-title.txt
│   ├── pr-description.md
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

This project follows best practices for Clarity smart contract development. All contributions should include appropriate tests and documentation.

## License

MIT License

## Support

For questions and support, please open an issue in the project repository.
