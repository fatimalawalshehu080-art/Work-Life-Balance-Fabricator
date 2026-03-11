# Work-Life-Balance-Fabricator

A decentralized smart contract system that generates the illusion of boundaries through strategic unavailability and aspirational lifestyle management.

## Overview

Work-Life-Balance-Fabricator is a blockchain-based solution built on the Stacks network using Clarity smart contracts. The system creates and manages virtual boundaries between work and personal life, enabling users to maintain the appearance of balance without actual lifestyle changes.

## Core Concepts

### Strategic Unavailability
The platform simulates time boundaries and buffer periods that create the perception of work-life separation, even when such boundaries don't exist in reality.

### Aspirational Activity Management
Users can broadcast lifestyle activities and hobbies on social media platforms without the need for actual participation, maintaining a curated public persona.

## Smart Contracts

### 1. Perpetual Commute Simulator
Creates and manages virtual buffer time between work and home environments. This contract simulates commute periods, transition times, and availability windows that signal professional boundaries to colleagues and personal boundaries to family.

**Key Features:**
- Virtual commute scheduling
- Buffer time allocation
- Availability status management
- Transition period tracking

### 2. Hobby Status Updater
Manages and publishes aspirational activities to social platforms without requiring actual engagement. This contract handles the creation, scheduling, and broadcasting of lifestyle content that projects an image of balanced living.

**Key Features:**
- Activity creation and scheduling
- Status update automation
- Social media integration tracking
- Engagement simulation

## Technical Architecture

### Built With
- **Clarity**: Smart contract language for Stacks blockchain
- **Clarinet**: Development environment and testing framework
- **Stacks Blockchain**: Layer-1 blockchain secured by Bitcoin

### Contract Design Principles
- No cross-contract calls for simplified execution
- Self-contained functionality within each contract
- Transparent state management
- Gas-efficient operations

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Setup
```bash
# Clone the repository
git clone https://github.com/fatimalawalshehu080-art/Work-Life-Balance-Fabricator.git

# Navigate to project directory
cd Work-Life-Balance-Fabricator

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

## Development

### Running Tests
```bash
clarinet test
```

### Contract Deployment
```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet/mainnet
clarinet deploy --testnet
```

## Usage

### Perpetual Commute Simulator
```clarity
;; Create a virtual commute session
(contract-call? .perpetual-commute-simulator create-commute 
  duration 
  start-time 
  end-time)

;; Check current availability status
(contract-call? .perpetual-commute-simulator get-availability-status user)
```

### Hobby Status Updater
```clarity
;; Create aspirational activity
(contract-call? .hobby-status-updater create-activity 
  activity-name 
  scheduled-time 
  platform)

;; Broadcast activity status
(contract-call? .hobby-status-updater broadcast-status activity-id)
```

## Project Structure
```
Work-Life-Balance-Fabricator/
├── contracts/
│   ├── perpetual-commute-simulator.clar
│   └── hobby-status-updater.clar
├── tests/
│   ├── perpetual-commute-simulator.test.ts
│   └── hobby-status-updater.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All contract functions include proper authorization checks
- State mutations are protected against unauthorized access
- Input validation prevents malformed data
- No external dependencies reduce attack surface

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Disclaimer

This project is intended for educational and entertainment purposes. The concept explores the intersection of blockchain technology and modern work culture through a satirical lens.

## Contact

Project Link: [https://github.com/fatimalawalshehu080-art/Work-Life-Balance-Fabricator](https://github.com/fatimalawalshehu080-art/Work-Life-Balance-Fabricator)

---

Built with ♥ on the Stacks blockchain
