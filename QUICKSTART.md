# TractorShare DAO - Quick Start Guide

Get TractorShare DAO running in 5 minutes!

## Prerequisites

- Node.js 18+
- npm or yarn
- MetaMask or compatible wallet

## Installation

```bash
# Clone the repository
cd ngo-trustchain

# Install dependencies
npm install
cd frontend && npm install && cd ..
cd backend && npm install && cd ..
```

## Configuration

```bash
# Setup environment
cp .env.example .env
```

Edit `.env`:
```bash
PRIVATE_KEY=your_private_key_here
POLYGON_RPC_URL=https://polygon-rpc.com
```

## Run Locally

### Terminal 1 - Blockchain
```bash
npx hardhat node
```

### Terminal 2 - Deploy Contracts
```bash
npm run deploy:local
```

### Terminal 3 - Backend
```bash
cd backend
npm run dev
```

### Terminal 4 - Frontend
```bash
cd frontend
npm run dev
```

## Access

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:3001
- **Blockchain**: http://localhost:8545

## Test

```bash
npm test
```

## Next Steps

1. **Connect MetaMask** to localhost:8545
2. **Import test account** from Hardhat output
3. **Open DApp** at http://localhost:3000
4. **Explore** assets and governance

## Documentation

- Full README: [README.md](./README.md)
- All Docs: [docs/](./docs/)
- Submission: [docs/HACKATHON_SUBMISSION.md](./docs/HACKATHON_SUBMISSION.md)

## Help

Having issues? Check:
- [docs/DEPLOYMENT.md](./docs/DEPLOYMENT.md) - Detailed deployment guide
- [docs/CONTRIBUTING.md](./docs/CONTRIBUTING.md) - Development setup

---

**🚀 Happy Building!**
