# TractorShare DAO - Architecture Documentation

## System Overview

TractorShare DAO is built on a layered architecture that separates concerns between physical asset tracking, blockchain logic, and user interfaces.

```
┌─────────────────────────────────────────────────────────────┐
│                     User Interface Layer                     │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │   Web DApp   │  │  Mobile App  │  │   Admin UI   │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│                     Application Layer                        │
│  ┌──────────────────────────────────────────────────┐       │
│  │            NFC Gateway Service (Node.js)         │       │
│  │  • MQTT Event Listener                           │       │
│  │  • Blockchain Integration                        │       │
│  │  • REST API                                      │       │
│  └──────────────────────────────────────────────────┘       │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│                   Blockchain Layer (L2)                      │
│  ┌──────────────────────────────────────────────────┐       │
│  │              Smart Contracts                     │       │
│  │                                                  │       │
│  │  ┌──────────────────┐  ┌──────────────────┐    │       │
│  │  │ TractorShareDAO  │  │  AssetTracker    │    │       │
│  │  └──────────────────┘  └──────────────────┘    │       │
│  │                                                  │       │
│  │  ┌──────────────────┐  ┌──────────────────┐    │       │
│  │  │  X402Payment     │  │ BillingManager   │    │       │
│  │  └──────────────────┘  └──────────────────┘    │       │
│  │                                                  │       │
│  │  ┌──────────────────┐  ┌──────────────────┐    │       │
│  │  │   ShareToken     │  │ DomainRegistry   │    │       │
│  │  └──────────────────┘  └──────────────────┘    │       │
│  └──────────────────────────────────────────────────┘       │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│                     Physical Layer                           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐      │
│  │  NFC Reader  │  │   Machinery   │  │  User Card   │      │
│  └──────────────┘  └──────────────┘  └──────────────┘      │
└─────────────────────────────────────────────────────────────┘
```

## Module Integration: TRUSTCHAIN Two-Module Mandate

### Module 1: AgriLINK (Existing TRUSTCHAIN Project)

**Purpose**: Physical asset tracking with verifiable usage logs

**Components**:
- NFC hardware (readers, tags, cards)
- Edge device gateway for data collection
- Blockchain anchoring service
- Tamper-proof event logging

**Responsibilities**:
1. Capture NFC tap events (check-in/check-out)
2. Timestamp and authenticate events
3. Anchor event data to blockchain
4. Provide read-only access to usage logs

**Integration Points**:
- MQTT broker for real-time events
- REST API for historical data
- Blockchain events (AssetCheckedOut, AssetCheckedIn)

### Module 2: TractorShare Innovation (Novel Extension)

**Purpose**: Governance, billing, and economic management layer

**Components**:
- Smart contracts (DAO, Billing, Payment)
- Governance mechanisms
- Automated billing engine
- Payment processing (X402)

**Responsibilities**:
1. Manage cooperative membership
2. Facilitate democratic decision-making
3. Calculate usage-based costs
4. Process payments and revenue sharing
5. Manage asset lifecycle

**Value Add**:
- Transforms passive tracking into active economic system
- Enables trustless cooperative ownership
- Automates complex financial calculations
- Provides multi-domain extensibility

## Smart Contract Architecture

### Contract Relationships

```solidity
TractorShareDAO (Governance)
    ├── owns → ShareToken (ERC-20 + Votes)
    ├── manages → AssetTracker
    ├── configures → BillingManager
    └── references → DomainRegistry

AssetTracker (Asset Management)
    ├── tracks → Physical Assets
    ├── records → Usage Sessions
    └── enforces → Access Control

X402Payment (Payment Protocol)
    ├── manages → Payment Streams
    ├── handles → Instant Payments
    └── collects → Protocol Fees

BillingManager (Automated Billing)
    ├── queries → AssetTracker (usage data)
    ├── uses → X402Payment (settlement)
    └── reports to → TractorShareDAO

DomainRegistry (Multi-Domain)
    ├── defines → Asset Categories
    ├── validates → Rate Ranges
    └── stores → Asset Type Templates
```

### Key Design Patterns

