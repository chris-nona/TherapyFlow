# TherapyFlow

A decentralized IP registry for securing and tokenizing medical treatment and therapeutic method patents on the Stacks blockchain.

## Overview

TherapyFlow is a Clarity smart contract that enables patent holders to register, manage, and tokenize medical treatment and therapeutic method patents as NFTs. The platform provides a transparent, immutable registry for intellectual property rights in the medical and pharmaceutical sectors, facilitating ownership transfers, licensing agreements, and royalty management on-chain.

## Features

- **Patent Registration**: Register medical treatment and therapeutic method patents with comprehensive metadata including title, description, patent number, filing date, therapeutic area, inventors, jurisdiction, and expiration date
- **NFT Tokenization**: Each registered patent is automatically minted as a unique NFT (therapy-patent), enabling true digital ownership and transferability
- **Ownership Management**: Transfer patent ownership securely with automatic NFT transfer and ownership tracking
- **License Management**: Grant, manage, and revoke licenses with customizable terms including license type, expiration dates, and royalty percentages
- **IPFS Integration**: Optional IPFS hash storage for linking to off-chain patent documents and detailed specifications
- **Status Control**: Patent owners can update patent status (active, suspended, etc.) for lifecycle management
- **Registry Controls**: Administrative pause/unpause functionality for emergency situations
- **Ownership Verification**: Query functions to verify patent ownership and validate active licenses
- **Multi-Inventor Support**: Track up to 10 inventors per patent for collaborative IP management

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks blockchain
- **Language**: Clarity v3
- **Token Standard**: Non-Fungible Token (NFT)

### Contract Architecture

**NFT Definition:**
- Token Name: `therapy-patent`
- Token Type: uint (unique patent IDs)

**Data Structures:**

1. **Patents Map**: Core patent information
   - Owner (principal)
   - Title (max 256 characters)
   - Description (max 1024 characters, UTF-8)
   - Patent number (max 64 characters)
   - Filing date (block height)
   - Registration block
   - Status (max 20 characters)
   - Optional IPFS hash (max 64 characters)

2. **Patent Metadata Map**: Extended patent details
   - Therapeutic area (max 128 characters)
   - Inventors (list of up to 10 principals)
   - Jurisdiction (max 64 characters)
   - Expiration date (block height)

3. **Licenses Map**: License agreements
   - License type (max 32 characters)
   - Grant date (block height)
   - Expiration date (block height)
   - Royalty percentage (0-100)
   - Active status (boolean)

4. **Owner-Patents Map**: Ownership tracking
   - Owner-patent relationship tracking
   - Active status for ownership history

### Error Codes

- `u100`: Owner-only operation
- `u101`: Patent or license not found
- `u102`: Patent already exists
- `u103`: Unauthorized operation
- `u104`: Invalid input parameters
- `u105`: Not patent owner
- `u106`: Patent suspended
- `u107`: License already exists

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v14 or higher (for testing and deployment scripts)
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/TherapyFlow.git
cd TherapyFlow
```

2. Install dependencies:
```bash
cd TherapyFlow_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

### Project Structure

```
TherapyFlow/
├── TherapyFlow_contract/
│   ├── contracts/
│   │   └── TherapyFlow.clar         # Main smart contract
│   ├── settings/
│   │   ├── Devnet.toml              # Devnet configuration
│   │   ├── Testnet.toml             # Testnet configuration
│   │   └── Mainnet.toml             # Mainnet configuration
│   ├── tests/                        # Contract tests
│   ├── Clarinet.toml                 # Clarinet configuration
│   └── package.json                  # Node.js dependencies
└── README.md                         # This file
```

## Usage Examples

### Registering a Patent

```clarity
(contract-call? .TherapyFlow register-patent
  "Novel Gene Therapy Treatment for Alzheimer's Disease"
  u"A comprehensive therapeutic method utilizing CRISPR-Cas9 gene editing technology to target and modify specific genetic markers associated with early-onset Alzheimer's disease."
  "US-2024-123456"
  u12345                              ;; filing-date (block height)
  "Neurology"
  (list tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR)  ;; inventors
  "United States"
  u100000                             ;; expiration-date (block height)
  (some "QmX7YzJd8K9vHjP4nRqP8QmZ5tN3wB2cA1sL6fR9hT4jK")  ;; IPFS hash
)
```

