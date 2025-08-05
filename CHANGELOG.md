# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Initial public release of GCP Federation Action
- Support for GCP authentication using Workload Identity Federation (WIF)
- Fallback support for legacy service account JSON authentication
- Optional Artifact Registry Docker authentication
- Optional GKE cluster authentication and kubectl context setup
- Comprehensive input validation and error handling
- Automated setup script for WIF infrastructure
- Complete documentation and usage examples
- Automated test workflow

### Features
- 🔐 Keyless authentication to GCP using Workload Identity Federation
- 🐳 Docker authentication to Google Artifact Registry
- ☸️ Kubernetes context setup for GKE clusters
- ⚡ Flexible feature enablement (enable only what you need)
- 🔄 Legacy JSON authentication support for migration scenarios
- 🛡️ Secure trust policies restricted to specific GitHub repositories
- 📊 Intelligent authentication method detection
- 🚀 Automated infrastructure setup with provided script

## [1.0.0] - TBD

### Added
- Initial stable release

---

## Release Notes Template

When creating a new release, use this template:

```markdown
## [X.Y.Z] - YYYY-MM-DD

### Added
- New features

### Changed
- Changes in existing functionality

### Deprecated
- Soon-to-be removed features

### Removed
- Now removed features

### Fixed
- Any bug fixes

### Security
- Security-related changes
```