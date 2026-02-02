A blockchain-based system designed to bring transparency and fairness to the cocoa supply chain. This protocol enables direct verification of ethical sourcing practices while automating financial settlements to cocoa farmers.

## Overview

The Cocoa Trade Protocol establishes an on-chain registry that monitors the entire journey of cocoa beans from farm to market. By recording each stage of the supply chain and validating compliance with fair-trade standards, the system ensures farmers receive timely compensation tied to verified quality metrics and ethical certifications.

## Core Features

### Supply Chain Tracking
- Register cocoa batches with origin details, farm identifiers, and harvest timestamps
- Monitor each batch as it moves through processing, certification, and distribution stages
- Maintain immutable records of batch ownership transfers and location updates

### Compliance Verification
- Record third-party certification audits for organic, fair-trade, and quality standards
- Track compliance scores across multiple dimensions (labor practices, environmental impact, quality grades)
- Prevent non-compliant batches from progressing through the distribution chain

### Automated Farmer Payments
- Calculate payout amounts based on batch weight, quality score, and current market rates
- Execute instant settlements when batches reach verified milestones
- Distribute payments proportionally when multiple farmers contribute to a single batch
- Maintain transparent payment history accessible to all stakeholders

### Multi-Party Coordination
- Allow certified farmers to register and manage their operations
- Enable inspectors to submit audit reports with cryptographic signatures
- Grant distributors limited permissions to update logistics without altering compliance data
- Provide buyers with read access to full provenance information

## Technical Architecture

The smart contract manages several key data structures:

- **Farmer Registry**: Principal addresses mapped to farm metadata (location, certifications, production capacity)
- **Batch Records**: Unique batch identifiers linked to weight, quality metrics, processing stage, and ownership chain
- **Compliance Certificates**: Time-stamped audit results with inspector signatures and validity periods
- **Payment Ledger**: Historical record of all farmer payouts with batch references and settlement amounts
- **Distribution Status**: Real-time tracking of batch locations and custody transfers

## Security Model

- Farm registration requires administrative approval to prevent fraudulent entries
- Compliance updates restricted to authorized inspector principals
- Payment releases trigger only when batches meet predefined quality thresholds
- Batch ownership transfers require cryptographic proof from current holder
- Read-only functions provide transparent audit trails without exposing sensitive data

## Use Cases

1. **Farmer Onboarding**: Register a new cocoa farm with geographic coordinates and production estimates
2. **Harvest Recording**: Create batch entry when farmers complete harvest with weight and initial quality assessment
3. **Certification Submission**: Inspector uploads audit results after on-site evaluation
4. **Quality Verification**: Lab technician records final quality score after processing
5. **Payment Execution**: System automatically releases funds when batch achieves distribution milestone
6. **Provenance Query**: Chocolate manufacturer verifies complete supply chain history before purchase

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contract language
- Node.js environment for running tests

### Installation

```bash
clarinet check
clarinet test
```

### Configuration

Edit `Clarinet.toml` to customize contract deployment parameters and principal addresses for administrators, inspectors, and initial farmer registrations.

## Contract Functions

The protocol exposes public functions for:
- Registering farmers and updating their profiles
- Creating new cocoa batches with harvest data
- Submitting compliance audit results
- Recording batch transfers between parties
- Triggering payment settlements
- Querying batch history and compliance status

Read-only functions enable:
- Retrieving farmer information and certification status
- Checking batch details and current location
- Viewing payment history for specific farmers or batches
- Calculating pending payout amounts

## Development

Built with Clarity for deployment on the Stacks blockchain. The contract prioritizes simplicity and auditability, avoiding complex inheritance patterns or external dependencies.

## Testing

Comprehensive test suite validates:
- Farmer registration workflows
- Batch creation and update permissions
- Compliance verification logic
- Payment calculation accuracy
- Access control enforcement
- Edge cases and error handling

## License

Open-source protocol designed for public benefit in the cocoa supply chain industry.
