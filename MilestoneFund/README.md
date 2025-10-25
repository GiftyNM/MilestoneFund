# MilestoneFund

A decentralized progressive crowdfunding platform built on Stacks blockchain, enabling transparent milestone-based funding with quadratic matching secured by Bitcoin's proof-of-work.

## Overview

MilestoneFund revolutionizes crowdfunding by implementing milestone-based funding with quadratic matching mechanisms. Projects can launch initiatives with multiple milestones, allowing backers to support specific project phases while benefiting from community matching pools that reward broad participation.

## Features

- **Funding Initiatives**: Create time-bound crowdfunding campaigns
- **Milestone System**: Break projects into fundable milestones
- **Matching Pools**: Accumulate matching funds for quadratic distribution
- **Progressive Funding**: Release funds as milestones are achieved
- **Quadratic Matching**: Fair distribution favoring community support
- **Transparent Tracking**: On-chain verification of all pledges and disbursements

## How It Works

MilestoneFund uses progressive funding with quadratic matching:
- Creators launch initiatives and define milestones
- Community members pledge backing to specific milestones
- Matching pool provides bonus funding using quadratic formula
- Final disbursement = Direct pledges + Matching bonus
- Formula uses `sqrt(backer_count)` to reward broad support
- Prevents single large backers from dominating funding

## Smart Contract Functions

### Public Functions

#### `launch-initiative`
Create a new crowdfunding initiative.

```clarity
(launch-initiative 
    (project-name (string-ascii 50))
    (project-info (string-ascii 500))
    (duration-blocks uint))
```

**Parameters:**
- `project-name`: Initiative title/identifier
- `project-info`: Detailed project description
- `duration-blocks`: Campaign length in Stacks blocks

**Returns:** Initiative ID (uint)

#### `add-to-target`
Contribute STX to the matching pool.

```clarity
(add-to-target (initiative-id uint) (amount uint))
```

**Parameters:**
- `initiative-id`: Target funding initiative
- `amount`: STX amount to contribute (in micro-STX)

#### `register-milestone`
Create a milestone within an initiative.

```clarity
(register-milestone
    (initiative-id uint)
    (project-name (string-ascii 50))
    (project-info (string-ascii 500)))
```

**Parameters:**
- `initiative-id`: Parent initiative
- `project-name`: Milestone title
- `project-info`: Milestone description and deliverables

**Returns:** Milestone ID (uint)

#### `pledge-backing`
Back a specific milestone with STX.

```clarity
(pledge-backing (initiative-id uint) (milestone-id uint) (amount uint))
```

**Parameters:**
- `initiative-id`: Initiative containing the milestone
- `milestone-id`: Milestone to support
- `amount`: STX pledge amount

**Access:** One pledge per backer per milestone

#### `close-initiative`
Finalize initiative and enable fund disbursement.

```clarity
(close-initiative (initiative-id uint))
```

**Access:** Initiative creator only

#### `disburse-funds`
Claim milestone funding after initiative closes.

```clarity
(disburse-funds (initiative-id uint) (milestone-id uint))
```

**Access:** Milestone recipient only

#### `set-platform-fee`
Adjust platform fee percentage (admin only).

```clarity
(set-platform-fee (new-fee uint))
```

**Access:** Contract owner only

### Read-Only Functions

#### `get-funding-initiative`
Retrieve complete initiative information.

```clarity
(get-funding-initiative (initiative-id uint))
```

#### `get-milestone`
Get detailed milestone data.

```clarity
(get-milestone (initiative-id uint) (milestone-id uint))
```

#### `get-pledge-record`
Check specific pledge details.

```clarity
(get-pledge-record (initiative-id uint) (milestone-id uint) (backer principal))
```

#### `get-initiative-counter`
Get total number of initiatives created.

```clarity
(get-initiative-counter)
```

#### `get-milestone-count`
Get number of milestones in an initiative.

```clarity
(get-milestone-count (initiative-id uint))
```

#### `calculate-matching-bonus`
Calculate matching pool bonus for a milestone.

```clarity
(calculate-matching-bonus (initiative-id uint) (milestone-id uint))
```

## Use Cases

- **Software Development**: Fund features progressively
- **Creative Projects**: Support artistic endeavors by phase
- **Research Initiatives**: Back scientific studies incrementally
- **Community Projects**: Fund local improvements in stages
- **Product Development**: Support hardware/software prototypes
- **Educational Programs**: Fund curriculum development milestones

## Quadratic Matching Formula

MilestoneFund uses quadratic funding to amplify community preferences:

```
Matching Bonus = sqrt(backer_count) × base_amount
Total Disbursement = Direct Pledges + Matching Bonus
```

This formula:
- Rewards milestones with broad community support
- Reduces impact of whale backers
- Creates more democratic funding distribution
- Encourages grassroots participation

## Error Codes

- `u100`: Owner-only operation
- `u101`: Initiative or milestone not found
- `u102`: Already exists
- `u103`: Invalid amount
- `u104`: Initiative not active
- `u105`: Initiative has closed
- `u106`: Already backed
- `u107`: Unauthorized action

## Getting Started

### Prerequisites

- Stacks blockchain access
- Clarity development environment
- Stacks wallet with STX for participation

### Deployment

```bash
clarinet contract deploy milestone-fund
```

### Example Workflow

```clarity
;; 1. Launch funding initiative
(contract-call? .milestone-fund launch-initiative 
    "DeFi Protocol v2" 
    "Next generation decentralized exchange with advanced features" 
    u2880) ;; ~20 days

;; 2. Add to matching pool
(contract-call? .milestone-fund add-to-target u1 u100000000000) ;; 100,000 STX

;; 3. Register milestone
(contract-call? .milestone-fund register-milestone 
    u1 
    "Core Smart Contracts" 
    "Develop and audit core protocol smart contracts")

;; 4. Pledge backing
(contract-call? .milestone-fund pledge-backing u1 u1 u15000000) ;; 15 STX

;; 5. Close after deadline
(contract-call? .milestone-fund close-initiative u1)

;; 6. Disburse milestone funds
(contract-call? .milestone-fund disburse-funds u1 u1)
```

## Security Considerations

- All pledges are permanently recorded on blockchain
- One pledge per wallet per milestone prevents double-backing
- Quadratic formula reduces whale influence
- Creators can only close after deadline block
- Only recipients can disburse milestone funds
- Matching pool secured in contract until closure

## Architecture

MilestoneFund uses efficient data structures:
- **funding-initiatives**: Campaign metadata and state
- **milestones**: Milestone details and pledge tallies
- **pledge-records**: Individual pledge history
- **milestone-counter**: Efficient milestone tracking

## Progressive Funding Benefits

- **Risk Reduction**: Funds released incrementally as work progresses
- **Accountability**: Milestones provide clear deliverable checkpoints
- **Flexibility**: Backers can support specific project phases
- **Transparency**: On-chain verification of progress and fund usage
- **Community Input**: Backing patterns guide project development

## Best Practices

- **Clear Milestones**: Define specific, achievable deliverables
- **Realistic Timeline**: Allow sufficient time for completion
- **Regular Updates**: Communicate progress to backers
- **Matching Pool**: Size pool appropriately for expected backing
- **Milestone Granularity**: Balance detail with manageability

## Platform Economics

MilestoneFund charges a small platform fee (default 2%):
- Funds platform maintenance and development
- Adjustable by contract owner
- Maximum 10% to protect users
- Fee deducted during fund disbursement
