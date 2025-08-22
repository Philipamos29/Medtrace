# Medtrace

A Clarity smart contract for tracking medicine expiry dates with pharmacist-managed inventory and automated alert systems.

## Overview

Medtrace enables pharmacists to register medicines with expiry dates, track inventory, and receive automated alerts when medicines are approaching expiration. The contract provides a comprehensive system for medicine inventory management on the Stacks blockchain.

## Features

- **Pharmacist Registration**: Register licensed pharmacists with credentials
- **Medicine Tracking**: Add medicines with batch details, expiry dates, and quantities
- **Expiry Alerts**: Automated alerts for medicines approaching expiration
- **Inventory Management**: Update quantities and track medicine status
- **Access Control**: Pharmacist-only access to their medicine records
- **Alert System**: Configurable threshold-based expiry warnings

## Contract Functions

### Public Functions

#### Pharmacist Management
- `register-pharmacist(name, license)` - Register a new pharmacist
- `deactivate-pharmacist(pharmacist)` - Admin function to deactivate pharmacist

#### Medicine Management
- `add-medicine(name, batch-id, manufacturer, expiry-date, quantity, unit, category)` - Add new medicine to inventory
- `update-medicine-quantity(medicine-id, new-quantity)` - Update medicine quantity
- `mark-medicine-expired(medicine-id)` - Mark medicine as expired

#### Alert Management
- `set-alert-threshold(days)` - Set expiry warning threshold (admin only)
- `resolve-alert(alert-id)` - Mark alert as resolved

### Read-Only Functions

- `get-medicine(medicine-id)` - Get medicine details
- `get-pharmacist(pharmacist)` - Get pharmacist information
- `get-alert(alert-id)` - Get alert details
- `get-pharmacist-medicines(pharmacist)` - Get all medicines for a pharmacist
- `is-medicine-expired(medicine-id)` - Check if medicine is expired
- `is-medicine-expiring-soon(medicine-id)` - Check if medicine expires within threshold
- `get-medicine-count()` - Get total medicine count
- `get-alert-count()` - Get total alert count
- `get-alert-threshold()` - Get current alert threshold
- `get-current-block()` - Get current block height

## Usage Examples

### Register as Pharmacist
```clarity
(contract-call? .Medtrace register-pharmacist "Dr. Smith" "PHM123456")
```

### Add Medicine
```clarity
(contract-call? .Medtrace add-medicine 
    "Aspirin" 
    "ASP2024001" 
    "PharmaCorp" 
    u1000000  ;; expiry block height
    u500      ;; quantity
    "tablets" 
    "analgesic")
```

### Update Quantity
```clarity
(contract-call? .Medtrace update-medicine-quantity u1 u450)
```

### Check Medicine Status
```clarity
(contract-call? .Medtrace get-medicine u1)
(contract-call? .Medtrace is-medicine-expiring-soon u1)
```

## Data Structure

### Medicine Record
```clarity
{
    name: string-ascii 100,
    batch-id: string-ascii 50,
    manufacturer: string-ascii 100,
    expiry-date: uint,
    quantity: uint,
    unit: string-ascii 20,
    category: string-ascii 30,
    pharmacist: principal,
    created-at: uint,
    last-updated: uint
}
```

### Alert Record
```clarity
{
    medicine-id: uint,
    alert-type: string-ascii 20,
    message: string-ascii 200,
    created-at: uint,
    resolved: bool
}
```

## Error Codes

- `ERR_UNAUTHORIZED (100)` - Caller not authorized
- `ERR_MEDICINE_NOT_FOUND (101)` - Medicine does not exist
- `ERR_INVALID_EXPIRY (102)` - Invalid expiry date
- `ERR_ALREADY_EXISTS (103)` - Record already exists
- `ERR_INVALID_QUANTITY (104)` - Invalid quantity value
- `ERR_PHARMACIST_NOT_FOUND (105)` - Pharmacist not registered
- `ERR_INVALID_BATCH (106)` - Invalid batch information

## Development

### Requirements
- Clarinet
- Node.js (for testing)

### Testing
```bash
npm install
npm test
```

### Contract Deployment
```bash
clarinet deploy --network=testnet
```

## Security Features

- Access control ensures only registered pharmacists can add medicines
- Pharmacists can only modify their own medicine records
- Admin functions restricted to contract owner
- Input validation for all parameters
- Block height validation for expiry dates

## License

MIT License
