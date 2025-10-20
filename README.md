# LuckyDraw

A decentralized daily prize draw protocol built on the Stacks blockchain with participation mining and loyalty rewards. LuckyDraw enables users to participate in fair, transparent draws while earning rewards for consistent participation.

## Description

LuckyDraw is a Clarity smart contract that implements a provably fair lottery system where users can enter daily draws by paying a small entry fee. The contract features an innovative participation mining mechanism that rewards users immediately upon entry, and a loyalty bonus system that incentivizes consistent participation. Winners are selected using Stacks blockchain's VRF (Verifiable Random Function) for transparent and verifiable randomness.

## Features

### Core Functionality
- **Daily Prize Draws**: Automated draw system with configurable duration (default 144 blocks ~24 hours)
- **Transparent Winner Selection**: Uses Stacks VRF for provably fair, verifiable random winner selection
- **Automatic Prize Pool Management**: Entry fees accumulate into prize pools that are automatically distributed to winners

### Participation Mining
- **Immediate Rewards**: Participants receive 0.05 STX instantly upon entering a draw
- **Loyalty Bonuses**: Users with a participation streak of 5+ draws receive a 5% bonus on participation rewards
- **Streak Tracking**: Maintains continuous participation streaks for loyalty program

### User Statistics
- **Comprehensive Tracking**: Records total participations, wins, current streak, and total rewards earned
- **Historical Data**: Access to past draw results and participant information
- **Performance Metrics**: View individual user performance and rewards over time

### Security Features
- **Owner-Only Administration**: Critical functions restricted to contract owner
- **Single Entry Per Draw**: Prevents duplicate participation in the same draw
- **Emergency Controls**: Deactivation function for emergency situations
- **Secure Fund Transfers**: Built-in validation and error handling for all STX transfers

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0

### Economic Parameters
- **Entry Fee**: 0.1 STX (100,000 microSTX)
- **Participation Reward**: 0.05 STX (50,000 microSTX)
- **Loyalty Threshold**: 5 consecutive participations
- **Loyalty Bonus**: 5% additional reward (0.0025 STX)
- **Default Draw Duration**: 144 blocks (approximately 24 hours)

### Contract Components

#### Data Variables
- `current-draw-id`: Tracks the active draw identifier
- `total-participants`: Global participant counter
- `prize-pool`: Current accumulated prize pool balance

#### Data Maps
- `draws`: Stores draw information including start/end blocks, prize amounts, winners, and status
- `draw-participants`: Records participant entries with block height and loyalty data
- `user-stats`: Maintains comprehensive user statistics and rewards
- `draw-participant-list`: Indexed list of participants for winner selection

#### Error Codes
- `ERR-NOT-AUTHORIZED (u100)`: Caller is not authorized for this action
- `ERR-ALREADY-PARTICIPATED (u101)`: User has already entered this draw
- `ERR-DRAW-NOT-ACTIVE (u102)`: Draw is not currently active
- `ERR-NO-PARTICIPANTS (u103)`: Draw has no participants
- `ERR-DRAW-NOT-ENDED (u104)`: Draw period has not concluded
- `ERR-INVALID-AMOUNT (u105)`: Invalid amount specified
- `ERR-INSUFFICIENT-BALANCE (u106)`: Insufficient balance for operation
- `ERR-TRANSFER-FAILED (u107)`: STX transfer failed

## Installation

### Prerequisites
- Node.js (v16 or higher)
- Clarinet CLI
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LuckyDraw
```

2. Navigate to the contract directory:
```bash
cd LuckyDraw_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

6. Watch mode for development:
```bash
npm run test:watch
```

## Usage Examples

### For Participants

#### Check Current Draw Information
```clarity
(contract-call? .LuckyDraw get-current-draw)
```

Returns the current active draw details including start/end blocks, total entries, and prize amount.

#### Participate in Current Draw
```clarity
(contract-call? .LuckyDraw participate)
```

Enters the caller into the current draw. Requires 0.1 STX entry fee and immediately rewards participation mining tokens.

