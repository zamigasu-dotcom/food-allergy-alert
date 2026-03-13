
## Overview

The Food Allergy Alert System allows restaurants to register and maintain detailed allergen profiles for their menu offerings. Each menu item can be tagged with specific allergen warnings, preparation notes, and cross-contamination risks. The system ensures data integrity through blockchain verification, giving customers confidence in the accuracy of allergen information.

## Core Features

### Restaurant Management
- Restaurant registration with verified identity
- Profile management including name, location, and contact details
- Owner-controlled data updates
- Status tracking (active/inactive)

### Menu Item Tracking
- Comprehensive allergen declarations per menu item
- Multiple allergen flags per item
- Ingredient transparency
- Preparation method documentation
- Cross-contamination risk levels

### Allergen Categories
The system tracks major food allergens including:
- Dairy (milk products)
- Eggs
- Fish
- Shellfish
- Tree nuts
- Peanuts
- Wheat
- Soybeans
- Sesame
- Gluten

### Safety Features
- Immutable allergen records
- Verification timestamps
- Last updated tracking
- Confidence scoring
- Customer feedback integration

## Technical Architecture

Built on the Stacks blockchain using Clarity smart contracts, ensuring:
- Permanent record keeping
- Tamper-proof allergen data
- Public verification
- Decentralized trust

## Use Cases

1. **Restaurant Operators**: Maintain accurate allergen information and demonstrate compliance
2. **Customers**: Access verified allergen data before ordering
3. **Health Officials**: Audit allergen reporting practices
4. **Allergy Apps**: Integration with third-party allergy management tools

## Data Structure

Each menu item contains:
- Unique identifier
- Restaurant reference
- Item name and description
- Comprehensive allergen flags
- Preparation warnings
- Last verification timestamp
- Cross-contamination risk level

## Safety and Compliance

This system supports restaurants in meeting food safety regulations and helps protect customers with severe allergies by providing transparent, blockchain-verified allergen information.

## Getting Started

See the contracts directory for the smart contract implementation details.

## Development

This project uses Clarinet for Clarity smart contract development.

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test
```
