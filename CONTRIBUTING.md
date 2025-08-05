# Contributing to GCP Federation Action

Thank you for your interest in contributing to the GCP Federation Action! This document provides guidelines and information for contributors.

## How to Contribute

### Reporting Issues

If you encounter a bug or have a feature request:

1. Check existing [Issues](../../issues) to avoid duplicates
2. Create a new issue with:
   - Clear, descriptive title
   - Detailed description of the problem or enhancement
   - Steps to reproduce (for bugs)
   - Expected vs actual behavior
   - Environment details (OS, GitHub Actions runner, GCP region, etc.)

### Submitting Changes

1. **Fork the repository**
2. **Create a feature branch** from `main`:
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **Make your changes** following the guidelines below
4. **Test your changes** using the test workflow
5. **Commit with clear messages**:
   ```bash
   git commit -m "feat: add support for custom Artifact Registry regions"
   ```
6. **Push to your fork** and create a Pull Request

## Development Guidelines

### Code Standards

- Follow existing code style and patterns
- Keep the action focused and lightweight
- Ensure backward compatibility unless it's a breaking change
- Document any new inputs or outputs

### Testing

Before submitting a PR:

1. **Test locally** with different input combinations
2. **Test WIF setup** using the provided script:
   ```bash
   ./setup-gcp-wif.sh test-project test-org test-repo
   ```
3. **Update tests** if adding new functionality
4. **Run the test workflow** in your fork

### Documentation

- Update `README.md` for any new features or changes
- Add examples for new functionality
- Update `SETUP.md` if infrastructure changes are needed
- Ensure inline comments explain complex logic

## Pull Request Guidelines

### PR Title Format

Use conventional commit format:
- `feat:` for new features
- `fix:` for bug fixes
- `docs:` for documentation changes
- `test:` for test-related changes
- `refactor:` for code refactoring

### PR Description

Include:
- **What**: Brief description of changes
- **Why**: Reason for the change
- **How**: Implementation approach
- **Testing**: How you tested the changes
- **Breaking Changes**: Any backward incompatible changes

### Review Process

1. Automated tests must pass
2. At least one maintainer review required
3. Address any feedback promptly
4. Squash commits when merging (if requested)

## Release Process

### Versioning

We use [Semantic Versioning](https://semver.org/):
- **MAJOR**: Breaking changes
- **MINOR**: New features (backward compatible)
- **PATCH**: Bug fixes (backward compatible)

### Creating Releases

Maintainers will:
1. Create a new tag following semver
2. Update major version tag (e.g., `v1`)
3. Generate release notes
4. Update GitHub Marketplace listing

## Development Environment

### Prerequisites

- Git
- Google Cloud SDK (`gcloud`)
- GitHub CLI (optional, for easier PR management)
- Docker (for testing Artifact Registry features)
- kubectl (for testing GKE features)

### Local Testing

1. **Clone your fork**:
   ```bash
   git clone https://github.com/your-username/gcp-federation-action.git
   cd gcp-federation-action
   ```

2. **Set up test environment**:
   - Configure gcloud with test project
   - Set up test GitHub repository secrets
   - Run WIF setup script for testing

3. **Test changes**:
   - Push to your fork
   - Run the test workflow
   - Verify all test cases pass

### GCP Testing

Set up a test environment:

```bash
# Set test variables
export TEST_PROJECT_ID="your-test-project"
export TEST_GITHUB_ORG="your-test-org"
export TEST_GITHUB_REPO="your-test-repo"

# Run setup script
./setup-gcp-wif.sh $TEST_PROJECT_ID $TEST_GITHUB_ORG $TEST_GITHUB_REPO test-sa

# Test the action with WIF
# (Add the generated secrets to your test repository)
```

### Testing Different Authentication Methods

1. **WIF Testing**: Use the setup script to create proper WIF configuration
2. **Legacy Testing**: Create a service account JSON key for testing

### Testing Features

1. **Artifact Registry**: Set up a test registry and verify Docker authentication
2. **GKE**: Create a test cluster and verify kubectl authentication
3. **Combined**: Test both features together

## Code Organization

```
├── action.yaml           # Main action definition
├── setup-gcp-wif.sh     # WIF setup script
├── examples/             # Usage examples
├── .github/workflows/    # Test workflows
├── README.md            # Main documentation
├── SETUP.md             # Setup guide
└── CONTRIBUTING.md      # This file
```

## Common Development Tasks

### Adding New GCP Services

1. Add new input parameters to `action.yaml`
2. Add validation logic in the validation step
3. Add authentication/setup steps
4. Update documentation and examples
5. Add tests for the new service

### Updating GCP Client Libraries

When Google updates their actions:
1. Update the `uses` statements in `action.yaml`
2. Test compatibility
3. Update documentation if needed

## Questions or Help

- **Questions**: Open a [Discussion](../../discussions)
- **Issues**: Report via [Issues](../../issues)
- **Security**: Contact maintainers privately for security issues

## Code of Conduct

- Be respectful and inclusive
- Focus on constructive feedback
- Help others learn and grow
- Maintain a professional environment

## Testing Checklist

Before submitting a PR, ensure:

- [ ] All input validation works correctly
- [ ] WIF authentication works
- [ ] Legacy authentication works (if applicable)
- [ ] Artifact Registry integration works
- [ ] GKE integration works
- [ ] Combined features work together
- [ ] Error messages are helpful
- [ ] Documentation is updated
- [ ] Examples are accurate

Thank you for contributing! 🚀