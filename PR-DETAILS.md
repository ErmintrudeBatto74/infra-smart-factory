## Overview

This PR introduces the factory-factory contract, a meta-contract pattern that enables permissionless deployment of factory instances with template-based configuration and comprehensive registry management.

## Changes

### Factory Factory Contract

Implemented complete factory deployment infrastructure with the following capabilities:

**Core Functionality:**
- Template creation for reusable factory configurations
- Instance deployment from templates
- Registry management with verification system
- Owner-based instance tracking
- Deployer authorization system

**Data Structures:**
- Templates map with name, creator, config hash, and status
- Instances map tracking deployments with ownership details
- Registry map linking keys to verified instances
- Owner instances tracking for complete history
- Deployers map for authorization control

**Public Functions:**
- `create-template` - Define new factory template (deployer only)
- `deploy-instance` - Create factory instance from template
- `register-instance` - Register instance in global registry
- `verify-registry-entry` - Verify registry entry (owner only)
- `deactivate-template` - Disable template (creator/owner only)
- `deactivate-instance` - Disable instance (owner/creator only)
- `add-deployer` - Authorize new deployer (owner only)
- `remove-deployer` - Revoke deployer privileges (owner only)
- `toggle-registry` - Enable/disable registry (owner only)

**Read-Only Functions:**
- `get-template` - Retrieve template details
- `get-instance` - Get instance information
- `get-registry-entry` - Lookup registry by key
- `is-deployer` - Check deployer authorization
- `is-template-active` - Verify template status
- `get-owner-instance-count` - Get total instances for owner
- `get-owner-instance` - Retrieve owner instance by index
- `is-registry-active` - Check registry status
- `get-instance-nonce` - Get current instance ID counter
- `get-template-nonce` - Get current template ID counter

## Technical Details

- Contract size: 311 lines
- Error handling: 7 custom error codes
- Template system: Reusable factory configurations
- Registry: Global verification system for instances
- Nonce systems: Separate counters for templates and instances
- Authorization: Deployer-based permission model
- Owner tracking: Complete instance history per owner

## Testing

Contract passes `clarinet check` with syntax validation complete.

## Security Considerations

- Owner-only functions for critical operations
- Deployer authorization required for template creation
- Template status validation before deployment
- Owner/creator permissions for deactivation
- Registry verification by contract owner only
- Global registry toggle for emergency stops
- Instance ownership tracked immutably
- Config hash verification for authenticity