#### 1. Role-Based Access Control (RBAC)
```solidity
bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");
bytes32 public constant DAO_ROLE = keccak256("DAO_ROLE");
bytes32 public constant NFC_GATEWAY_ROLE = keccak256("NFC_GATEWAY_ROLE");
```

**Roles**:
- `DEFAULT_ADMIN_ROLE`: System administrator
- `OPERATOR_ROLE`: Can register and manage assets
- `DAO_ROLE`: DAO contract (automated actions)
- `NFC_GATEWAY_ROLE`: Authorized to record check-ins/outs
- `BILLING_ROLE`: Can execute billing cycles

#### 2. Event-Driven Architecture

All critical state changes emit events:
```solidity
event AssetCheckedOut(uint256 indexed assetId, address indexed user, uint256 timestamp);
event AssetCheckedIn(uint256 indexed assetId, address indexed user, uint256 timestamp, uint256 duration);
event BillGenerated(address indexed member, uint256 indexed period, uint256 amount);
event ProposalCreated(uint256 indexed proposalId, address indexed proposer);
```

Benefits:
- Off-chain indexing and analytics
- Real-time notifications
- Audit trail
- Integration with external systems

#### 3. Separation of Concerns

Each contract has a single, well-defined responsibility:
- **TractorShareDAO**: Governance only
- **AssetTracker**: Physical asset state only
- **BillingManager**: Financial calculations only
- **X402Payment**: Payment processing only

#### 4. Upgradability (Future)

While not implemented in this version, the architecture supports proxy patterns:
```
User → Proxy Contract → Implementation Contract
```

## Data Flow

### Check-Out Flow

```
1. Farmer taps NFC card on machinery
2. NFC Reader → MQTT Broker: {"assetId": 0, "userId": "...", "action": "checkout"}
3. NFC Gateway subscribes to MQTT topic
4. Gateway validates event
5. Gateway → Blockchain: assetTracker.checkOutAsset(0, userAddress)
6. Smart Contract updates asset status to "InUse"
7. Event emitted: AssetCheckedOut(0, userAddress, timestamp)
8. Frontend receives real-time update via WebSocket
9. User sees confirmation in DApp
```

### Billing Flow

```
1. Admin triggers monthly billing cycle
2. BillingManager queries AssetTracker for all usage sessions
3. For each member:
   a. Calculate total usage hours
   b. Calculate base cost (hours * hourly_rate)
   c. Add maintenance fee percentage
   d. Add platform fee percentage
   e. Generate Bill struct
4. Bills stored on-chain and indexed off-chain
5. Members receive notification
6. Member pays via X402 instant payment
7. Payment confirmed and bill marked as paid
```

### Governance Flow

```
1. Member creates proposal (must have minimum tokens)
2. Proposal enters voting period (7 days)
3. Members cast votes weighted by token holdings
4. After voting period:
   - If quorum met and majority for: Succeeded
   - Otherwise: Defeated
5. If Succeeded, anyone can execute
6. Execution triggers proposal-specific logic
7. Proposal marked as Executed
```

## Technology Decisions

### Why Polygon/Gnosis Chain?

1. **Low Transaction Costs**: Essential for micropayments
2. **Fast Finality**: Quick confirmation for check-ins/outs
3. **EVM Compatible**: Use standard Solidity tools
4. **Proven Security**: Backed by Ethereum L1
5. **Good Ecosystem**: Wallets, explorers, infrastructure

### Why MQTT for NFC Events?

1. **Lightweight**: Perfect for IoT/edge devices
2. **Real-Time**: Publish-subscribe for instant notifications
3. **Reliable**: Quality of Service (QoS) levels
4. **Scalable**: Can handle thousands of devices
5. **Standard**: Wide hardware support

### Why Next.js for Frontend?

1. **SEO Friendly**: Server-side rendering
2. **PWA Support**: Mobile-first, offline capable
3. **Performance**: Automatic code splitting
4. **Developer Experience**: Hot reload, TypeScript
5. **Deployment**: Easy static export

### Why X402 Protocol?

