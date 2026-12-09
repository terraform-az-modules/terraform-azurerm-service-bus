# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]
### Upgrade note
- `encryption = true` with `cmk_identity_type = "SystemAssigned"`: the module now grants each namespace identity `Key Vault Crypto Service Encryption User` on the key it creates, not the whole vault (`azurerm_role_assignment.system_assigned_cmk["primary"]`, `["secondary"]` with disaster recovery). A grant you made on the vault does not conflict; you can remove it after upgrading. If you granted that role on the key itself, remove your assignment before upgrading or adopt it with an `import {}` block, else apply fails with `RoleAssignmentExists`.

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
