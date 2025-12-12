# NFT Smart Contract with Comprehensive Automated Test Suite

## Overview
ERC-721 NFT collection with capped supply, owner-gated minting, pausable minting, configurable base URI, and a Hardhat test suite. The project is Dockerized for reproducible builds and tests.

## Tech Stack
- Node.js 18.19 (base image: node:18.19-alpine)
- Hardhat 2.x with @nomicfoundation/hardhat-toolbox
- Solidity 0.8.23

## Local Development
Install dependencies and run tests locally:

```bash
npm install
npx hardhat compile
npx hardhat test
```

## Docker Usage
Build and run the test suite inside the container. The Dockerfile installs all dependencies, compiles, and defaults to running tests.

```bash    
# Build image
docker build -t nft-contract .

# Run tests
docker run --rm nft-contract
```

## Assumptions
- No environment variables are required for local testing.
- Base image choice prioritizes small footprint (Alpine) while installing build tools needed for Hardhat.

## Project Structure
- contracts/NftCollection.sol — ERC-721 implementation with capped supply and pauseable minting
- test/NftCollection.test.js — Hardhat test suite
- hardhat.config.js — Hardhat configuration
- Dockerfile — Reproducible environment for compile/test
- .dockerignore — Trim build context