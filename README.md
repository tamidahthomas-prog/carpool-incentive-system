
A blockchain-based reward platform that motivates commuters to share rides by distributing tokens to participants. The system tracks carpooling activities, validates ride completions, and distributes rewards automatically based on participation metrics.

## Overview

The Carpool Incentive System is a decentralized application built on the Stacks blockchain using Clarity smart contracts. It enables users to earn tokens by participating in carpools, either as drivers or passengers, while promoting sustainable transportation and reducing carbon emissions.

## Core Features

- **User Registration**: Commuters can register as drivers or passengers in the system
- **Ride Creation**: Drivers can create carpool rides with specific details (origin, destination, seats, time)
- **Ride Participation**: Passengers can join available carpool rides
- **Ride Completion**: Drivers mark rides as completed to trigger reward distribution
- **Token Rewards**: Automatic distribution of tokens to participants based on ride completion
- **Reputation System**: Track user participation and reliability through completed rides
- **Ride History**: Comprehensive logging of all carpool activities
- **Admin Controls**: System administrators can adjust reward rates and manage the platform

## Token Economics

- Drivers receive base rewards for completing rides
- Passengers receive tokens for participating in carpools
- Bonus multipliers for frequent participants
- Adjustable reward rates based on system needs

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone [repository-url]
cd carpool-incentive-system
clarinet check
```

### Testing

Run contract checks:
```bash
clarinet check
```

## Contract Structure

The main contract handles:
- User registration and profile management
- Ride lifecycle (creation, joining, completion)
- Token distribution and reward calculation
- Administrative functions

## Usage

### For Drivers

1. Register as a user
2. Create a carpool ride with details
3. Wait for passengers to join
4. Complete the ride to distribute rewards

### For Passengers

1. Register as a user
2. Browse available rides
3. Join a carpool ride
4. Receive rewards upon ride completion

## Security Considerations

- Principal-based authentication
- Role-based access controls
- Validation of ride status transitions
- Prevention of duplicate participation

## Future Enhancements

- Multi-signature ride verification
- Geographic validation integration
- Dynamic pricing based on demand
- Carbon offset tracking
- Integration with mapping services

## License

MIT License

## Contributing

Contributions are welcome. Please submit pull requests or open issues for improvements.
