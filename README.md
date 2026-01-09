A decentralized platform for managing verified emergency alerts during disasters and health crises. This system allows authorized organizations to broadcast critical alerts while maintaining immutable records on the blockchain.

## Overview

The Emergency Alert System provides a transparent and tamper-proof mechanism for disseminating critical information during emergencies. It supports multiple alert categories including natural disasters, health emergencies, security threats, and infrastructure failures.

## Key Features

- **Authority Management**: Register and revoke authorized alert broadcasters
- **Multi-Category Alerts**: Support for disasters, health crises, security threats, and infrastructure issues
- **Severity Classification**: Five-level severity system (Info, Low, Medium, High, Critical)
- **Geographic Tracking**: Location-based alert distribution
- **Alert Lifecycle**: Create, update, resolve, and cancel alerts
- **Verification System**: Community-driven alert verification with upvote/downvote mechanism
- **Activity History**: Complete audit trail of all alerts and authority actions
- **Alert Search**: Query alerts by category, severity, status, and location

## Alert Severity Levels

- **Info (u1)**: General information, no immediate action required
- **Low (u2)**: Minor concern, stay informed
- **Medium (u3)**: Moderate threat, prepare for action
- **High (u4)**: Serious threat, take precautionary measures
- **Critical (u5)**: Immediate danger, take action now

## Alert Categories

1. Natural Disaster
2. Health Emergency
3. Security Threat
4. Infrastructure Failure

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd emergency-alert-system
clarinet check
```

### Running Tests

```bash
npm test
```

## Smart Contract Functions

### Authority Management
- `register-authority`: Add new alert broadcaster
- `revoke-authority`: Remove broadcaster permissions
- `check-authority`: Verify broadcaster status

### Alert Operations
- `broadcast-alert`: Create new emergency alert
- `update-alert-details`: Modify existing alert information
- `resolve-alert`: Mark alert as resolved
- `cancel-alert`: Revoke an alert
- `verify-alert`: Vote on alert authenticity

### Query Functions
- `get-alert`: Retrieve specific alert details
- `get-alerts-by-category`: Filter alerts by type
- `get-alerts-by-severity`: Filter by urgency level
- `get-active-alerts`: View all unresolved alerts
- `get-authority-stats`: View broadcaster performance metrics

## Security Considerations

- Only contract owner can manage authorities
- Only authorized broadcasters can create alerts
- Authorities cannot verify their own alerts
- Immutable record of all emergency communications

## License

MIT

## Contributing

Contributions are welcome. Please ensure all contracts pass `clarinet check` before submitting.