### Transferring Patent Ownership

```clarity
(contract-call? .TherapyFlow transfer-patent
  u1                                  ;; patent-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR  ;; new-owner
)
```

### Granting a License

```clarity
(contract-call? .TherapyFlow grant-license
  u1                                  ;; patent-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR  ;; licensee
  "exclusive"                         ;; license-type
  u150000                             ;; expires-at (block height)
  u15                                 ;; royalty-percentage (15%)
)
```

### Revoking a License

```clarity
(contract-call? .TherapyFlow revoke-license
  u1                                  ;; patent-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR  ;; licensee
)
```

### Querying Patent Information

```clarity
;; Get patent details
(contract-call? .TherapyFlow get-patent u1)

;; Get patent metadata
(contract-call? .TherapyFlow get-patent-metadata u1)

;; Check license validity
(contract-call? .TherapyFlow is-license-valid
  u1
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9H6DPR
)

;; Verify ownership
(contract-call? .TherapyFlow is-patent-owner
  tx-sender
  u1
)
```

## Contract Functions Documentation

### Public Functions

#### `register-patent`
Registers a new patent and mints an NFT.

**Parameters:**
- `title` (string-ascii 256): Patent title
- `description` (string-utf8 1024): Detailed patent description
- `patent-number` (string-ascii 64): Official patent number
- `filing-date` (uint): Filing date as block height
- `therapeutic-area` (string-ascii 128): Medical/therapeutic category
- `inventors` (list 10 principal): List of inventor addresses
- `jurisdiction` (string-ascii 64): Legal jurisdiction
- `expiration-date` (uint): Patent expiration as block height
- `ipfs-hash` (optional string-ascii 64): IPFS hash for documents

**Returns:** `(response uint uint)` - New patent ID on success

**Validations:**
- Registry must not be paused
- Title must not be empty
- Patent number must not be empty
- Expiration date must be in the future

#### `transfer-patent`
Transfers patent ownership to a new address.

**Parameters:**
- `patent-id` (uint): ID of patent to transfer
- `new-owner` (principal): Address of new owner

**Returns:** `(response bool uint)` - Success status

**Requirements:**
- Caller must be current patent owner
- Patent must have "active" status
- NFT transfer succeeds

#### `grant-license`
Grants a license to use a patent.

**Parameters:**
- `patent-id` (uint): ID of patent to license
- `licensee` (principal): Address receiving license
- `license-type` (string-ascii 32): Type of license (e.g., "exclusive", "non-exclusive")
- `expires-at` (uint): License expiration as block height
- `royalty-percentage` (uint): Royalty rate (0-100)

**Returns:** `(response bool uint)` - Success status

**Requirements:**
- Caller must be patent owner
- Patent must be active
- License must not already exist for this licensee
- Expiration date must be in the future
- Royalty percentage must be between 0-100

#### `revoke-license`
Revokes an existing license.

**Parameters:**
- `patent-id` (uint): ID of patent
- `licensee` (principal): Address of licensee

**Returns:** `(response bool uint)` - Success status

**Requirements:**
- Caller must be patent owner
- License must exist

#### `update-patent-status`
Updates the status of a patent.

**Parameters:**
- `patent-id` (uint): ID of patent
- `new-status` (string-ascii 20): New status (e.g., "active", "suspended", "expired")

**Returns:** `(response bool uint)` - Success status

**Requirements:**
- Caller must be patent owner

#### `toggle-registry-pause`
Pauses or unpauses the entire registry (admin only).

**Returns:** `(response bool uint)` - New pause status

**Requirements:**
- Caller must be contract owner

### Read-Only Functions

#### `get-patent`
Returns complete patent information.

**Parameters:**
- `patent-id` (uint): ID of patent

**Returns:** Optional patent data structure

#### `get-patent-metadata`
Returns extended patent metadata.

**Parameters:**
- `patent-id` (uint): ID of patent

**Returns:** Optional metadata structure

#### `get-license`
Returns license agreement details.

**Parameters:**
- `patent-id` (uint): ID of patent
- `licensee` (principal): Address of licensee

**Returns:** Optional license data structure

#### `is-patent-owner`
Checks if an address owns a specific patent.

**Parameters:**
- `owner` (principal): Address to check
- `patent-id` (uint): ID of patent

**Returns:** `bool` - Ownership status

