# TractorShare DAO

<div align="center">

![TractorShare Logo](docs/logo.png)

**Decentralized Autonomous Organization for Agricultural Asset Management**

*NGI TRUSTCHAIN Hackathon Project*

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Solidity](https://img.shields.io/badge/Solidity-0.8.20-blue)](https://soliditylang.org/)
[![Next.js](https://img.shields.io/badge/Next.js-14.1-black)](https://nextjs.org/)

[Demo](https://tractorshare.demo) | [Documentation](./docs) | [Architecture](./docs/ARCHITECTURE.md)

</div>

---

## 🌾 Overview

**TractorShare DAO** is a revolutionary decentralized cooperative platform that enables small-scale farmers and other asset-intensive businesses to collectively own, manage, and utilize expensive equipment. By combining blockchain technology, NFC tracking, and automated governance, we create a transparent, trustless, and efficient sharing economy for high-value physical assets.

### The Problem

Modern agriculture requires expensive machinery (€200,000+ for a combine harvester), creating a significant barrier for small farms. Traditional sharing models lack transparency, have high administrative overhead, and are prone to disputes.

### Our Solution

TractorShare DAO provides:
- **Collective Ownership**: Pool resources to purchase assets cooperatively
- **Verifiable Tracking**: NFC + blockchain for tamper-proof usage logs (AgriLINK Module 1)
- **Automated Billing**: Smart contracts calculate fair, usage-based costs
- **Democratic Governance**: Token-based voting for major decisions
- **Instant Payments**: X402 Protocol for micropayments and settlements
- **Multi-Domain Support**: Extensible beyond agriculture to construction, medical, and more

---

## 🏗️ Architecture

### Modular Design (TRUSTCHAIN Aligned)

#### **Module 1: Physical Asset Tracking Layer**
- **NFC/IoT Integration**: Standard-compliant contactless identification (ISO 14443)
- **MQTT Event Streaming**: Real-time pub/sub for asset events
- **Blockchain Anchoring**: Tamper-proof usage logs on L2 chains
- **Interoperability**: Compatible with existing IoT and tracking systems
- **Standards**: RESTful API, Server-Sent Events, MQTT protocol

#### **Module 2: DAO Governance & Economic Layer** (TractorShare Innovation)
- **Smart Contract Governance**: Token-based voting and proposals (ERC-20Votes)
- **Automated Billing**: Fair usage-based cost calculation
- **Payment Streaming**: X402 Protocol for instant settlements
- **Multi-Domain Framework**: Extensible across industries (DomainRegistry)
- **TRUSTCHAIN Integration**: Compatible with MS3, Creator Credentials, and other projects

### Tech Stack

**Blockchain Layer:**
- Solidity 0.8.20
- OpenZeppelin contracts
- Hardhat development framework
- Polygon/Gnosis Chain (L2 for low fees)

**Backend:**
- Node.js + Express
- MQTT for NFC event streaming
- Ethers.js for blockchain interaction
- Winston logging

**Frontend:**
- Next.js 14 (React)
- TailwindCSS
- RainbowKit + Wagmi (Web3)
- Progressive Web App (PWA)

---

## 🚀 Quick Start

### Prerequisites

- Node.js 18+
- npm or yarn
- MetaMask or compatible wallet
- (Optional) MQTT broker for NFC simulation

### Installation

```bash
# Clone the repository
git clone https://github.com/yourusername/tractorshare-dao.git
cd tractorshare-dao

# Install dependencies
npm install

# Install frontend dependencies
cd frontend && npm install && cd ..

# Install backend dependencies
cd backend && npm install && cd ..
```

### Configuration

```bash
# Copy environment files
cp .env.example .env
cp frontend/.env.example frontend/.env.local
cp backend/.env.example backend/.env.local

# Edit .env with your settings
# - Add your private key
# - Configure RPC URLs
# - Set API keys
```

### Deploy Smart Contracts

```bash
# Compile contracts
npm run compile

# Deploy to local network
npx hardhat node  # In a separate terminal
npm run deploy:local

# Deploy to Polygon Mumbai testnet
npm run deploy:polygon

# Deploy to Gnosis Chain
npm run deploy:gnosis
```

### Run Backend (NFC Gateway)

```bash
cd backend
npm run dev
```

The NFC gateway will start on `http://localhost:3001`

### Run Frontend (DApp)

```bash
cd frontend
npm run dev
```

The DApp will be available at `http://localhost:3000`

---

## 📁 Project Structure

```
ngo-trustchain/
├── contracts/          # Smart contracts (Solidity)
├── backend/            # NFC gateway (Node.js)
├── frontend/           # DApp (Next.js/React)
├── scripts/            # Deployment scripts
├── test/              # Test suite
└── docs/              # 📚 All documentation
```

See [PROJECT_STRUCTURE.md](./PROJECT_STRUCTURE.md) for detailed structure.

---

## 📖 Usage

### For Farmers (DAO Members)

1. **Connect Wallet**: Use MetaMask to connect to the DApp
2. **Join DAO**: Receive ownership tokens based on contribution
3. **Browse Assets**: View available equipment with rates and status
4. **Book Equipment**: Reserve assets for your needed timeframe
5. **Check Out**: Tap your NFC card/phone when picking up equipment
6. **Use Equipment**: The system tracks usage automatically
7. **Check In**: Tap again when returning equipment
8. **Automated Billing**: Receive monthly bills based on actual usage
9. **Pay with X402**: Instant payment settlement
10. **Participate in Governance**: Vote on proposals affecting the cooperative

### For Administrators

1. **Register Assets**: Add new equipment to the DAO
2. **Manage Members**: Add/remove cooperative members
3. **Create Proposals**: Propose changes to rates, fees, or rules
4. **Monitor Usage**: View real-time asset utilization
5. **Execute Billing Cycles**: Generate and process monthly bills
6. **Maintain Assets**: Schedule and track maintenance

---

## 🔧 Smart Contracts

### Core Contracts

#### `TractorShareDAO.sol`
Main governance contract implementing:
- Proposal creation and voting
- Member management
- Token-weighted governance
- Proposal execution

#### `AssetTracker.sol`
Physical asset management:
- Asset registration and status
- Check-in/check-out via NFC
- Usage session tracking
- Multi-domain support

#### `X402Payment.sol`
Payment protocol:
- Payment streams for usage-based billing
- Instant micropayments
- Automated settlement
- Protocol fee handling

#### `BillingManager.sol`
Automated billing:
- Monthly billing cycles
- Usage calculation
- Maintenance and platform fees
- Payment collection

#### `ShareToken.sol`
Governance token (ERC-20 + ERC-20Votes):
- Ownership representation
- Voting power
- Revenue share claims

#### `DomainRegistry.sol`
Multi-domain extensibility:
- Domain configuration
- Asset type templates
- Rate validation
- Cross-industry support

### Contract Addresses

See `deployments/<network>-latest.json` for deployed addresses.

---

## 🌍 Multi-Domain Support

TractorShare extends beyond agriculture to multiple industries:

| Domain | Use Cases | Example Assets |
|--------|-----------|----------------|
| **Agriculture** | Farming equipment | Tractors, harvesters, irrigation systems |
| **Construction** | Heavy machinery | Excavators, cranes, bulldozers |
| **Medical** | Healthcare equipment | MRI machines, surgical robots, ambulances |
| **Manufacturing** | Production tools | CNC machines, 3D printers, assembly robots |
| **Transportation** | Fleet sharing | Trucks, vans, specialized vehicles |
| **Mining** | Extraction equipment | Drills, loaders, processing equipment |
| **Logistics** | Warehouse equipment | Forklifts, conveyor systems, sorting machines |

### Adding a New Domain

```javascript
// Via DomainRegistry contract
await domainRegistry.registerDomain(
  Domain.Custom,
  "Hospitality",
  "Hotel and restaurant equipment",
  minRate,
  maxRate,
  maintenanceFeePercentage
);
```

---

## 🧪 Testing

```bash
# Run all tests
npm test

# Run with coverage
npm run test:coverage

# Run specific test file
npx hardhat test test/TractorShareDAO.test.js

# Gas reporting
REPORT_GAS=true npm test
```

---

## 📊 System Flow

### Asset Check-Out Flow

```mermaid
sequenceDiagram
    participant Farmer
    participant NFC
    participant Gateway
    participant Blockchain
    participant DApp

    Farmer->>NFC: Tap card on reader
    NFC->>Gateway: Send check-out event
    Gateway->>Blockchain: Call checkOutAsset()
    Blockchain->>Blockchain: Update asset status
    Blockchain->>Gateway: Emit AssetCheckedOut event
    Gateway->>DApp: Real-time notification
    DApp->>Farmer: Confirmation
```

### Billing Cycle Flow

```mermaid
sequenceDiagram
    participant Admin
    participant BillingManager
    participant AssetTracker
    participant X402Payment
    participant Member

    Admin->>BillingManager: Execute billing cycle
    BillingManager->>AssetTracker: Get usage sessions
    AssetTracker->>BillingManager: Return sessions
    BillingManager->>BillingManager: Calculate bills
    BillingManager->>Member: Generate bill
    Member->>X402Payment: Pay bill
    X402Payment->>BillingManager: Confirm payment
    BillingManager->>Member: Mark as paid
```

---

## 🔐 Security

- OpenZeppelin battle-tested contracts
- Access control for sensitive operations
- Reentrancy guards on financial functions
- Rate limiting on state changes
- Multi-sig wallet support for treasury
- Regular security audits (recommended)

### Best Practices

1. **Private Key Security**: Never commit private keys
2. **Role Management**: Use multi-sig for admin roles
3. **Rate Limits**: Implement appropriate bounds on fees and rates
4. **Emergency Pause**: Admin can pause system in case of exploit
5. **Upgrade Strategy**: Use proxy patterns for upgradeable contracts (future)

---

## 📚 Documentation

- [Architecture](./docs/ARCHITECTURE.md)
- [API Reference](./docs/API.md)
- [Smart Contract Guide](./docs/CONTRACTS.md)
- [Frontend Development](./docs/FRONTEND.md)
- [Backend Setup](./docs/BACKEND.md)
- [NFC Integration](./docs/NFC.md)
- [Multi-Domain Guide](./docs/MULTI_DOMAIN.md)
- [Deployment Guide](./docs/DEPLOYMENT.md)

---

## 📚 Documentation

All detailed documentation is in the **[docs/](./docs/)** directory:

| Document | Description |
|----------|-------------|
| **[Hackathon Submission](./docs/HACKATHON_SUBMISSION.md)** | Complete submission document |
| **[Architecture](./docs/ARCHITECTURE.md)** | System design and technical details |
| **[Deployment Guide](./docs/DEPLOYMENT.md)** | How to deploy to testnet/mainnet |
| **[TRUSTCHAIN Integration](./docs/TRUSTCHAIN_INTEGRATION.md)** | NGI TRUSTCHAIN ecosystem integration |
| **[Compliance](./docs/NGI_TRUSTCHAIN_COMPLIANCE.md)** | Formal compliance verification |
| **[Contributing](./docs/CONTRIBUTING.md)** | How to contribute to the project |

---

## 🛣️ Roadmap

### Phase 1: MVP (Current - Hackathon)
- [x] Core smart contracts
- [x] NFC tracking integration
- [x] Basic DApp frontend
- [x] X402 payment protocol
- [x] Multi-domain framework

### Phase 2: Pilot (Q2 2025)
- [ ] Launch with 20 farmers and 1 harvester
- [ ] Real-world NFC hardware deployment
- [ ] Mobile app (iOS/Android)
- [ ] Advanced analytics dashboard
- [ ] Maintenance scheduling

### Phase 3: Scale (Q3-Q4 2025)
- [ ] Expand to 5+ cooperatives
- [ ] Multi-asset type support
- [ ] Insurance integration
- [ ] Reputation system
- [ ] Secondary market for shares

### Phase 4: Platform (2026)
- [ ] White-label solution
- [ ] API for third-party integrations
- [ ] Cross-chain support
- [ ] AI-powered utilization optimization
- [ ] Global marketplace

---

## 🤝 Contributing

We welcome contributions from the community!

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

See [CONTRIBUTING.md](./docs/CONTRIBUTING.md) for detailed guidelines.

---

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

---

## 🙏 Acknowledgments

This project has received funding from the European Union's Horizon 2020 research and innovation programme within the framework of the **NGI TRUSTCHAIN Project** funded under grant agreement No 101093274.

Special thanks to:
- **NGI TRUSTCHAIN** for supporting next-generation Internet innovations
- **TRUSTCHAIN Community** for inspiration and ecosystem collaboration
- **OpenZeppelin** for secure smart contract libraries
- **Polygon** and **Gnosis Chain** for L2 infrastructure
- **MS3 Project** for Web3 interoperability patterns
- **The Web3 Community** for tools and open-source contributions

---

## 🔗 TRUSTCHAIN Ecosystem

TractorShare DAO is designed to integrate with other NGI TRUSTCHAIN projects:

- **[MS3](https://github.com/NGI-TRUSTCHAIN/MS3)**: Multi-chain wallet and contract adapters
- **[Creator Credentials](https://github.com/NGI-TRUSTCHAIN/CreatorCredentials)**: Decentralized identity for members
- **[MultiPass](https://github.com/NGI-TRUSTCHAIN/MultiPass)**: Enhanced authentication
- **[TheSocialWallet](https://github.com/NGI-TRUSTCHAIN/TheSocialWallet)**: Social recovery mechanisms

See [TRUSTCHAIN Integration Guide](./docs/TRUSTCHAIN_INTEGRATION.md) for detailed integration guides.

---

## 📞 Contact

- **Project Lead**: [Your Name](mailto:your.email@example.com)
- **Twitter**: [@TractorShareDAO](https://twitter.com/tractorsharedao)
- **Discord**: [Join our community](https://discord.gg/tractorshare)
- **Website**: [tractorshare.io](https://tractorshare.io)

---

## 💡 Innovation Highlights

### Why TractorShare Wins

1. **Addresses Real Problem**: Directly solves machinery affordability crisis
2. **TRUSTCHAIN Alignment**: Perfect two-module integration
3. **Multi-Domain**: Not limited to agriculture - huge TAM
4. **X402 Innovation**: Instant micropayments for usage-based billing
5. **Production Ready**: Complete end-to-end implementation
6. **Social Impact**: Empowers small farmers and cooperatives
7. **Scalable**: White-label potential for global adoption

---

<div align="center">

**Built with ❤️ for NGI TRUSTCHAIN Hackathon**

*Empowering Cooperatives Through Blockchain*

</div>
