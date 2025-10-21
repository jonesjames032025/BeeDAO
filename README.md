
A blockchain-based decentralized autonomous organization (DAO) designed to incentivize and reward honey producers while promoting sustainable beekeeping practices.

## Overview

BeeDAO is a smart contract system built on Stacks that creates a decentralized ecosystem for beekeepers to:
- Register as verified honey producers
- Report honey production data
- Receive rewards based on production metrics
- Participate in governance decisions
- Build a sustainable beekeeping community

## Key Features

### 🍯 Honey Production Tracking
- Beekeepers can register and verify their operations
- Track honey production with timestamp and quantity data
- Maintain transparent production records on-chain

### 🏆 Reward System
- Automatic reward distribution based on production volume
- Bonus rewards for consistent producers
- Quality multipliers for premium honey grades

### 🗳️ Governance
- Token-based voting system for DAO decisions
- Proposals for new features and reward adjustments
- Community-driven development

### 📊 Analytics & Transparency
- Real-time production statistics
- Producer rankings and achievements
- Historical data tracking

## Smart Contract Architecture

The BeeDAO system consists of a single comprehensive smart contract:

- **bee-dao.clar**: Main contract containing all core functionality
  - Producer registration and verification
  - Honey production reporting
  - Reward calculation and distribution
  - Governance and voting mechanisms
  - Data storage and retrieval functions

## Token Economics

### BEE Token
- Native utility token for the BeeDAO ecosystem
- Used for rewards, governance voting, and staking
- Fixed supply with deflationary mechanisms

### Reward Structure
- Base rewards: 10 BEE tokens per kg of honey produced
- Consistency bonus: +20% for monthly producers
- Quality multipliers: 1.2x for premium grade honey
- Early producer bonus: +50% for first 100 registered producers

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd BeeDAO

# Install dependencies
npm install

# Check contracts
clarinet check

# Run tests
clarinet test
```

### Usage

1. **Register as a Producer**
   ```clarity
   (contract-call? .bee-dao register-producer "My Bee Farm" "Location")
   ```

2. **Report Honey Production**
   ```clarity
   (contract-call? .bee-dao report-production u1000 u1) ;; 1000g, grade 1
   ```

3. **Claim Rewards**
   ```clarity
   (contract-call? .bee-dao claim-rewards)
   ```

## Contract Functions

### Public Functions
- `register-producer` - Register new honey producer
- `report-production` - Submit honey production data
- `claim-rewards` - Claim accumulated rewards
- `vote-on-proposal` - Participate in governance
- `create-proposal` - Create new governance proposal

### Read-Only Functions
- `get-producer-info` - Get producer details
- `get-total-production` - Get total honey production
- `get-reward-balance` - Check pending rewards
- `get-proposal-info` - Get proposal details

## Data Structures

### Producer
```clarity
{
  name: (string-ascii 50),
  location: (string-ascii 100),
  total-production: uint,
  last-report: uint,
  reward-balance: uint,
  verified: bool,
  registration-block: uint
}
```

### Production Report
```clarity
{
  producer: principal,
  quantity: uint,
  quality-grade: uint,
  timestamp: uint,
  block-height: uint
}
```

## Security Features

- Input validation for all public functions
- Access control for administrative functions
- Overflow protection in calculations
- Reentrancy protection for reward claims
- Time-based restrictions for production reports

## Testing

The project includes comprehensive tests covering:
- Producer registration flows
- Production reporting validation
- Reward calculation accuracy
- Governance mechanisms
- Edge cases and error conditions

Run tests with:
```bash
clarinet test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## Roadmap

### Phase 1 (Current)
- ✅ Basic producer registration
- ✅ Production tracking
- ✅ Reward distribution
- ✅ Simple governance

### Phase 2 (Future)
- Advanced analytics dashboard
- Integration with IoT sensors
- Multi-token rewards
- Cross-chain compatibility
- Mobile app interface

### Phase 3 (Long-term)
- Marketplace integration
- Insurance protocols
- Weather data integration
- Supply chain tracking

## License

MIT License - see LICENSE file for details

## Support

For questions or support:
- Create an issue on GitHub
- Join our Discord community
- Email: support@beedao.org

---

*Built with ❤️ for the beekeeping community*