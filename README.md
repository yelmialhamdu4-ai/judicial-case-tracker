
## Overview

This smart contract provides a decentralized platform for tracking judicial proceedings, enabling public accountability and permanent record-keeping of court cases. The system allows authorized court officials to register cases, update their status, record verdicts, and maintain a comprehensive history of all judicial actions.

## Core Features

### Case Registration
- Register new court cases with complete details including case number, plaintiff, defendant, and case type
- Assign unique identifiers to each case for permanent tracking
- Record filing dates and initial case information

### Status Management
- Update case status through various stages of judicial process
- Track hearing dates and court appearances
- Record procedural milestones

### Verdict Recording
- Store final judgments and verdicts
- Maintain immutable records of judicial decisions
- Track sentencing and penalty information

### Document Management
- Link supporting documents via IPFS hashes
- Maintain evidence trail
- Store legal briefs and court filings

### Public Access
- Query case information by case number or ID
- Retrieve case history and timeline
- Access verdicts and judgments
- View statistics on case types and outcomes

### Authorization Control
- Role-based access for court officials
- Clerk registration and management
- Judge authorization tracking
- Administrative oversight capabilities

## Technical Architecture

The contract uses efficient data structures optimized for Clarity:
- Maps for case storage and quick lookups
- Counters for unique ID generation
- Principal-based authorization checks
- Error handling with descriptive codes

## Use Cases

1. **Court Administration**: Streamline case management across judicial departments
2. **Public Records**: Provide citizens access to court proceedings
3. **Legal Research**: Enable lawyers to track case precedents
4. **Transparency**: Ensure accountability in judicial processes
5. **Audit Trail**: Maintain permanent records for oversight bodies

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd judicial-case-tracker
npm install
```

### Verify Contract

```bash
clarinet check
```

### Run Tests

```bash
npm test
```

## Contract Functions

### Administrative Functions
- `initialize-contract`: Set up contract owner
- `register-clerk`: Add authorized court clerk
- `register-judge`: Add authorized judge
- `revoke-clerk`: Remove clerk authorization
- `revoke-judge`: Remove judge authorization

### Case Management Functions
- `file-new-case`: Register a new court case
- `update-case-status`: Change case progression status
- `add-hearing-date`: Schedule court hearings
- `record-verdict`: Store final judgment
- `add-case-document`: Attach document hash
- `assign-judge`: Designate presiding judge
- `add-case-note`: Append procedural notes

### Query Functions
- `get-case-by-id`: Retrieve case details
- `get-case-by-number`: Look up case by court number
- `get-cases-by-type`: Filter cases by category
- `get-clerk-info`: View clerk authorization status
- `get-judge-info`: View judge authorization status
- `get-total-cases`: Retrieve case statistics
- `get-case-verdict`: Access judgment information

## Security Considerations

- Only authorized clerks can file and update cases
- Only authorized judges can record verdicts
- Contract owner has administrative privileges
- All actions are recorded on-chain for transparency
- No case data can be deleted, only amended

## Data Privacy

While the blockchain provides transparency, sensitive personal information should be stored off-chain with only references (hashes) stored in the contract. This ensures compliance with privacy regulations while maintaining judicial transparency.

## License

MIT License

## Contributing

This project follows standard Clarity development practices. All contributions should be tested thoroughly before submission.
