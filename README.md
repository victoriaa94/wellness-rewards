# HealthChain - Decentralized Wellness Rewards Protocol

A blockchain-based wellness incentive system built on the Stacks blockchain that rewards users for maintaining healthy, consistent activity through tokenized incentives.

## Overview

HealthChain gamifies wellness by allowing users to log health activities, earn Vitality Tokens, and redeem rewards based on their consistency and engagement. The protocol uses STX staking and fungible token rewards to create a sustainable wellness economy.

## Key Features

- **Activity Logging**: Stake STX to log wellness activities and earn Vitality Tokens
- **Consistency Rewards**: Bonus rewards for maintaining activity streaks
- **Milestone Bonuses**: One-time wellness bonus for reaching vitality thresholds
- **Token Economy**: Transfer, burn, and redeem Vitality Tokens for STX rewards
- **Leaderboard System**: Track your wellness level from Beginner to Elite
- **Operator Controls**: Network management and configuration capabilities

## Token Economics

- **Vitality Token**: Fungible token earned through activity logging
- **Minimum Stake**: 350,000 micro-STX (0.35 STX) per activity (configurable)
- **Wellness Milestone**: 6x minimum stake required for bonus redemption
- **Vitality Boost**: Bonus divided by 18 for redemption calculations
- **Streak Bonus**: 50,000 tokens per consistency point
- **Daily Burn Rate**: 1.2x return on burned tokens (20% premium)

## Smart Contract Functions

### Public Functions

#### `log-activity`
```clarity
(log-activity (stake uint) (category (optional (string-ascii 64))))
```
Log a wellness activity by staking STX. Mints equivalent Vitality Tokens.

**Parameters:**
- `stake`: Amount of micro-STX to stake (minimum 350,000)
- `category`: Optional activity category (e.g., "running", "yoga", "meditation")

**Returns:** `(ok true)` on success

---

#### `redeem-wellness-bonus`
```clarity
(redeem-wellness-bonus)
```
One-time redemption of wellness bonus for reaching the milestone threshold.

**Requirements:**
- Vitality score ≥ 6x minimum stake
- Bonus not previously claimed

**Returns:** `(ok true)` and mints bonus tokens

---

#### `claim-streak-bonus`
```clarity
(claim-streak-bonus)
```
Claim bonus rewards for maintaining consistent activity (≥4 consecutive activities).

**Requirements:**
- Consistency score ≥ 4
- At least one activity logged

**Returns:** `(ok bonus-amount)` and resets consistency counter

---

#### `transfer-vitality`
```clarity
(transfer-vitality (amount uint) (recipient principal))
```
Transfer Vitality Tokens to another user.

**Parameters:**
- `amount`: Number of tokens to transfer
- `recipient`: Recipient's principal address

**Returns:** `(ok true)` on success

---

#### `burn-for-daily-reward`
```clarity
(burn-for-daily-reward (token-amount uint))
```
Burn Vitality Tokens to receive STX rewards (120% return rate).

**Parameters:**
- `token-amount`: Amount of tokens to burn

**Requirements:**
- At least 144 blocks (~24 hours) since last claim

**Returns:** `(ok reward-amount)` in micro-STX

---

### Read-Only Functions

#### `get-participant-data`
```clarity
(get-participant-data (user principal))
```
Retrieve complete wellness data for a user.

**Returns:**
```clarity
{
  vitality-score: uint,
  activities-logged: uint,
  last-checkin: uint,
  wellness-reward-taken: bool,
  consistency-score: uint
}
```

---

#### `get-user-rank`
```clarity
(get-user-rank (user principal))
```
Get user's wellness level and statistics.

**Returns:**
```clarity
{
  vitality-score: uint,
  activities-logged: uint,
  consistency-score: uint,
  wellness-level: string  // "Beginner" | "Intermediate" | "Advanced" | "Elite"
}
```

**Wellness Levels:**
- **Beginner**: < 5x minimum stake
- **Intermediate**: 5-10x minimum stake
- **Advanced**: 10-20x minimum stake
- **Elite**: ≥ 20x minimum stake

