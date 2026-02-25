# Third-Party-API-Wrapper-Reinvention-Compulsion

## Overview

The Third-Party-API-Wrapper-Reinvention-Compulsion system is a blockchain-based solution designed to address the common software development anti-pattern known as "Not Invented Here Syndrome." This project implements two smart contracts on the Stacks blockchain using Clarity to help developers assess, track, and manage the burden of building custom API wrappers when battle-tested libraries already exist.

## Problem Statement

In modern software development, teams often face the temptation to rebuild existing libraries and API wrappers, believing their custom implementation will be superior. This leads to:

- **Increased maintenance burden** when APIs update
- **Technical debt** from maintaining compatibility layers
- **Resource waste** duplicating existing solutions
- **Quality issues** from reinventing already-tested code

## System Architecture

This project consists of two independent smart contracts:

### 1. Not-Invented-Here-Syndrome-Severity Contract
Measures and tracks the resistance level to using established libraries versus building from scratch.

**Key Features:**
- Severity level assessment (0-100 scale)
- Project categorization and tracking
- Historical data collection
- Decision impact analysis

### 2. API-Wrapper-Maintenance-Burden-Realization Contract
Captures the regret metrics when teams realize the true cost of maintaining custom API wrappers after updates.

**Key Features:**
- Burden tracking over time
- API update impact measurement
- Compatibility layer cost analysis
- Regret scoring system

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite

## Project Structure

```
Third-Party-API-Wrapper-Reinvention-Compulsion/
├── contracts/
│   ├── not-invented-here-syndrome-severity.clar
│   └── api-wrapper-maintenance-burden-realization.clar
├── tests/
│   ├── not-invented-here-syndrome-severity.test.ts
│   └── api-wrapper-maintenance-burden-realization.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ (for testing)
- Basic understanding of Clarity smart contracts

### Installation

1. Clone this repository:
```bash
git clone https://github.com/ladididrs-source/Third-Party-API-Wrapper-Reinvention-Compulsion.git
cd Third-Party-API-Wrapper-Reinvention-Compulsion
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Running Tests

Execute the test suite:
```bash
clarinet test
```

### Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Contract Interfaces

### Not-Invented-Here-Syndrome-Severity

**Public Functions:**
- `assess-severity`: Evaluate the severity of NIH syndrome for a project
- `get-project-data`: Retrieve stored project information
- `update-decision`: Record development decisions

### API-Wrapper-Maintenance-Burden-Realization

**Public Functions:**
- `record-burden`: Log maintenance burden incidents
- `calculate-regret-score`: Compute regret metrics
- `get-burden-history`: Access historical burden data

## Use Cases

1. **Technical Decision Tracking**: Document why custom wrappers were chosen
2. **Cost Analysis**: Quantify the real cost of maintaining custom code
3. **Team Education**: Learn from past decisions through on-chain data
4. **Process Improvement**: Identify patterns in poor architectural choices

## Development Workflow

1. Create feature branch from `development`
2. Implement contract changes
3. Run `clarinet check` to verify syntax
4. Write and run tests
5. Submit pull request to `development`
6. After review, merge to `main`

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and ensure they pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and deployed on the Stacks blockchain.

Co-Authored-By: Oz <oz-agent@warp.dev>
