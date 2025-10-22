# New Years Resolution Forensics Lab

Performs post-mortem analysis on goals that died quietly around January 18th.

## Overview

The New Years Resolution Forensics Lab is a blockchain-based system built on the Stacks blockchain using Clarity smart contracts. This project provides a humorous yet functional framework for tracking the lifecycle of New Year's resolutions and analyzing their survival rates.

## Project Description

This system performs comprehensive forensic analysis on New Year's resolutions, helping users understand why their ambitious goals tend to fade away shortly after the new year begins. Through blockchain technology, we create an immutable record of resolution commitments, progress tracking, and ultimate outcomes.

## Smart Contracts

### 1. Resolution Survival Rate Calculator
Tracks which resolutions make it past Valentine's Day (historically: none). This contract manages:
- Resolution registration with commitment timestamps
- Progress checkpoints and milestone tracking
- Survival metrics and statistical analysis
- Historical survival rate calculations

### 2. Vision Board Reality Divergence Mapper
Measures the distance between Pinterest inspiration and current life circumstances. This contract provides:
- Vision board goal registration
- Reality check-ins and progress updates
- Divergence calculation algorithms
- Comparative analysis between aspirations and outcomes

## Features

- **Immutable Resolution Tracking**: Store your resolutions permanently on the blockchain
- **Progress Monitoring**: Regular check-ins to track your journey
- **Statistical Analysis**: Data-driven insights into resolution survival patterns
- **Reality Divergence Metrics**: Quantify the gap between goals and achievements
- **Historical Comparisons**: Learn from past failures (and rare successes)

## Technology Stack

- **Blockchain**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite with Vitest

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/hamzaabdullahi5656305-crypto/New-Years-Resolution-Forensics-Lab.git

# Navigate to project directory
cd New-Years-Resolution-Forensics-Lab

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console for interactive testing
clarinet console
```

## Contract Architecture

### Data Structures

The contracts utilize Clarity's native data types including:
- Maps for storing resolution and vision board data
- Principal identifiers for user management
- Unsigned integers for timestamps and metrics
- String types for descriptions and metadata

### Core Functions

- Resolution registration and validation
- Progress update mechanisms
- Statistical calculation algorithms
- Query functions for data retrieval
- Administrative functions for system management

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
npm test
```

## Use Cases

1. **Personal Accountability**: Track your own resolutions with blockchain-backed proof
2. **Social Experiments**: Study resolution psychology through aggregated data
3. **Gamification**: Create challenges and competitions around goal achievement
4. **Research**: Analyze behavioral patterns in goal-setting and follow-through

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

This project is open source and available under the MIT License.

## Disclaimer

This project is created for educational and entertainment purposes. While the humor is dark, the underlying technology is serious and functional. Resolution survival rates may vary. Past performance does not guarantee future results. Objects in mirror are closer to failure than they appear.

## Contact

For questions, issues, or collaboration opportunities, please open an issue on GitHub.

---

*Remember: The blockchain never forgets... especially your abandoned gym membership goals.*