1. **Streaming Payments**: Perfect for usage-based billing
2. **Instant Settlement**: No waiting for confirmations
3. **Micropayments**: Efficient for small transactions
4. **Transparent**: All payments on-chain
5. **Programmable**: Can integrate with smart contracts

## Security Considerations

### Smart Contract Security

1. **Reentrancy Guards**: On all external calls
2. **Access Control**: RBAC on sensitive functions
3. **Input Validation**: Check all parameters
4. **Integer Overflow**: Using Solidity 0.8.x safe math
5. **Rate Limiting**: Bounds on fees and parameters

### Backend Security

1. **API Authentication**: JWT or API keys
2. **Rate Limiting**: Prevent DoS attacks
3. **Input Sanitization**: Validate all inputs
4. **Secure Communication**: HTTPS/WSS only
5. **Private Key Management**: Hardware wallets, KMS

### Frontend Security

1. **XSS Prevention**: React auto-escaping
2. **CSRF Protection**: Token-based authentication
3. **Secure Storage**: Never store private keys
4. **Wallet Integration**: Use standard connectors
5. **Content Security Policy**: Strict CSP headers

## Scalability

### Current Limits

- ~100 transactions per second (L2 limit)
- ~1000 concurrent users (backend limit)
- ~10,000 assets per domain (gas efficiency)

### Optimization Strategies

1. **Batch Operations**: Group multiple actions
2. **Off-Chain Indexing**: Use The Graph or similar
3. **Caching**: Redis for frequently accessed data
4. **CDN**: Static assets on CDN
5. **Horizontal Scaling**: Multiple backend instances

### Future Improvements

1. **Rollup Migration**: Move to zkRollup for higher throughput
2. **Sharding**: Separate chains per domain
3. **State Channels**: Off-chain usage tracking
4. **IPFS**: Store large documents off-chain
5. **Oracles**: Automated price feeds for rates

## Multi-Domain Architecture

The system is designed to extend beyond agriculture:

```solidity
enum Domain {
    Agriculture,    // Tractors, harvesters
    Construction,   // Excavators, cranes
    Manufacturing,  // CNC machines, robots
    Transportation, // Trucks, vans
    Medical,        // MRI, surgical equipment
    Logistics,      // Forklifts, conveyors
    Mining,         // Drills, loaders
    Hospitality,    // Kitchen equipment
    Custom          // User-defined
}
```

Each domain has:
- **Unique rate ranges**: Medical equipment more expensive
- **Maintenance schedules**: Different for each asset type
- **Certification requirements**: Safety and compliance
- **Asset type templates**: Pre-configured settings

## Monitoring and Analytics

### On-Chain Metrics

- Total value locked (TVL)
- Number of active cooperatives
- Asset utilization rates
- Revenue generated
- Governance participation

### Off-Chain Metrics

- API response times
- NFC event latency
- User engagement
- Transaction success rates
- Error rates

### Dashboards

1. **Admin Dashboard**: System health, usage stats
2. **DAO Dashboard**: Governance activity, treasury
3. **Member Dashboard**: Personal usage, bills
4. **Analytics Dashboard**: Business intelligence

## Deployment Architecture

### Development
```
Local Hardhat Node → Local Backend → Local Frontend
```

### Staging
```
Mumbai Testnet → Staging Backend (AWS) → Staging Frontend (Vercel)
```

### Production
```
Polygon/Gnosis → Production Backend (AWS/GCP) → Production Frontend (CDN)
                      ↓
                 Load Balancer
                      ↓
              Multiple Instances
                      ↓
                Database Cluster
```

## Future Architecture Enhancements

1. **Cross-Chain Support**: Bridge to other L1/L2s
2. **Decentralized Storage**: IPFS for documents
3. **ZK Proofs**: Privacy-preserving usage tracking
4. **DAO Tooling**: Integration with Snapshot, Tally
5. **Mobile Native**: React Native app
6. **AI/ML**: Predictive maintenance, optimization
7. **Insurance Layer**: Automated insurance claims
8. **Secondary Markets**: Trade ownership shares

---

This architecture provides a solid foundation for a production-ready cooperative asset management platform while maintaining flexibility for future growth and domain expansion.
