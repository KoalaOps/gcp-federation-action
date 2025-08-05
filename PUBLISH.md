# GitHub Marketplace Publishing Commands

## Step 1: Push to GitHub

After creating the repository at https://github.com/KoalaOps/gcp-federation-action:

```bash
git remote add origin https://github.com/KoalaOps/gcp-federation-action.git
git branch -M main
git push -u origin main
```

## Step 2: Create Release Tags

```bash
# Create version tags
git tag -a v1.0.0 -m "Initial release - GCP Workload Identity Federation Action"
git tag -a v1 -m "v1 major version tag"

# Push tags to GitHub
git push origin v1.0.0
git push origin v1
```

## Step 3: Create GitHub Release

Use this description for the release:

### Title: `v1.0.0 - Initial Release`

### Description:
```markdown
## 🚀 Initial Release

Secure GCP authentication using Workload Identity Federation with optional Artifact Registry and GKE support.

### ✨ Features
- 🔐 **Keyless Authentication**: Secure GCP authentication using Workload Identity Federation
- 🐳 **Artifact Registry**: Optional Docker authentication to Google Artifact Registry  
- ☸️ **GKE Support**: Optional GKE cluster authentication and kubectl context setup
- 🔄 **Legacy Support**: Fallback to service account JSON when needed
- 🛡️ **Security-First**: Repository-scoped access with principle of least privilege
- 🚀 **Automated Setup**: Includes script for WIF infrastructure setup

### 📦 What's Included
- Complete GitHub Action implementation
- Automated WIF setup script (`setup-gcp-wif.sh`)
- Comprehensive documentation and examples
- Extensive test coverage
- Multiple deployment scenarios

### 🎯 Quick Start
```yaml
- name: Authenticate to GCP
  uses: KoalaOps/gcp-federation-action@v1
  with:
    gcp_project_id: ${{ secrets.GCP_PROJECT_ID }}
    gcp_project_number: ${{ secrets.GCP_PROJECT_NUMBER }}
    service_account: ${{ secrets.GCP_SERVICE_ACCOUNT }}
```

### 📚 Documentation
- [Setup Guide](SETUP.md) - Complete WIF setup instructions
- [Examples](examples/) - Ready-to-use workflow examples
- [Contributing](CONTRIBUTING.md) - Contribution guidelines

See [README.md](README.md) for complete usage instructions.
```

## Step 4: Marketplace Settings

When publishing to marketplace:
- **Category**: Deployment
- **Description**: Secure GCP authentication using Workload Identity Federation with optional Artifact Registry and GKE support
- **Tags**: gcp, google-cloud, workload-identity, artifact-registry, gke, docker, kubernetes, cicd, security

## Step 5: Test Your Action

Set up a test environment:

```bash
# Create test project
gcloud projects create gcp-federation-test-$(date +%s) --name="GCP Federation Test"

# Run setup script
./setup-gcp-wif.sh YOUR_TEST_PROJECT_ID KoalaOps test-repo

# Add secrets to your repository and test the workflow
```

You're ready to publish! 🚀