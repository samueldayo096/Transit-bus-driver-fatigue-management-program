# Transit Bus Driver Fatigue Management Program

## Overview

A blockchain-based safety platform designed to monitor driver shift lengths, enforce mandatory rest requirements, and prevent drowsy driving incidents in public transit operations. This smart contract system ensures compliance with Hours of Service (HOS) regulations while protecting driver wellbeing and passenger safety.

## Purpose

Drowsy driving is a significant safety risk in transit operations. Driver fatigue contributes to accidents, reduced reaction times, and impaired decision-making. This system provides:

- **Real-time duty hour tracking** for all transit drivers
- **Automated rest period enforcement** based on regulatory requirements
- **Fatigue risk identification** through pattern analysis
- **Schedule adjustment recommendations** to prevent violations
- **Incident prevention** through proactive monitoring
- **Regulatory compliance** documentation for DOT audits

## Features

### Core Functionality

- **Driver Registration**: Onboard drivers with complete credential tracking
- **Shift Recording**: Log start/end times with automatic duration calculation
- **Rest Period Validation**: Enforce minimum off-duty time requirements
- **Hours of Service Limits**: Track daily and weekly driving hour limits
- **Fatigue Risk Scoring**: Calculate risk levels based on cumulative duty hours
- **Violation Alerts**: Flag potential HOS violations before they occur
- **Schedule Optimization**: Provide scheduling recommendations for compliance
- **Audit Trail**: Maintain immutable records for regulatory inspections

### Safety Features

- **Maximum shift limits** (typically 10-12 hours driving)
- **Minimum rest requirements** (typically 8-10 hours off-duty)
- **Weekly hour caps** (typically 60-70 hours)
- **Consecutive day monitoring** to prevent chronic fatigue
- **Break requirements** during extended shifts
- **Emergency override protocols** with documentation

## Smart Contract Architecture

### Contract: `driver-fatigue-monitor`

This contract manages the complete lifecycle of driver duty tracking from shift start through rest validation.

**Key Functions:**

- `register-driver`: Add driver to monitoring system
- `start-shift`: Begin duty period with timestamp
- `end-shift`: Complete shift and calculate duration
- `validate-rest-period`: Verify adequate off-duty time
- `check-fatigue-status`: Assess current fatigue risk level
- `record-break`: Document mid-shift rest breaks
- `generate-violation-alert`: Flag potential HOS violations
- `get-weekly-hours`: Calculate cumulative duty time

**Data Structures:**

- Driver profiles with credentials and status
- Shift records with start/end timestamps
- Rest period validation history
- Fatigue risk scores and alerts
- Violation tracking and resolution

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for deployment
- Node.js and npm (for testing)

### Setup

```bash
# Clone the repository
git clone <repository-url>
cd Transit-bus-driver-fatigue-management-program

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Register Driver

```clarity
(contract-call? .driver-fatigue-monitor register-driver
  "D12345"
  "John Smith"
  "CDL-A"
  true) ;; active status
```

### Start Shift

```clarity
(contract-call? .driver-fatigue-monitor start-shift
  "D12345")
;; Validates rest period before allowing shift start
```

### End Shift

```clarity
(contract-call? .driver-fatigue-monitor end-shift
  "D12345")
;; Calculates shift duration and updates weekly totals
```

### Check Fatigue Status

```clarity
(contract-call? .driver-fatigue-monitor check-fatigue-status
  "D12345")
;; Returns risk level: low, moderate, high, critical
```

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Standards**: DOT Hours of Service regulations compliant
- **Testing**: Vitest framework
- **Deployment**: Mainnet and Testnet configurations included

## Benefits

### For Transit Operations

- **Enhanced safety**: Reduce fatigue-related incidents
- **Regulatory compliance**: Automated HOS tracking and documentation
- **Reduced liability**: Demonstrate due diligence in driver management
- **Operational efficiency**: Optimize scheduling while maintaining compliance
- **Cost savings**: Prevent violations and associated fines

### For Drivers

- **Health protection**: Enforce adequate rest periods
- **Fair scheduling**: Prevent excessive overtime demands
- **Career protection**: Avoid violations that could impact licenses
- **Transparency**: Clear visibility into duty hours and limits

### For Passengers

- **Safety assurance**: Confidence in driver alertness
- **Reliable service**: Better schedule adherence through optimized driver management
- **Trust**: Transparent safety practices

## Configuration

Edit `Clarinet.toml` to configure:

- Network settings (Mainnet/Testnet)
- Contract deployment addresses
- Hours of Service limits customization
- Alert threshold settings
- Break requirement parameters

## Compliance

This system supports compliance with:

- **FMCSA Hours of Service Regulations** (for interstate operations)
- **State DOT Requirements** (for intrastate operations)
- **Transit Agency Policies** (customizable limits)
- **Labor Agreements** (union rest requirements)

## Testing

```bash
# Run all tests
npm test

# Run specific test suite
npm test -- driver-fatigue-monitor

# Check contract syntax
clarinet check
```

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit pull request with detailed description

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or feature requests:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [project wiki]

## Roadmap

- [ ] Integration with transit dispatch systems
- [ ] Real-time mobile driver app
- [ ] Predictive fatigue modeling using ML
- [ ] Automated schedule optimization engine
- [ ] Biometric fatigue detection integration
- [ ] Multi-agency data sharing protocols

## Acknowledgments

Built for transit agencies committed to driver safety and passenger protection through proactive fatigue management.
