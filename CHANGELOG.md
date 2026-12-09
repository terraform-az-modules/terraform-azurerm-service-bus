# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]
### Upgrade note
- `encryption = true` with `cmk_identity_type = "SystemAssigned"`: the module now grants each namespace identity `Key Vault Crypto Service Encryption User` on the key it creates, not the whole vault (`azurerm_role_assignment.system_assigned_cmk["primary"]`, `["secondary"]` with disaster recovery). A grant you made on the vault does not conflict; you can remove it after upgrading. If you granted that role on the key itself, remove your assignment before upgrading or adopt it with an `import {}` block, else apply fails with `RoleAssignmentExists`.
- `encryption = true` with `cmk_identity_type = "UserAssigned"` (the default): `azurerm_role_assignment.identity_assigned` changes from `Key Vault Crypto User` on the vault to `Key Vault Crypto Service Encryption User` on the key the module creates. Terraform replaces the assignment (destroy, then create) in one apply; the namespaces already hold the unwrapped key, so the gap is the few seconds between the two calls. A grant you made yourself on the key with that role makes the create fail with `RoleAssignmentExists`: remove it or adopt it with an `import {}` block first.
- `lock.kind` accepts only `CanNotDelete`. A `ReadOnly` lock blocks the `listKeys` call the provider makes to read authorization rule keys, so plans fail after it is set.
- `role_assignments` with `enable_disaster_recovery_config = true` are also made on the secondary namespace (`azurerm_role_assignment.secondary`). Private endpoints stay on the primary only: add the secondary's in its own region.

## [v2.0.0] - 2026-08-25
### :bug: Bug Fixes
- [`1e66d6c`](https://github.com/terraform-az-modules/terraform-azurerm-service-bus/commit/1e66d6c971c751dbd1fba8a6f7fc05e580256c66) - updated tf check to smurf tf and Support azurerm version 5.0  *(commit by [@karan-cd](https://github.com/karan-cd))*


## [1.0.0] - 2026-03-20

### Changes
- Add provider_meta for API usage tracking
- Add terraform tests and pre-commit CI workflow
- Add SECURITY.md, CONTRIBUTING.md, .releaserc.json
- Standardize pre-commit to antonbabenko v1.105.0
- Set provider: none in tf-checks for validate-only CI
- Bump required_version to >= 1.10.0
[v2.0.0]: https://github.com/terraform-az-modules/terraform-azurerm-service-bus/compare/v1.2.0...v2.0.0