#### Check Your Statistics
```clarity
(contract-call? .LuckyDraw get-user-stats tx-sender)
```

Retrieves your participation history, total wins, current streak, and total rewards earned.

#### Calculate Your Potential Reward
```clarity
(contract-call? .LuckyDraw calculate-reward tx-sender)
```

Shows the participation reward amount you'll receive (includes loyalty bonus if applicable).

#### Check Participation Status
```clarity
(contract-call? .LuckyDraw has-participated u1 tx-sender)
```

Verifies if you've already participated in a specific draw (replace `u1` with draw ID).

### For Contract Owner

#### Start a New Draw
```clarity
(contract-call? .LuckyDraw start-new-draw u144)
```

Initiates a new draw with specified duration in blocks (u144 = ~24 hours).

#### Finalize a Draw
```clarity
(contract-call? .LuckyDraw finalize-draw u1)
```

Concludes the draw, selects a winner using VRF, and distributes the prize (replace `u1` with draw ID).

#### Emergency Deactivation
```clarity
(contract-call? .LuckyDraw deactivate-draw u1)
```

Deactivates a specific draw in emergency situations (replace `u1` with draw ID).

#### View Prize Pool
```clarity
(contract-call? .LuckyDraw get-prize-pool)
```

Returns the current total prize pool balance.

## Contract Functions Documentation

### Read-Only Functions

#### `get-current-draw`
Returns information about the currently active draw.
- **Parameters**: None
- **Returns**: Optional draw object with start-block, end-block, total-entries, prize-amount, winner, is-active, is-finalized

#### `get-draw (draw-id uint)`
Retrieves information for a specific draw by ID.
- **Parameters**: `draw-id` - The draw identifier
- **Returns**: Optional draw object

#### `get-participation (draw-id uint) (participant principal)`
Gets participation details for a specific user in a specific draw.
- **Parameters**:
  - `draw-id` - The draw identifier
  - `participant` - The user's principal address
- **Returns**: Optional participation object with entry-block, participation-count, loyalty-streak

#### `get-user-stats (user principal)`
Retrieves comprehensive statistics for a user.
- **Parameters**: `user` - The user's principal address
- **Returns**: Object containing total-participations, total-wins, current-streak, total-rewards-earned

#### `get-current-draw-id`
Returns the current active draw identifier.
- **Parameters**: None
- **Returns**: Response with current draw ID (uint)

#### `get-prize-pool`
Returns the current total prize pool balance.
- **Parameters**: None
- **Returns**: Response with prize pool amount in microSTX

#### `has-participated (draw-id uint) (participant principal)`
Checks if a user has participated in a specific draw.
- **Parameters**:
  - `draw-id` - The draw identifier
  - `participant` - The user's principal address
- **Returns**: Boolean

#### `calculate-reward (user principal)`
Calculates the participation reward for a user including loyalty bonuses.
- **Parameters**: `user` - The user's principal address
- **Returns**: Reward amount in microSTX

### Public Functions

#### `start-new-draw (duration-blocks uint)`
Initializes a new draw with specified duration.
- **Access**: Contract owner only
- **Parameters**: `duration-blocks` - Number of blocks the draw will remain active
- **Returns**: Response with new draw ID
- **Errors**: ERR-NOT-AUTHORIZED

#### `participate`
Enters the caller into the current active draw.
- **Access**: Any user
- **Parameters**: None
- **Side Effects**:
  - Transfers 0.1 STX entry fee from caller to contract
  - Transfers participation reward from contract to caller
  - Updates user statistics and draw participant list
- **Returns**: Response with draw-id and reward amount
- **Errors**: ERR-DRAW-NOT-ACTIVE, ERR-ALREADY-PARTICIPATED, ERR-TRANSFER-FAILED

#### `finalize-draw (draw-id uint)`
Finalizes a draw, selects winner, and distributes prize.
- **Access**: Contract owner only
- **Parameters**: `draw-id` - The draw to finalize
- **Side Effects**:
  - Selects random winner using VRF
  - Transfers prize pool to winner
  - Updates draw status to finalized
  - Increments current-draw-id
