# College Fund Guardian

A smart contract for managing education savings funds on the Stacks blockchain with parental and trustee approval mechanisms.

## Overview

College Fund Guardian enables parents to create secure education savings accounts for their children with built-in safeguards. The contract requires approval from designated guardians before funds can be withdrawn, ensuring that education savings are protected and used appropriately.

## Features

- **Secure Fund Creation**: Parents can establish college funds for beneficiaries
- **Optional Trustee**: Assign a trusted third party for additional oversight
- **Open Deposits**: Anyone can contribute to a fund
- **Dual Approval System**: Withdrawals require authorization from parent and trustee (if assigned)
- **Withdrawal Protection**: Lock mechanism prevents concurrent withdrawal requests
- **Transparent Tracking**: All fund activities are recorded on-chain

## Contract Functions

### Fund Management

#### create-fund
Creates a new college fund for a beneficiary.

**Parameters:**
- `beneficiary` (principal): The student who will benefit from the fund
- `trustee` (optional principal): An optional third-party guardian

**Returns:** The new fund ID

**Example:**
```clarity
(contract-call? .college-fund-guardian create-fund 'ST1BENEFICIARY none)
```

#### deposit
Add STX tokens to an existing college fund.

**Parameters:**
- `fund-id` (uint): The ID of the fund
- `amount` (uint): Amount of STX to deposit (in micro-STX)

**Returns:** true on success

**Example:**
```clarity
(contract-call? .college-fund-guardian deposit u1 u1000000)
```

### Withdrawal Process

#### request-withdrawal
Initiates a withdrawal request from the fund.

**Parameters:**
- `fund-id` (uint): The ID of the fund
- `amount` (uint): Amount to withdraw (in micro-STX)
- `recipient` (principal): Address to receive the funds

**Returns:** true on success

**Authorized by:** Beneficiary or Parent

**Example:**
```clarity
(contract-call? .college-fund-guardian request-withdrawal u1 u500000 'ST1RECIPIENT)
```

#### approve-as-parent
Parent approves a pending withdrawal request.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** true on success

**Example:**
```clarity
(contract-call? .college-fund-guardian approve-as-parent u1)
```

#### approve-as-trustee
Trustee approves a pending withdrawal request.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** true on success

**Note:** Only applicable if a trustee was assigned during fund creation

**Example:**
```clarity
(contract-call? .college-fund-guardian approve-as-trustee u1)
```

#### cancel-withdrawal
Cancels a pending withdrawal request.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** true on success

**Authorized by:** Parent only

**Example:**
```clarity
(contract-call? .college-fund-guardian cancel-withdrawal u1)
```

### Read-Only Functions

#### get-fund
Retrieves complete information about a fund.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** Fund details including beneficiary, parent, trustee, balance, created-at, and withdrawal-locked status

#### get-fund-balance
Retrieves the current balance of a fund.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** Balance in micro-STX

#### get-withdrawal-request
Retrieves details of a pending withdrawal request.

**Parameters:**
- `fund-id` (uint): The ID of the fund

**Returns:** Withdrawal request details including amount, recipient, approval status, and timestamp

## Workflow

### Creating and Funding

1. Parent calls `create-fund` with beneficiary address and optional trustee
2. Contract returns a unique fund ID
3. Parent or others call `deposit` to add funds
4. Funds are held securely in the contract

### Withdrawing Funds

1. Beneficiary or parent calls `request-withdrawal` with amount and recipient
2. Fund becomes locked (prevents duplicate requests)
3. Parent calls `approve-as-parent` to approve
4. If trustee exists, trustee calls `approve-as-trustee` to approve
5. Once all approvals are received, funds automatically transfer to recipient
6. Fund unlocks for future withdrawals

### Canceling Withdrawals

1. Parent can call `cancel-withdrawal` at any time before completion
2. Fund unlocks and withdrawal request is deleted

## Security Features

- **Authorization Checks**: Only authorized parties can perform sensitive operations
- **Balance Validation**: Prevents withdrawal of more funds than available
- **Lock Mechanism**: Prevents concurrent withdrawal requests
- **Approval Workflow**: Ensures multiple parties agree before funds are released
- **Immutable Records**: All transactions recorded on blockchain

## Error Codes

- `u100`: Owner-only operation
- `u101`: Not authorized
- `u102`: Insufficient balance
- `u103`: Fund not found
- `u104`: Fund already exists
- `u105`: Invalid amount
- `u106`: Withdrawal already pending

## Testing

Run the following commands to test the contract:

```bash
clarinet check
clarinet test
```

## Deployment

To deploy this contract:

1. Ensure you have Clarinet installed
2. Configure your deployment settings in `Clarinet.toml`
3. Deploy using:
```bash
clarinet deploy
```

## Use Cases

- Parents saving for children's college education
- Grandparents contributing to education funds
- Trust fund management with multiple guardians
- Scholarship programs with oversight
- Family education savings plans

## Best Practices

- Always designate a trustee for additional security
- Keep the fund ID secure and documented
- Regularly check fund balance using read-only functions
- Communicate with all parties before requesting withdrawals
- Use appropriate amounts in micro-STX (1 STX = 1,000,000 micro-STX)

## License

This smart contract is provided as-is for educational and practical use.

