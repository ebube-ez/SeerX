# SeerX Smart Contract

### Decentralized Prediction Market

## Overview

SeerX is a decentralized prediction market that allows users to create markets about future events, define possible outcomes, and bet on them using STX. Market creators specify event details and resolution times, while participants stake on outcomes they believe will occur. When resolved, funds are distributed proportionally among the winning participants.

---

## Features

### Market Creation

* Users can create prediction markets by defining a question, number of possible outcomes, and a resolution block height.
* Each market tracks its creator, total staked amount, and resolution status.

### Outcome Definition

* Market creators define outcomes with concise descriptions.
* Each outcome is associated with the market and can receive STX stakes from participants.

### Staking and Participation

* Participants stake STX on their chosen outcomes before the resolution block.
* Stake data is tracked per user and per outcome, allowing transparent position tracking.

### Market Resolution

* The market creator resolves the market after its resolution block by selecting the winning outcome.
* Only the creator can resolve, ensuring controlled and accountable settlement.

### Winnings Distribution

* Once resolved, users who staked on the winning outcome can claim rewards.
* Winnings are distributed proportionally based on each user's stake relative to the total stake on the winning outcome.

---

## Error Handling

The contract uses standardized error constants for all operations:

* `ERR-NOT-FOUND`: Missing market, outcome, or data.
* `ERR-UNAUTHORIZED`: Action not allowed for the caller.
* `ERR-INVALID-PARAMS`: Invalid or missing parameters.
* `ERR-MARKET-RESOLVED`: Market already resolved.
* `ERR-MARKET-EXPIRED`: Market past resolution block.
* `ERR-TOO-EARLY`: Market resolution attempted before its block.
* `ERR-NO-POSITION`: No position to claim winnings.
* `ERR-INSUFFICIENT-BALANCE`: Insufficient funds.
* `ERR-TRANSFER-FAILED`: STX transfer error.

---

## Data Structures

### Maps

* **markets**: Stores market details including creator, question, resolution info, and total stake.
* **outcomes**: Stores outcome descriptions and staked amounts.
* **user-positions**: Tracks how much each user has staked per outcome per market.

### Variables

* `market-count`: Tracks the total number of created markets.

---

## Core Functions

### Public Functions

* **`create-market`**: Creates a new prediction market.
* **`define-outcome`**: Defines possible outcomes for a market.
* **`stake-on-outcome`**: Allows users to stake STX on specific outcomes.
* **`resolve-market`**: Marks the winning outcome and finalizes the market.
* **`claim-winnings`**: Lets users claim winnings after resolution.

### Read-only Functions

* **`get-market`**: Retrieves market details.
* **`get-outcome`**: Returns information about a specific outcome.
* **`get-user-position`**: Fetches a user's staked amount on an outcome.
* **`get-market-count`**: Returns total number of markets created.
* **`is-market-active`**: Checks whether a market is still active and unresolved.

---

## Validation and Security

* Prevents unauthorized access to market or outcome management.
* Ensures no market can be resolved prematurely.
* Validates parameters for non-empty strings and valid outcome counts.
* Prevents overflow and double-claiming of winnings.
* Uses secure STX transfers with error handling.

---

## Summary

SeerX enables transparent, trustless betting on real-world or on-chain events. With its market creation, outcome definition, staking, and fair payout mechanisms, it offers a decentralized, auditable prediction system where users collectively determine the likelihood of future outcomes through economic consensus.
