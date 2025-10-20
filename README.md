# Pay-on-Delivery E-commerce Smart Contract

A secure escrow-based smart contract for e-commerce transactions on the Stacks blockchain, enabling buyers to pay only after confirming delivery of goods.

## Overview

This contract provides a trustless payment system where buyer funds are held in escrow until delivery is confirmed. It protects both buyers (from non-delivery) and sellers (from non-payment) through a structured order lifecycle with dispute resolution.

## Features

- **Escrow Protection**: Buyer payments locked in contract until delivery confirmation
- **Order Lifecycle Management**: Structured flow from payment to delivery
- **Dispute Resolution**: Built-in mechanism for handling transaction issues
- **Cancellation Support**: Buyers can cancel orders before shipment
- **Transparent Status Tracking**: Real-time order status visibility
- **STX Token Support**: Native Stacks token (STX) payments

## Order Status Flow

```
1. PAID (1)         → Buyer creates order, funds locked in escrow
2. SHIPPED (3)      → Seller marks item as shipped
3. DELIVERED (4)    → Buyer confirms receipt
4. COMPLETED (5)    → Payment released to seller
   
Alternative paths:
- DISPUTED (6)      → Buyer raises concern, owner resolves
- CANCELLED (7)     → Buyer cancels before shipping, gets refund
```

## Contract Functions

### For Buyers

#### `create-order`
Creates a new order and locks payment in escrow.

**Parameters:**
- `seller` (principal): The seller's wallet address
- `amount` (uint): Payment amount in microSTX (1 STX = 1,000,000 microSTX)

**Returns:** Order ID (uint)

**Example:**
```clarity
(contract-call? .pay-on-delivery create-order 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000000)
```

#### `confirm-delivery`
Confirms receipt of goods and releases payment to seller.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Success boolean

**Example:**
```clarity
(contract-call? .pay-on-delivery confirm-delivery u1)
```

#### `dispute-order`
Raises a dispute for an order (shipped or paid status).

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Success boolean

#### `cancel-order`
Cancels an order before shipping and receives full refund.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Success boolean

### For Sellers

#### `mark-shipped`
Updates order status to shipped.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Success boolean

**Example:**
```clarity
(contract-call? .pay-on-delivery mark-shipped u1)
```

### For Contract Owner

#### `resolve-dispute`
Resolves a disputed order by either refunding buyer or paying seller.

**Parameters:**
- `order-id` (uint): The order identifier
- `refund-buyer` (bool): true to refund buyer, false to pay seller

**Returns:** Success boolean

### Read-Only Functions

#### `get-order`
Retrieves complete order details.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Order object with buyer, seller, amount, status, timestamps

#### `get-escrow-balance`
Checks escrowed amount for an order.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Amount in microSTX

#### `get-order-status`
Gets current status of an order.

**Parameters:**
- `order-id` (uint): The order identifier

**Returns:** Status code (uint)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Order does not exist |
| u102 | err-unauthorized | Caller not authorized for this action |
| u103 | err-invalid-status | Invalid status transition |
| u104 | err-insufficient-funds | Amount must be greater than zero |
| u105 | err-already-exists | Resource already exists |

## Status Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | status-pending | Order created but not paid |
| u2 | status-paid | Payment locked in escrow |
| u3 | status-shipped | Seller marked as shipped |
| u4 | status-delivered | Buyer confirmed delivery |
| u5 | status-completed | Payment released, order complete |
| u6 | status-disputed | Order under dispute |
| u7 | status-cancelled | Order cancelled, refunded |

## Deployment

1. Deploy the contract to Stacks blockchain:
```bash
clarinet deployments apply -p your-deployment-plan.yaml
```

2. Initialize by noting the contract address
3. Integrate with your e-commerce frontend

## Usage Example

### Complete Order Flow

```clarity
;; 1. Buyer creates order for 1 STX
(contract-call? .pay-on-delivery create-order 
  'ST1SELLER... u1000000)
;; Returns: (ok u1)

;; 2. Seller ships the product
(contract-call? .pay-on-delivery mark-shipped u1)
;; Returns: (ok true)

;; 3. Buyer receives product and confirms
(contract-call? .pay-on-delivery confirm-delivery u1)
;; Returns: (ok true)
;; Payment automatically released to seller
```

### Dispute Scenario

```clarity
;; Buyer didn't receive item or it was damaged
(contract-call? .pay-on-delivery dispute-order u1)

;; Owner investigates and refunds buyer
(contract-call? .pay-on-delivery resolve-dispute u1 true)
```

## Security Considerations

- **Escrow Safety**: Funds cannot be withdrawn except through defined flows
- **Role Validation**: Each function validates caller authorization
- **Status Guards**: Prevents invalid state transitions
- **No Reentrancy**: Uses Clarity's built-in protection against reentrancy attacks
- **Immutable Logic**: Contract code cannot be changed after deployment

## Testing

Run the test suite:
```bash
clarinet test
```

Key test scenarios:
- Order creation and payment locking
- Status transitions validation
- Unauthorized access prevention
- Dispute resolution outcomes
- Cancellation and refunds

## Integration Guide

### Frontend Integration

```javascript
// Example using @stacks/transactions
import { makeContractCall } from '@stacks/transactions';

async function createOrder(sellerAddress, amountMicroStx) {
  const txOptions = {
    contractAddress: 'YOUR_CONTRACT_ADDRESS',
    contractName: 'pay-on-delivery',
    functionName: 'create-order',
    functionArgs: [
      principalCV(sellerAddress),
      uintCV(amountMicroStx)
    ],
    network: new StacksMainnet(),
  };
  
  return await makeContractCall(txOptions);
}
```

## Roadmap

Future enhancements:
- Multi-token support (SIP-010 tokens)
- Automatic delivery confirmation after timeout
- Partial refunds for damaged goods
- Reputation system for buyers/sellers
- Multi-signature dispute resolution

## Contributing

Contributions welcome! Please open an issue or submit a pull request.

## Support

For questions or issues:
- Open a GitHub issue

## Disclaimer

This smart contract is provided as-is. Always audit smart contracts before using them in production. Test thoroughly on testnet before mainnet deployment.