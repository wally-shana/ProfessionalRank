# ProfessionalRank

A decentralized reputation oracle for professional services built on the Stacks blockchain. ProfessionalRank provides a transparent, tamper-proof system for measuring and tracking professional service quality through reliability, quality consistency, and customer feedback metrics with service-category specific scoring weightings.

## Overview

ProfessionalRank enables service professionals to build verifiable on-chain reputations while allowing customers to make informed decisions based on comprehensive, weighted scoring across multiple quality dimensions. The system supports multiple service categories, each with customizable weighting to reflect what matters most in that field.

## Features

- **Multi-Dimensional Scoring**: Track reliability, quality, and customer feedback independently
- **Category-Specific Weightings**: Each service category can define custom importance weights for different scoring dimensions
- **Weighted Overall Scores**: Automatic calculation of overall scores based on category-specific weightings
- **Professional Profiles**: On-chain profiles for service professionals with comprehensive reputation data
- **Review System**: Transparent customer review submission with spam prevention
- **Review Tracking**: Prevents duplicate reviews from the same reviewer
- **Self-Review Prevention**: Ensures professionals cannot review themselves
- **Flexible Status Management**: Professionals and categories can be activated or deactivated
- **Statistical Queries**: Access aggregate platform statistics
- **Principal Mapping**: Easy lookup of professionals by their Stacks address

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Contract Version**: 1.0.0
- **Score Range**: 0-100 for all metrics
- **Comment Length**: Up to 500 UTF-8 characters per review
- **Category Name Length**: Up to 50 ASCII characters
- **Initial Score**: All new professionals start at 50 in each dimension

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ProfessionalRank
```

2. Navigate to the contract directory:
```bash
cd ProfessionalRank_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register a Service Category

Only the contract owner can register new service categories. Weights must total 100.

```clarity
;; Register a category for software developers
;; reliability: 30%, quality: 50%, feedback: 20%
(contract-call? .ProfessionalRank register-category
    "Software Developer"
    u30
    u50
    u20
)
```

### Register as a Professional

Any user can register as a professional in an existing category.

```clarity
;; Register in category ID 1
(contract-call? .ProfessionalRank register-professional u1)
```

### Submit a Review

Customers can submit reviews with ratings from 0-100 for each dimension.

```clarity
;; Submit a review for professional ID 1
(contract-call? .ProfessionalRank submit-review
    u1                                    ;; professional-id
    u85                                   ;; reliability-rating
    u90                                   ;; quality-rating
    u88                                   ;; feedback-rating
    u"Excellent work, delivered on time!" ;; comment
)
```

### Query Professional Details

```clarity
;; Get professional details by ID
(contract-call? .ProfessionalRank get-professional u1)

;; Get professional by their principal address
(contract-call? .ProfessionalRank get-professional-by-principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get overall score
(contract-call? .ProfessionalRank get-overall-score u1)
```

### Check Review Status

```clarity
;; Check if a principal has reviewed a professional
(contract-call? .ProfessionalRank has-reviewed
    u1                                     ;; professional-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; reviewer principal
)
```

### Get Platform Statistics

```clarity
;; Get overall platform stats
(contract-call? .ProfessionalRank get-stats)
;; Returns: { total-professionals, total-reviews, total-categories }
```

## Contract Functions Documentation

### Public Functions

#### `register-category`
```clarity
(define-public (register-category (name (string-ascii 50))
                                   (reliability-weight uint)
                                   (quality-weight uint)
                                   (feedback-weight uint)))
```
Creates a new service category with custom scoring weights. Weights must sum to 100.

**Access**: Contract owner only
**Returns**: Category ID on success
**Errors**:
- `ERR_UNAUTHORIZED (u100)`: Caller is not contract owner
- `ERR_INVALID_WEIGHT (u105)`: Weights do not sum to 100

#### `register-professional`
```clarity
(define-public (register-professional (category-id uint)))
```
Registers the caller as a professional in the specified category.

**Access**: Any user (once per principal)
**Returns**: Professional ID on success
**Errors**:
- `ERR_ALREADY_REGISTERED (u104)`: Principal already registered
- `ERR_CATEGORY_NOT_FOUND (u102)`: Invalid category ID

#### `submit-review`
```clarity
(define-public (submit-review (professional-id uint)
                               (reliability-rating uint)
                               (quality-rating uint)
                               (feedback-rating uint)
                               (comment (string-utf8 500))))
```
Submits a review for a professional. Ratings must be 0-100. One review per professional per reviewer.

**Access**: Any user except the professional being reviewed
**Returns**: Review ID on success
**Errors**:
- `ERR_PROFESSIONAL_NOT_FOUND (u101)`: Invalid professional ID
- `ERR_CANNOT_REVIEW_SELF (u107)`: Attempting to review own profile
- `ERR_INVALID_RATING (u103)`: Rating outside 0-100 range