- **Returns**: Response with winner principal and prize amount
- **Errors**: ERR-NOT-AUTHORIZED, ERR-DRAW-NOT-ACTIVE, ERR-DRAW-NOT-ENDED, ERR-NO-PARTICIPANTS

#### `deactivate-draw (draw-id uint)`
Emergency function to deactivate a specific draw.
- **Access**: Contract owner only
- **Parameters**: `draw-id` - The draw to deactivate
- **Returns**: Response with boolean success
- **Errors**: ERR-NOT-AUTHORIZED, ERR-DRAW-NOT-ACTIVE

## Deployment Guide

### Using Clarinet

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[contracts.LuckyDraw]
path = "contracts/LuckyDraw.clar"
```

2. Check the contract for errors:
```bash
clarinet check
```

3. Test in Clarinet console:
```bash
clarinet console
```

4. Deploy to testnet:
```bash
clarinet deploy --testnet
```

5. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

### Post-Deployment Steps

1. **Fund the Contract**: Transfer STX to the contract address to fund participation rewards.
   - Minimum recommended: Enough to cover expected participants × 0.05 STX

2. **Verify Initial Draw**: The contract automatically initializes draw ID 1 on deployment with a 144-block duration.

3. **Monitor and Manage**:
   - Monitor draw end blocks
   - Finalize draws after end-block is reached
   - Start new draws as needed
   - Ensure contract maintains adequate balance for rewards

### Recommended Operational Schedule

```
Block N: Draw ends
Block N+1 to N+10: Finalize draw (call finalize-draw)
Block N+11 to N+20: Start new draw (call start-new-draw)
```

## Security Notes

### Smart Contract Security

1. **Owner Privileges**: The contract owner has significant control over draw management. Ensure the owner address is secured with a hardware wallet or multi-signature setup.

2. **Randomness**: Winner selection uses Stacks VRF (Verifiable Random Function), which provides cryptographically verifiable randomness. The VRF seed cannot be manipulated by miners or participants.

3. **Single Participation**: Each address can only participate once per draw, preventing spam and ensuring fairness.

4. **No Refunds**: Entry fees are non-refundable once a participation is recorded. Users should verify draw status before participating.

5. **Contract Funding**: The contract must maintain sufficient STX balance to pay participation rewards. Monitor contract balance regularly.

### Best Practices

1. **For Participants**:
   - Verify draw is active before participating
   - Check your participation status to avoid errors
   - Understand that entry fees are non-refundable
   - Monitor your streak to maximize loyalty bonuses

2. **For Contract Operators**:
   - Maintain adequate contract balance for rewards
   - Finalize draws promptly after end-block
   - Keep regular backups of draw data and participant lists
   - Monitor for unusual activity or patterns
   - Test all operations on testnet before mainnet deployment

3. **For Developers**:
   - Review all code changes through comprehensive testing
   - Use test coverage tools to ensure full test coverage
   - Follow Clarity best practices for security
   - Audit contract changes before deployment

### Known Limitations

1. **Block Time Variance**: Draw durations are based on block counts, which may vary slightly in real time.

2. **Gas Costs**: Large numbers of participants may increase gas costs for finalization. Monitor and adjust as needed.

3. **Streak Reset**: There is no automatic streak reset mechanism. Streaks continue until manually reset or broken by non-participation.

4. **VRF Seed Size**: The contract uses the first 16 bytes of the 32-byte VRF seed for compatibility with `buff-to-uint-be`. This provides sufficient randomness for winner selection.

### Audit Status

This contract has not undergone a formal security audit. Users should exercise caution and only participate with amounts they can afford to lose. Consider obtaining a professional audit before using in production with significant value.

## License

ISC

## Support

For issues, questions, or contributions, please refer to the project's issue tracker or contact the development team.

---

Built with Clarity on Stacks blockchain.
