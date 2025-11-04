
A blockchain-based system for artists to establish verifiable ownership and authenticity of their digital creative works. This smart contract enables creators to mint portfolio pieces as NFTs, maintain provenance records, and manage their artistic collections with cryptographic proof of authorship.

## Overview

The NFT Creative Portfolios contract provides artists with a decentralized platform to:

- Mint unique portfolio pieces with embedded metadata
- Establish and verify artwork authenticity
- Transfer ownership while preserving creation history
- Build collections of verified creative works
- Maintain permanent records of artistic provenance

## Core Features

### Portfolio Minting
Artists can mint individual portfolio pieces with comprehensive metadata including title, description, creation date, medium, and external references to the actual artwork.

### Ownership Management
Transfer portfolio pieces between wallets while maintaining complete historical records of ownership changes and original creator information.

### Authenticity Verification
Each portfolio piece contains immutable data linking it to its creator, allowing anyone to verify the authenticity and provenance of digital artworks.

### Collection Building
Artists can build curated collections of their work, with each piece serving as a verifiable credential of their creative output.

## Contract Functions

### Public Functions

- `mint-portfolio-piece` - Create a new portfolio NFT with metadata
- `transfer-piece` - Transfer ownership to another principal
- `update-piece-metadata` - Update mutable metadata fields
- `set-piece-visibility` - Control public visibility status
- `burn-piece` - Permanently destroy a portfolio piece

### Read-Only Functions

- `get-piece-details` - Retrieve complete metadata for a piece
- `get-piece-owner` - Query current owner of a piece
- `get-creator-portfolio` - List all pieces by a creator
- `verify-authenticity` - Confirm creator and provenance
- `get-total-supply` - Get total minted pieces count
- `check-ownership` - Verify ownership of a specific piece

## Technical Specifications

- **Token Standard**: Custom NFT implementation
- **Metadata Storage**: On-chain storage of critical metadata
- **ID System**: Sequential uint token IDs
- **Access Control**: Creator and owner-based permissions

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
clarinet check
clarinet test
```

### Deployment

Deploy to devnet, testnet, or mainnet using Clarinet deployment plans.

## Use Cases

- **Digital Artists**: Prove ownership of digital artwork and illustrations
- **Photographers**: Create verifiable portfolios of photographic works
- **Designers**: Showcase and authenticate design projects
- **Creative Professionals**: Build blockchain-backed portfolios for client verification

## Security Considerations

- Only creators can mint pieces under their identity
- Only current owners can transfer pieces
- Original creator information is immutable
- Burn operations are irreversible

## License

MIT License - Open source and free to use
