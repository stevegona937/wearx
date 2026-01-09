## Overview

WearX is a decentralized fashion provenance verification platform built on the Stacks blockchain using Clarity smart contracts. The system enables transparent tracking of apparel from raw material sourcing through manufacturing to final retail, ensuring ethical practices and authentic origins throughout the supply chain.

## Purpose

The fashion industry faces significant challenges with counterfeit goods, unethical labor practices, and opacity in supply chains. WearX addresses these issues by creating an immutable record of each garment's journey, allowing consumers to verify the authenticity and ethical sourcing of their purchases.

## Core Features

### Manufacturer Registration
- Verified manufacturers can register on the platform
- Each manufacturer maintains a reputation score
- Registration includes certification validation
- Admin-controlled approval process

### Garment Registration
- Unique identification for each garment using blockchain-based IDs
- Comprehensive metadata including materials, origin, and production details
- Batch tracking for production runs
- Material composition documentation

### Supply Chain Tracking
- Multi-stage provenance tracking from raw materials to finished product
- Timestamped checkpoints at each supply chain stage
- Location verification for each manufacturing step
- Handler accountability at every transfer point

### Certification Management
- Support for ethical sourcing certifications (organic, fair trade, etc.)
- Certification expiry tracking
- Multiple certification types per garment
- Independent certification authority validation

### Verification System
- Public verification of garment authenticity
- Consumer-accessible provenance history
- QR code or NFC tag integration support
- Counterfeit detection mechanism

### Ownership Transfer
- Secure transfer of garment ownership records
- Resale market support with maintained provenance
- Transfer history preservation
- Authenticity guarantee through ownership chain

## Technical Architecture

### Smart Contract Structure
- Single comprehensive contract design
- Principal-based authentication
- Role-based access control (Admin, Manufacturer, Consumer)
- Event emission for external system integration

### Data Storage
- On-chain metadata for critical information
- Efficient data structures using maps
- Scalable ID generation system
- Optimized storage patterns

## Use Cases

1. **Consumer Verification**: Shoppers scan a garment tag to view its complete history, from cotton farm to retail store
2. **Brand Protection**: Luxury brands prevent counterfeiting by registering authentic items on-chain
3. **Ethical Sourcing**: Consumers verify fair labor practices and sustainable materials
4. **Resale Market**: Second-hand platforms validate authenticity before listing items
5. **Regulatory Compliance**: Auditors access transparent supply chain data for compliance verification

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Node.js and npm for testing

### Installation

```bash
# Navigate to project directory
cd wearx

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Functions

### Admin Functions
- `initialize-contract`: Set up initial admin
- `register-manufacturer`: Approve new manufacturers
- `update-manufacturer-status`: Activate/deactivate manufacturers

### Manufacturer Functions
- `register-garment`: Add new garment to the system
- `add-supply-chain-checkpoint`: Record production stages
- `add-certification`: Attach certifications to garments
- `transfer-garment-ownership`: Transfer to retailers/consumers

### Public Functions
- `verify-garment`: Check authenticity and view history
- `get-garment-details`: Retrieve complete garment information
- `get-supply-chain-history`: View all checkpoints
- `check-certification-validity`: Verify active certifications

## Security Considerations

- Only approved manufacturers can register garments
- Admin functions restricted to contract owner
- Immutable records prevent tampering
- Time-based certification validation
- Transfer authorization requirements

## Future Enhancements

- Integration with IoT devices for automated tracking
- Carbon footprint calculation per garment
- Consumer review and rating system
- Multi-signature transfers for high-value items
- Cross-chain verification support

## License

MIT License

## Contact

For questions or support regarding WearX implementation, please refer to the project documentation or submit an issue on the repository.
