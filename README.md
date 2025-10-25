# SportsBetting: Decentralized Sports Betting Platform

A decentralized sports betting platform with oracle-based match results, transparent odds, automated payouts, and secure bet management.

## Features

- **Oracle System**: Trusted oracles for match creation and result reporting
- **Match Management**: Create and manage sports matches with odds
- **Betting System**: Place bets on match outcomes with configurable limits
- **Automated Settlement**: Automatic bet settlement and payouts
- **Multiple Bet Types**: Support for home win, away win, and draw bets
- **Transparent Odds**: Clear and verifiable betting odds

## Smart Contract Functions

### Oracle Management
- `addOracle()` - Add trusted oracle (owner only)
- `removeOracle()` - Remove oracle (owner only)
- `isOracle()` - Check if address is oracle

### Match Operations
- `createMatch()` - Create new match (oracle only)
- `settleMatch()` - Settle match with results (oracle only)
- `cancelMatch()` - Cancel match and refund bets (oracle only)
- `getMatch()` - Get match details

### Betting Functions
- `placeBet()` - Place bet on match outcome
- `getBet()` - Get bet details
- `getUserBets()` - Get user's bets
- `getMatchBets()` - Get all bets for a match

### Admin Functions
- `updateHouseEdge()` - Update house edge percentage
- `updateBetLimits()` - Update min/max bet amounts
- `withdrawHouseFunds()` - Withdraw house funds

## Installation

```bash
npm install
```

## Usage

### Compile Contracts
```bash
npm run compile
```

### Run Tests
```bash
npm run test
```

### Deploy to Core Testnet
```bash
npm run deploy
```

## Network
- **Network**: Core Testnet
- **RPC URL**: https://rpc.test2.btcs.network
- **Chain ID**: 1114

## Use Cases

- **Sports Betting**: Bet on sports match outcomes
- **Decentralized Gambling**: Transparent and fair betting
- **Oracle Integration**: Reliable match result reporting
- **Automated Payouts**: Instant winnings distribution
- **Multi-Sport Support**: Support for various sports

## Security Features

- **Oracle Verification**: Only authorized oracles can create/settle matches
- **Bet Limits**: Configurable minimum and maximum bet amounts
- **Reentrancy Protection**: Protected against reentrancy attacks
- **Transparent Odds**: All odds are publicly visible

## License

MIT License
