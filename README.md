A blockchain-based smart contract system for managing medical equipment sharing between healthcare facilities. This decentralized registry tracks equipment loans, maintenance schedules, and returns across hospitals, ensuring transparent and accountable resource sharing.

## Overview

This smart contract enables hospitals to:
- Register and catalog medical equipment available for lending
- Request and approve equipment loans between facilities
- Track equipment location and custody throughout the lending period
- Log maintenance records and equipment condition
- Manage return processes with verification
- Monitor overdue equipment and generate alerts
- Maintain complete audit trails for compliance

## Core Features

### Equipment Management
- Register equipment with detailed specifications
- Update equipment status and availability
- Deactivate or retire equipment from circulation
- Track equipment history and usage patterns

### Lending Operations
- Create loan requests between hospitals
- Approve or reject lending requests
- Transfer equipment custody with timestamps
- Return equipment with condition reports
- Handle overdue equipment notifications

### Maintenance Tracking
- Record preventive maintenance activities
- Log repair history and servicing
- Update equipment condition ratings
- Track maintenance costs and schedules

### Access Control
- Role-based permissions for hospital administrators
- Equipment owner authorization requirements
- Borrower verification processes
- Contract administrator oversight

## Technical Details

**Language:** Clarity  
**Platform:** Stacks Blockchain  
**Development Tool:** Clarinet

## Project Structure

```
hospital-equipment-registry/
├── contracts/
│   └── equipment-registry.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
cd hospital-equipment-registry
clarinet check
```

### Testing

```bash
clarinet test
```

## Use Cases

1. **Emergency Equipment Sharing**: During surge capacity needs, hospitals can quickly locate and borrow critical equipment
2. **Cost Optimization**: Reduce equipment redundancy by sharing expensive medical devices
3. **Maintenance Coordination**: Centralized tracking prevents equipment gaps during service periods
4. **Compliance Documentation**: Immutable records for regulatory audits
5. **Resource Planning**: Historical data helps forecast equipment needs

## Data Privacy

All equipment and hospital identifiers use principal addresses. Sensitive patient information is never stored on-chain. The contract focuses solely on equipment logistics and lending metadata.

## License

MIT License