---

#### `network-health-stats`
```clarity
(network-health-stats)
```
Get overall protocol statistics.

**Returns:**
```clarity
{
  total-value: uint,
  participants: uint,
  min-stake: uint,
  online: bool,
  activities: uint
}
```

---

#### `get-vitality-balance`
```clarity
(get-vitality-balance (user principal))
```
Check Vitality Token balance for a user.

---

#### `get-daily-claim-info`
```clarity
(get-daily-claim-info (user principal))
```
View daily reward claim history.

**Returns:**
```clarity
{
  last-claim-block: uint,
  total-claimed: uint
}
```

---

### Operator Functions (Admin Only)

#### `modify-min-stake`
Adjust the minimum STX stake required per activity.

#### `toggle-network`
Enable or disable the protocol (emergency pause).

#### `extract-funds`
Withdraw protocol fees (operator only).

---

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `wellness-milestone` | 6 | Multiplier for bonus eligibility |
| `vitality-boost` | 18 | Divisor for bonus calculation |
| `weekly-window` | 1008 | Blocks for streak tracking (~1 week) |
| `streak-bonus-threshold` | 4 | Minimum streak for bonus |
| `min-activity-stake` | 350,000 | Default minimum stake (micro-STX) |

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| u500 | ERR-NOT-OPERATOR | Caller is not the network operator |
| u501 | ERR-ACTIVITY-MINIMAL | Stake below minimum requirement |
| u502 | ERR-INVALID-PARTICIPANT | Invalid participant address |
| u503 | ERR-WELLNESS-GRANTED | Bonus already claimed |
| u504 | ERR-NETWORK-OFFLINE | Protocol is paused |
| u505 | ERR-OPERATION-FAILED | General operation failure |
| u506 | ERR-INSUFFICIENT-ACTIVITY | Not enough activity/score |
| u507 | ERR-PARTICIPANT-MISSING | User not found |
| u508 | ERR-ZERO-ACTIVITY | Zero amount not allowed |
| u509 | ERR-ALREADY-CLAIMED | Daily reward already claimed |
| u510 | ERR-NO-TOKENS | Insufficient token balance |
| u511 | ERR-INVALID-AMOUNT | Invalid amount specified |

## Usage Example

```clarity
;; Log a running activity with 0.5 STX stake
(contract-call? .healthchain log-activity u500000 (some "running"))

;; Check your stats
(contract-call? .healthchain get-participant-data tx-sender)

;; After 4+ consistent activities, claim streak bonus
(contract-call? .healthchain claim-streak-bonus)

;; Transfer tokens to a friend
(contract-call? .healthchain transfer-vitality u100000 'SP2ABC...)

;; Burn tokens for STX rewards (after 24 hours)
(contract-call? .healthchain burn-for-daily-reward u100000)

;; Check your wellness level
(contract-call? .healthchain get-user-rank tx-sender)
```

## Security Considerations

- All user funds are held in the contract and can only be withdrawn by the operator or through redemption mechanisms
- The `network-online` flag provides an emergency pause mechanism
- Token transfers and burns are protected by standard Clarity safety checks
- Daily claim cooldown prevents reward farming

## Development

### Prerequisites
- Clarinet
- Stacks blockchain node (testnet/mainnet)

### Testing
```bash
clarinet test
clarinet check
```

### Deployment
```bash
clarinet deploy --testnet
```

## Roadmap

- [ ] NFT wellness certificates for milestones
- [ ] Multi-signature operator controls
- [ ] Community governance for parameter changes
- [ ] Integration with wearable device APIs
- [ ] Social challenges and group activities
- [ ] Wellness coach marketplace

## License

MIT License - Feel free to fork and customize for your wellness community!

## Contributing

Pull requests welcome! Please ensure:
- Code follows Clarity best practices
- All functions include proper error handling
- Changes include test coverage
- Documentation is updated