#### `get-patent-id-nonce`
Returns the current patent ID counter.

**Returns:** `(response uint uint)` - Current nonce value

#### `is-registry-paused`
Checks if the registry is paused.

**Returns:** `(response bool uint)` - Pause status

#### `get-patent-owner`
Returns the current owner of a patent NFT.

**Parameters:**
- `patent-id` (uint): ID of patent

**Returns:** `(response (optional principal) uint)` - Owner address

#### `is-license-valid`
Validates if a license is active and not expired.

**Parameters:**
- `patent-id` (uint): ID of patent
- `licensee` (principal): Address of licensee

**Returns:** `bool` - Validity status

## Deployment Guide

### Deploying to Devnet (Local)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract TherapyFlow
```

3. Test contract functions interactively in the console.

### Deploying to Testnet

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens in your wallet

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p ./deployments/default.testnet-plan.yaml
```

Alternatively, use Stacks CLI:
```bash
stacks deploy contracts/TherapyFlow.clar --network testnet
```

### Deploying to Mainnet

1. Review and update `settings/Mainnet.toml` configuration

2. Ensure sufficient STX tokens for deployment fees

3. Perform final security audit and testing

4. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p ./deployments/default.mainnet-plan.yaml
```

5. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control
- **Patent Owner Privileges**: Only patent owners can transfer ownership, grant licenses, revoke licenses, and update patent status
- **Contract Owner Privileges**: Only the contract deployer can pause/unpause the registry
- **NFT Binding**: Patent ownership is cryptographically bound to NFT ownership, ensuring secure transfers

### Input Validation
- All user inputs are validated for proper length and format
- Expiration dates must be in the future
- Royalty percentages are capped at 100%
- Patent numbers and titles cannot be empty

### Best Practices

1. **IPFS Storage**: Store detailed patent documents, specifications, and supporting materials on IPFS and reference the hash in the contract
2. **License Types**: Use standardized license type strings (e.g., "exclusive", "non-exclusive", "sublicensable")
3. **Status Management**: Implement consistent status values (e.g., "active", "suspended", "expired", "revoked")
4. **Expiration Tracking**: Monitor patent expiration dates and update status accordingly
5. **Royalty Enforcement**: The contract stores royalty percentages but does not enforce payment - implement separate royalty payment mechanisms
6. **Multi-Signature**: Consider using multi-sig wallets for high-value patent ownership
7. **Audit Trail**: All transactions are permanently recorded on-chain, providing complete audit history

### Known Limitations

- **Royalty Payment**: The contract tracks royalty percentages but does not automatically enforce or collect payments. External payment mechanisms must be implemented.
- **Dispute Resolution**: The contract does not include built-in arbitration or dispute resolution mechanisms. Legal disputes must be handled off-chain.
- **Patent Validation**: The contract does not verify the authenticity or validity of patent numbers. Users are responsible for providing accurate information.
- **License Enforcement**: While licenses are tracked on-chain, actual usage enforcement must be implemented through separate mechanisms.
- **Storage Limits**: Title limited to 256 characters, description to 1024 characters, maximum 10 inventors per patent.

### Security Recommendations

1. Conduct a professional security audit before mainnet deployment
2. Test thoroughly on devnet and testnet with realistic scenarios
3. Implement monitoring for suspicious activities (e.g., rapid ownership transfers)
4. Consider implementing time-locks for critical operations
5. Maintain off-chain legal documentation to complement on-chain records
6. Establish clear procedures for handling disputes and invalid registrations
7. Implement access controls for sensitive metadata
8. Consider adding emergency pause functionality for individual patents

## Testing

Run the test suite:
```bash
clarinet test
```

Run specific test file:
```bash
clarinet test tests/TherapyFlow_test.ts
```

Generate test coverage report:
```bash
clarinet test --coverage
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Follow Clarity coding conventions
6. Submit a pull request with a detailed description

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Support

For questions, issues, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review the Stacks documentation: https://docs.stacks.co/

## Disclaimer

This smart contract is provided as-is without warranties. Users are responsible for ensuring compliance with applicable patent laws and regulations in their jurisdictions. The contract facilitates registration and tracking but does not constitute legal validation of patent rights. Always consult with qualified legal professionals for patent-related matters.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language. Special thanks to the Stacks and Clarity communities for their excellent documentation and tooling.