#### `update-professional-status`
```clarity
(define-public (update-professional-status (professional-id uint) (active bool)))
```
Activates or deactivates a professional profile.

**Access**: Professional owner only
**Returns**: `true` on success
**Errors**:
- `ERR_PROFESSIONAL_NOT_FOUND (u101)`: Invalid professional ID
- `ERR_UNAUTHORIZED (u100)`: Caller is not the professional owner

#### `update-category-status`
```clarity
(define-public (update-category-status (category-id uint) (active bool)))
```
Activates or deactivates a service category.

**Access**: Contract owner only
**Returns**: `true` on success
**Errors**:
- `ERR_CATEGORY_NOT_FOUND (u102)`: Invalid category ID
- `ERR_UNAUTHORIZED (u100)`: Caller is not contract owner

### Read-Only Functions

#### `get-professional`
Returns professional details by professional ID.

#### `get-professional-by-principal`
Returns professional details by owner principal address.

#### `get-category`
Returns service category details by category ID.

#### `get-review`
Returns review details by review ID.

#### `has-reviewed`
Checks if a principal has reviewed a specific professional.

#### `get-overall-score`
Returns the weighted overall score for a professional.

#### `get-stats`
Returns platform-wide statistics including total professionals, reviews, and categories.

## Deployment Guide

### Local Development Network

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`:
```toml
[contracts.ProfessionalRank]
path = "contracts/ProfessionalRank.clar"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully.

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the contract on the Stacks Explorer.

## Data Structures

### Professional Profile
```clarity
{
    owner: principal,
    category-id: uint,
    total-reviews: uint,
    reliability-score: uint,     ;; 0-100
    quality-score: uint,         ;; 0-100
    feedback-score: uint,        ;; 0-100
    overall-score: uint,         ;; weighted average 0-100
    active: bool
}
```

### Service Category
```clarity
{
    name: (string-ascii 50),
    reliability-weight: uint,    ;; percentage 0-100
    quality-weight: uint,        ;; percentage 0-100
    feedback-weight: uint,       ;; percentage 0-100
    active: bool
}
```

### Review
```clarity
{
    professional-id: uint,
    reviewer: principal,
    reliability-rating: uint,    ;; 0-100
    quality-rating: uint,        ;; 0-100
    feedback-rating: uint,       ;; 0-100
    comment: (string-utf8 500),
    timestamp: uint              ;; block height
}
```

## Security Considerations

### Access Control
- Category registration is restricted to the contract owner
- Professional registration is open but limited to one per principal
- Only professional owners can modify their profile status
- Reviewers cannot review themselves

### Review Integrity
- Review tracking prevents spam and duplicate reviews
- Timestamps are recorded using block height for immutability
- All ratings are validated to be within 0-100 range
- Comments are limited to 500 characters

### Score Calculation
- Scores are calculated using category-specific weightings
- All weight values must sum to exactly 100
- Initial scores start at 50 to represent neutral standing
- Overall scores are automatically recalculated on new reviews

### Known Limitations
- The current implementation uses a simplified scoring update mechanism
- For production use, consider implementing full review iteration for precise average calculations
- No mechanism currently exists for disputing or removing reviews
- Professional profiles cannot be deleted, only deactivated

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks permission for this action |
| u101 | ERR_PROFESSIONAL_NOT_FOUND | Professional ID does not exist |
| u102 | ERR_CATEGORY_NOT_FOUND | Category ID does not exist |
| u103 | ERR_INVALID_RATING | Rating value outside 0-100 range |
| u104 | ERR_ALREADY_REGISTERED | Principal already has a professional profile |
| u105 | ERR_INVALID_WEIGHT | Category weights do not sum to 100 |
| u106 | ERR_REVIEW_NOT_FOUND | Review ID does not exist |
| u107 | ERR_CANNOT_REVIEW_SELF | Professional cannot review their own profile |

## Development

### Project Structure
```
ProfessionalRank/
├── ProfessionalRank_contract/
│   ├── contracts/
│   │   └── ProfessionalRank.clar
│   ├── tests/
│   ├── settings/
│   ├── Clarinet.toml
│   ├── package.json
│   └── vitest.config.js
└── README.md
```

### Running Tests
```bash
cd ProfessionalRank_contract
npm test
```

### Code Quality
```bash
clarinet check
```

## Contributing

Contributions are welcome. Please ensure:
- All tests pass before submitting pull requests
- New features include appropriate test coverage
- Code follows Clarity best practices
- Documentation is updated for new features

## License

Specify your license here.

## Support

For questions, issues, or contributions, please open an issue in the repository.
