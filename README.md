# Decentralized Freelance Marketplace

A blockchain-based freelance platform built on the Stacks blockchain that connects clients with service providers through smart contracts, ensuring fair payments and dispute resolution.

## Overview

The Decentralized Freelance Marketplace is a trustless platform that eliminates the need for traditional intermediaries by using smart contracts to manage project agreements, payments, and reputation systems. The platform ensures fair compensation, transparent dispute resolution, and automated milestone-based payments.

## Key Features

- **Smart Contract-Based Escrow**: Secure project agreements with milestone-based payment releases
- **Reputation System**: Immutable feedback records and skill verification
- **Automated Payments**: Payments released automatically upon successful project delivery
- **Dispute Resolution**: Arbitration mechanisms for handling conflicts
- **Skill Verification**: Professional certification and portfolio management
- **Matching Algorithms**: AI-powered matching based on skills, reputation, and project requirements

## Smart Contracts

### 1. Project Escrow Contract (`project-escrow.clar`)

Manages the financial aspects of freelance projects:

- **Escrow Management**: Holds client funds securely until milestones are met
- **Milestone Tracking**: Tracks project progress through defined milestones
- **Payment Automation**: Releases payments automatically when criteria are satisfied
- **Dispute Handling**: Provides mechanisms for conflict resolution
- **Refund Processing**: Handles refunds for cancelled or disputed projects

**Key Functions:**
- `create-project`: Initialize a new project with escrow terms
- `submit-milestone`: Freelancer submits completed milestone work
- `approve-milestone`: Client approves milestone completion
- `release-payment`: Automated payment release upon approval
- `initiate-dispute`: Start dispute resolution process
- `resolve-dispute`: Arbitrator resolves project disputes

### 2. Reputation System Contract (`reputation-system.clar`)

Manages user reputation and skill verification:

- **Reputation Tracking**: Maintains immutable reputation scores
- **Skill Verification**: Manages professional certifications
- **Portfolio Management**: Stores work history and achievements
- **Feedback System**: Handles client and freelancer reviews
- **Profile Management**: Maintains comprehensive user profiles

**Key Functions:**
- `create-profile`: Register new user profile
- `add-skill`: Add verified skills to profile
- `submit-feedback`: Submit project feedback and ratings
- `verify-skill`: Professional skill verification process
- `update-reputation`: Calculate and update reputation scores
- `get-profile-data`: Retrieve user profile information

## Technical Architecture

### Blockchain Integration
- **Network**: Stacks Blockchain
- **Language**: Clarity Smart Contracts
- **Storage**: On-chain data storage for critical information
- **Security**: Built-in security features of Clarity language

### Data Structures
- **Projects**: Comprehensive project metadata and terms
- **Milestones**: Detailed milestone definitions and status
- **Profiles**: User profiles with skills and reputation data
- **Feedback**: Immutable feedback and rating records

### Security Features
- **Escrow Protection**: Funds held securely until conditions are met
- **Multi-signature**: Optional multi-sig for high-value projects
- **Dispute Resolution**: Built-in arbitration mechanisms
- **Access Control**: Role-based permissions for different user types

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd decentralized-freelance-marketplace
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

### Development Workflow

1. Create new contracts:
```bash
clarinet contract new <contract-name>
```

2. Test contracts:
```bash
clarinet test
```

3. Deploy to testnet:
```bash
clarinet publish --testnet
```

## Usage Examples

### Creating a Project
```clarity
(create-project 
  u1000000 ;; 1 STX escrow amount
  "Web development project"
  (list "Design mockups" "Frontend development" "Backend API"))
```

### Submitting Milestone Work
```clarity
(submit-milestone 
  u1 ;; project ID
  u0 ;; milestone index
  "Milestone completed - see attached deliverables")
```

### Adding Skills to Profile
```clarity
(add-skill "JavaScript" u5) ;; skill name, proficiency level
(add-skill "Smart Contracts" u4)
```

## Project Structure

```
decentralized-freelance-marketplace/
├── contracts/
│   ├── project-escrow.clar
│   └── reputation-system.clar
├── tests/
│   ├── project-escrow_test.ts
│   └── reputation-system_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Testing

Run the complete test suite:
```bash
clarinet test
```

Run specific contract tests:
```bash
clarinet test --filter project-escrow
clarinet test --filter reputation-system
```

## Deployment

### Testnet Deployment
```bash
clarinet publish --testnet
```

### Mainnet Deployment
```bash
clarinet publish --mainnet
```

## Security Considerations

- All funds are held in escrow until milestone completion
- Dispute resolution requires neutral arbitrators
- Reputation scores are immutable once recorded
- Access controls prevent unauthorized actions
- Input validation ensures data integrity

## Roadmap

- [ ] Multi-language support for international users
- [ ] Integration with external skill verification services
- [ ] Advanced matching algorithms with AI/ML
- [ ] Mobile application development
- [ ] Cross-chain compatibility
- [ ] Governance token implementation

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For support and questions:
- Create an issue in the GitHub repository
- Join our community Discord
- Check the documentation wiki

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language documentation and examples
- Open source contributors and community feedback