# 🌱 FloraVault

**Botanical NFT seed system on Stacks blockchain**

## Overview

FloraVault is a garden-themed NFT contract for growing and trading digital flora seeds with unique botanical properties.

## Features

### 🌿 Core
- **Gardener Growing**: Admin creates seeds
- **Public Growing**: Growers plant their own
- **Batch Growing**: Up to 10 seeds at once

### 🌺 Seed Data
- **Genus**: Species classification
- **Zone**: Growing region
- **Climate**: Environment type
- **Attrs**: Unique traits

### 🛡️ Protection
- **Root**: Block transfers
- **Tenders**: Delegate care
- **Plant Rights**: Transfer permissions

### 💰 Market
- Custom pricing
- 5% yield fee (max 20%)
- Auto payments
- Quick list/unlist

## Functions

### User
```clarity
(public-grow-seed genus zone climate attrs)
(plant-seed seed-id sender recipient)
(list-seed seed-id price)
(buy-seed seed-id)
(activate-root seed-id)
(compost-seed seed-id)
```

### Admin
```clarity
(grow-seed recipient genus zone climate attrs)
(batch-grow recipient count base-genus zone climate)
(add-vault-grower user)
(set-soil-cost new-cost)
(set-yield-rate new-rate)
(close-vault / open-vault)
```

### Read
```clarity
(get-seed-vault seed-id)
(seed-balance-of owner)
(total-seeds-grown)
(get-seed-offer seed-id)
```

## Errors

| Code | Description |
|------|-------------|
| u100 | Gardener only |
| u101 | Not owner |
| u102 | Not grown |
| u103 | Vault sealed |
| u104 | Plot full |
| u105 | Grow limit |
| u106 | Vault dormant |
| u107 | Invalid yield |
| u108 | Seed exists |
| u109 | No soil |
| u110 | Root locked |

## Config

- **Plot**: 10,000 seeds
- **Yield**: 5% (0-20%)
- **Cost**: Free
- **Status**: Active

## Deploy

```bash
clarinet deploy --mainnet
clarinet test
```

---

**FloraVault**: Grow digital, harvest value. 🌱🌸