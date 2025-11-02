
A transparent donation tracking system built on the Stacks blockchain using Clarity smart contracts. GiveProof enables donors to monitor how charitable organizations utilize their contributions, creating an immutable record of fund allocation and usage.

## Overview

GiveProof solves the trust problem in charitable giving by providing complete transparency into donation flows. Charities register campaigns, receive donations, and log how funds are spent. Every transaction is recorded on-chain, allowing donors to verify their contributions reached intended beneficiaries.

## Core Features

- **Campaign Management**: Charities create fundraising campaigns with goals, descriptions, and deadlines
- **Transparent Donations**: All donations are recorded with donor information and timestamps
- **Fund Disbursement Tracking**: Charities log every expenditure with descriptions and recipient details
- **Verification System**: Donors can query donation status and see complete fund usage history
- **Campaign Statistics**: Real-time tracking of funds raised, spent, and remaining
- **Multi-Campaign Support**: Charities can run multiple campaigns simultaneously
- **Donor History**: Complete donation history for each contributor
- **Campaign Status**: Active/completed/expired campaign lifecycle management

## Smart Contract Functions

### Campaign Creation
- `create-campaign`: Establish new fundraising campaigns with goals and details
- `get-campaign`: Retrieve campaign information by ID
- `list-campaigns-by-charity`: View all campaigns for a specific charity

### Donation Processing
- `make-donation`: Contribute funds to active campaigns
- `get-donation`: View specific donation details
- `get-donor-donations`: Track all donations from a specific donor
- `get-campaign-donations`: See all donations to a campaign

### Fund Management
- `disburse-funds`: Record fund expenditures with descriptions
- `get-disbursement`: View specific disbursement details
- `get-campaign-disbursements`: Track all spending for a campaign
- `get-total-disbursed`: Calculate total funds spent by a campaign

### Analytics & Verification
- `get-campaign-stats`: View raised, spent, and remaining funds
- `verify-donation-usage`: Check if donation funds were properly allocated
- `is-campaign-goal-met`: Determine if fundraising goal was achieved
- `get-campaign-status`: Check if campaign is active, completed, or expired

## Project Structure

```
give-proof/
├── contracts/
│   └── donation-tracker.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── commit-message.txt
│   ├── pr-title.txt
│   └── pr-description.md
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd give-proof
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Usage Example

1. **Charity creates campaign**:
   ```clarity
   (create-campaign u100000000 "Clean Water Initiative" "Provide clean water to 1000 families" u525600)
   ```

2. **Donor contributes**:
   ```clarity
   (make-donation u1 u1000000 "Happy to support")
   ```

3. **Charity disburses funds**:
   ```clarity
   (disburse-funds u1 u500000 "Purchased water filtration systems" "Village Community")
   ```

4. **Anyone verifies usage**:
   ```clarity
   (get-campaign-stats u1)
   (get-campaign-disbursements u1)
   ```

## Data Structures

- **Campaigns**: ID, charity, goal, raised amount, description, deadline, status
- **Donations**: ID, campaign, donor, amount, timestamp, message
- **Disbursements**: ID, campaign, amount, description, recipient, timestamp

## Security Features

- Campaign creators are recorded and verified
- Only campaign owners can disburse funds
- Cannot disburse more than available balance
- Cannot donate to expired or completed campaigns
- All transactions are immutable and publicly verifiable

## License

MIT

## Contributing

This project follows standard Clarity development practices. All contributions must pass `clarinet check` validation.
