# Meeting-That-Should-Have-Been-An-Email-Detector

## Overview

An AI-powered smart contract system that analyzes calendar invites and predicts which meetings will waste your life. Built on the Stacks blockchain using Clarity smart contracts, this system provides on-chain tracking and analysis of meeting patterns to help professionals reclaim their time.

## Description

Meeting-That-Should-Have-Been-An-Email-Detector is a decentralized application that uses blockchain technology to create transparency around meeting culture. The system tracks meeting metadata, identifies patterns of inefficient meetings, and provides insights into time management at the organizational level.

This project implements two core smart contracts:
- **synergy-buzzword-density-alert**: Flags meetings with excessive occurrences of corporate buzzwords
- **camera-off-multitasking-logger**: Tracks actual productivity during video-optional meetings

## Features

### Synergy Buzzword Density Alert
- Monitors meeting descriptions and titles for corporate jargon
- Flags meetings with >5 occurrences of terms like 'circle back', 'synergy', or 'low-hanging fruit'
- Maintains on-chain records of buzzword usage patterns
- Provides scoring system for meeting quality based on language analysis

### Camera-Off Multitasking Logger
- Tracks actual coding activity during video-optional standups
- Records productivity metrics during meeting times
- Creates transparency around meeting engagement
- Generates reports on time utilization

## Smart Contract Architecture

The system consists of two independent Clarity smart contracts:

1. **synergy-buzzword-density-alert.clar**
   - Meeting metadata storage
   - Buzzword detection and counting
   - Alert threshold management
   - Historical tracking of flagged meetings

2. **camera-off-multitasking-logger.clar**
   - Activity logging during meetings
   - Productivity metrics calculation
   - Meeting effectiveness scoring
   - Time tracking and reporting

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest
- **Version Control**: Git/GitHub

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/aliyuedota79-stack/Meeting-That-Should-Have-Been-An-Email-Detector.git

# Navigate to project directory
cd Meeting-That-Should-Have-Been-An-Email-Detector

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet console
```

## Contract Usage

### Synergy Buzzword Density Alert

```clarity
;; Flag a meeting with buzzword count
(contract-call? .synergy-buzzword-density-alert flag-meeting meeting-id buzzword-count)

;; Get meeting alert status
(contract-call? .synergy-buzzword-density-alert get-meeting-status meeting-id)
```

### Camera-Off Multitasking Logger

```clarity
;; Log activity during a meeting
(contract-call? .camera-off-multitasking-logger log-activity meeting-id activity-data)

;; Get productivity metrics
(contract-call? .camera-off-multitasking-logger get-productivity-score meeting-id)
```

## Project Structure

```
Meeting-That-Should-Have-Been-An-Email-Detector/
├── contracts/
│   ├── synergy-buzzword-density-alert.clar
│   └── camera-off-multitasking-logger.clar
├── tests/
│   ├── synergy-buzzword-density-alert.test.ts
│   └── camera-off-multitasking-logger.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
├── tsconfig.json
├── vitest.config.js
└── README.md
```

## Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
npm test

# Run specific contract tests
npm test synergy-buzzword-density-alert
npm test camera-off-multitasking-logger
```

## Deployment

### Testnet Deployment

```bash
# Deploy to testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

```bash
# Deploy to mainnet (use with caution)
clarinet deployments apply --mainnet
```

## Use Cases

1. **Corporate Environment**: Track meeting efficiency across departments
2. **Remote Teams**: Identify video fatigue and multitasking patterns
3. **Time Management**: Quantify time waste in organizational meetings
4. **Culture Analysis**: Measure corporate jargon proliferation
5. **Productivity Insights**: Correlate meeting attendance with actual work output

## Security Considerations

- All data stored on-chain is publicly visible
- Meeting identifiers should be anonymized to protect privacy
- Personal productivity data requires user consent
- Smart contracts are immutable once deployed

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## License

This project is open source and available under the MIT License.

## Contact

GitHub: [@aliyuedota79-stack](https://github.com/aliyuedota79-stack)

Project Link: [https://github.com/aliyuedota79-stack/Meeting-That-Should-Have-Been-An-Email-Detector](https://github.com/aliyuedota79-stack/Meeting-That-Should-Have-Been-An-Email-Detector)

## Acknowledgments

- Built on Stacks blockchain
- Powered by Clarity smart contracts
- Developed with Clarinet framework
- Inspired by the universal frustration with unnecessary meetings

---

**Note**: This system is designed for transparency and improvement of meeting culture. Always respect privacy and obtain proper consent before tracking individual activities.
