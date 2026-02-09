## On-Chain Clinical Certification System

MedProof is a blockchain-based platform for verifying and managing doctor licenses and medical credentials. Built on Stacks using Clarity smart contracts, it provides an immutable and transparent system for clinical certification management.

## Overview

The MedProof system enables:
- **Secure License Registration**: Medical licensing authorities can register doctor licenses on-chain
- **Credential Verification**: Instant verification of doctor credentials by patients, hospitals, and other healthcare entities
- **License Status Management**: Real-time updates on license status (active, suspended, expired, revoked)
- **Transparent Audit Trail**: Complete history of all license-related activities
- **Decentralized Trust**: No single point of failure for critical medical credential data

## Features

### Core Functionality
- ✅ Register new doctor licenses with comprehensive details
- ✅ Verify existing licenses by license ID or doctor principal
- ✅ Update license status (suspend, reactivate, revoke)
- ✅ Set and manage license expiration dates
- ✅ Query license statistics and system metrics
- ✅ Role-based access control for licensing authorities

### Smart Contract Architecture
- **Single Contract Design**: Clean, focused implementation without cross-contract dependencies
- **Role-Based Permissions**: Separate roles for licensing authorities and system administrators
- **Immutable Records**: License history preserved on-chain for audit purposes
- **Gas Optimized**: Efficient data structures and function implementations

## Contract Details

### Data Structures
- **License Registry**: Maps license IDs to comprehensive license information
- **Doctor Registry**: Maps doctor principals to their license IDs
- **Authority Registry**: Manages authorized licensing bodies
- **Status Tracking**: Real-time license status management

### Key Functions
- `register-license`: Register a new doctor license
- `verify-license`: Verify license validity and status
- `update-license-status`: Modify license status (authorities only)
- `get-license-details`: Retrieve comprehensive license information
- `is-license-valid`: Quick validity check
- `get-doctor-license`: Get license by doctor principal

## Technical Specifications

### Built With
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Suite

### Requirements
- Clarinet CLI
- Node.js (for testing framework)
- Git

## Installation & Setup

```bash
# Clone the repository
git clone <repository-url>
cd medproof

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage Examples

### Register a New License
```clarity
(contract-call? .medproof-certification register-license
  "MD123456"
  "Dr. John Smith"
  "Internal Medicine"
  "Medical Board of California"
  u1735689600) ;; Expiration timestamp
```

### Verify a License
```clarity
(contract-call? .medproof-certification verify-license "MD123456")
```

### Check License Status
```clarity
(contract-call? .medproof-certification is-license-valid "MD123456")
```

## Security Considerations

- **Authority Verification**: Only registered licensing authorities can register or modify licenses
- **Immutable History**: License registration creates permanent records
- **Status Updates**: License status changes are logged with timestamps
- **Access Control**: Role-based permissions prevent unauthorized modifications

## Compliance & Standards

The system is designed to support:
- Medical licensing board requirements
- Healthcare compliance standards
- Audit and transparency requirements
- Data integrity and verification needs

## Roadmap

- [ ] Integration with existing medical databases
- [ ] Mobile application for quick verification
- [ ] API layer for healthcare systems integration
- [ ] Multi-signature requirements for critical updates
- [ ] International licensing support

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure `clarinet check` passes
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions, issues, or contributions, please contact the development team or open an issue in the repository.

---

**MedProof**: Bringing trust and transparency to medical credentials through blockchain technology.