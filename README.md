# Agricultural Commodity Trading Smart Contract

A robust Clarity smart contract for decentralized trading of agricultural commodities on the Stacks blockchain. This contract enables farmers to list their produce, buyers to purchase securely through escrow, and includes quality assurance mechanisms.

## 🌟 Features

### Core Functionality
- **Commodity Listing**: Farmers can list agricultural products with detailed specifications
- **Secure Trading**: Built-in escrow system protects both buyers and sellers
- **Quality Assurance**: Quality scoring and certification system
- **Seller Reputation**: Rating system to build trust in the marketplace
- **Time-Based Expiry**: Automatic expiration for perishable goods

### Security Features
- Overflow protection on all arithmetic operations
- Comprehensive input validation
- Authorization checks on sensitive operations
- Secure fund management with deposit/withdrawal system
- Protection against double-spending and unauthorized releases

## 📋 Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `platform-fee-percent` | 2% | Default platform fee (max 10%) |
| `min-quality-score` | 50 | Minimum quality score (0-100 scale) |
| `max-days-valid` | 365 | Maximum listing duration |
| `max-quantity` | 1,000,000,000 | Maximum commodity quantity |
| `max-price` | 1,000,000,000,000 | Maximum price per unit |

## 🚀 Getting Started

### For Sellers (Farmers)

1. **Deposit Funds** (optional for gas fees)
```clarity
(contract-call? .agri-trading deposit u1000000)
```

2. **List Your Commodity**
```clarity
(contract-call? .agri-trading list-commodity
    "Organic Wheat"           ;; name
    u5000                     ;; quantity (kg)
    u100                      ;; price per unit (micro-STX)
    u85                       ;; quality score (50-100)
    "Iowa, USA"               ;; location
    u1000                     ;; harvest date (block height)
    u30                       ;; days valid
)
```

3. **Wait for Orders** - Buyers will create orders for your commodity

4. **Receive Payment** - Payment automatically released when buyer confirms delivery

### For Buyers

1. **Deposit Funds**
```clarity
(contract-call? .agri-trading deposit u500000)
```

2. **Browse Commodities** - Check available listings
```clarity
(contract-call? .agri-trading get-commodity u1)
```

3. **Create Order**
```clarity
(contract-call? .agri-trading create-order
    u1                        ;; commodity-id
    u1000                     ;; quantity to purchase
)
```

4. **Confirm Delivery** - Release payment from escrow
```clarity
(contract-call? .agri-trading confirm-delivery u1)
```

5. **Rate Seller** - Build seller reputation
```clarity
(contract-call? .agri-trading rate-seller 'ST1SELLER... u5)
```

### For Contract Owner

1. **Certify Quality Commodities**
```clarity
(contract-call? .agri-trading certify-commodity u1)
```

2. **Verify Trusted Sellers**
```clarity
(contract-call? .agri-trading verify-seller 'ST1FARMER...)
```

3. **Update Platform Fee** (0-10%)
```clarity
(contract-call? .agri-trading update-platform-fee u3)
```

## 📊 Data Structures

### Commodity
- `seller`: Listing farmer's principal
- `name`: Product name (max 50 chars)
- `quantity`: Available amount
- `price-per-unit`: Price in micro-STX
- `quality-score`: Quality rating (50-100)
- `location`: Geographic location (max 100 chars)
- `harvest-date`: Block height of harvest
- `expiry-block`: Listing expiration
- `status`: "available" or "sold"
- `certified`: Quality certification flag

### Order
- `buyer`: Purchaser's principal
- `commodity-id`: Referenced commodity
- `quantity`: Amount purchased
- `total-price`: Total cost
- `status`: "pending", "completed", or "cancelled"
- `created-at`: Order creation block

## 🔒 Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | `err-owner-only` | Function requires contract owner |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-unauthorized` | Unauthorized access attempt |
| u103 | `err-invalid-amount` | Invalid amount provided |
| u104 | `err-insufficient-balance` | Insufficient funds |
| u105 | `err-already-exists` | Resource already exists |
| u106 | `err-expired` | Listing has expired |
| u107 | `err-invalid-status` | Invalid status for operation |
| u108 | `err-invalid-quality` | Quality score out of range |
| u109 | `err-invalid-input` | Invalid input parameters |
| u110 | `err-overflow` | Arithmetic overflow detected |

## 💡 Key Functions

### Public Functions

**Trading Functions**
- `deposit`: Add funds to trading balance
- `withdraw`: Remove funds from trading balance
- `list-commodity`: Create new commodity listing
- `create-order`: Purchase commodity (funds held in escrow)
- `confirm-delivery`: Release escrow payment to seller
- `cancel-order`: Cancel pending order and refund buyer
- `rate-seller`: Submit seller rating (1-5 stars)

**Administrative Functions**
- `certify-commodity`: Mark commodity as quality-certified (owner only)
- `verify-seller`: Verify trusted seller (owner only)
- `update-platform-fee`: Adjust platform fee (owner only)
- `update-min-quality`: Adjust minimum quality threshold (owner only)

### Read-Only Functions
- `get-commodity`: Retrieve commodity details
- `get-order`: Retrieve order details
- `get-user-balance`: Check user's trading balance
- `get-seller-rating`: Get seller's rating data
- `calculate-average-rating`: Calculate seller's average rating
- `get-platform-fee`: Get current platform fee
- `is-seller-verified`: Check if seller is verified

## 🛡️ Security Considerations

1. **Escrow Protection**: All order funds are held in escrow until delivery confirmation
2. **Overflow Prevention**: Safe arithmetic functions prevent integer overflow attacks
3. **Input Validation**: All user inputs are validated before processing
4. **Authorization**: Critical functions require proper authorization
5. **No Self-Rating**: Sellers cannot rate themselves
6. **Expiry Checks**: Expired listings cannot be purchased

## 📈 Use Cases

- **Direct Farm-to-Consumer Sales**: Eliminate middlemen
- **Wholesale Trading**: Bulk commodity purchases
- **International Trade**: Cross-border agricultural commerce
- **Quality Certification**: Build trust through verified quality scores
- **Supplier Discovery**: Buyers find reliable sellers through ratings

## 🔄 Transaction Flow

1. Seller lists commodity → Contract validates and stores listing
2. Buyer creates order → Funds moved to escrow
3. Seller ships commodity → Off-chain delivery
4. Buyer confirms delivery → Escrow releases payment
5. Buyer rates seller → Reputation updated

## ⚠️ Limitations

- Requires off-chain coordination for physical delivery
- Quality certification requires trusted contract owner
- Rating system is on-chain but delivery verification is trusted
- Block height used for time (approximately 10 minutes per block on Stacks)

