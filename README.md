# GCP Workload Identity Federation

A GitHub Action to authenticate to Google Cloud Platform (GCP) using Workload Identity Federation, with optional Artifact Registry authentication and GKE cluster setup.

## Features

- 🔐 **Secure Authentication**: Uses Workload Identity Federation for keyless authentication to GCP
- 🐳 **Artifact Registry Integration**: Optional Docker authentication to Google Artifact Registry
- ☸️ **GKE Support**: Optional kubectl context setup for GKE clusters
- ⚡ **Flexible**: Enable only the features you need
- 🛡️ **No Long-lived Keys**: Eliminates the need for service account JSON keys in secrets
- 🔄 **Legacy Support**: Falls back to legacy JSON authentication when needed

## Prerequisites

Before using this action, you need to set up the GCP Workload Identity Federation infrastructure. See the [Setup Guide](#setup-guide) below.

## Usage

### Basic Usage (GCP Authentication Only)

```yaml
name: Deploy to GCP
on: [push]

jobs:
  deploy:
    runs-on: ubuntu-latest
    permissions:
      id-token: write   # Required for WIF
      contents: read    # Required for actions/checkout
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Authenticate to GCP
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: my-project-id
          gcp_project_number: 123456789012
          service_account: deploy@my-project-id.iam.gserviceaccount.com
      
      - name: Run gcloud command
        run: gcloud compute instances list
```

### Artifact Registry Example

```yaml
name: Build and Push to Artifact Registry
on: [push]

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Authenticate to GCP and Artifact Registry
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: my-project-id
          gcp_project_number: 123456789012
          service_account: deploy@my-project-id.iam.gserviceaccount.com
          enable_artifact_registry: true
          artifact_registry_location: us-central1
      
      - name: Build and push Docker image
        run: |
          docker build -t my-app .
          docker tag my-app:latest us-central1-docker.pkg.dev/my-project-id/my-repo/my-app:latest
          docker push us-central1-docker.pkg.dev/my-project-id/my-repo/my-app:latest
```

### GKE Deployment Example

```yaml
name: Deploy to GKE
on: [push]

jobs:
  deploy:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Authenticate to GCP and GKE
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: my-project-id
          gcp_project_number: 123456789012
          service_account: deploy@my-project-id.iam.gserviceaccount.com
          enable_gke_auth: true
          gke_cluster_name: production-cluster
          gke_cluster_location: us-central1-a
      
      - name: Deploy to Kubernetes
        run: |
          kubectl apply -f k8s/deployment.yaml
          kubectl rollout status deployment/my-app
```

### Complete Example (Artifact Registry + GKE)

```yaml
name: Build and Deploy
on: [push]

jobs:
  build-and-deploy:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Authenticate to GCP, Artifact Registry, and GKE
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: my-project-id
          gcp_project_number: 123456789012
          service_account: deploy@my-project-id.iam.gserviceaccount.com
          enable_artifact_registry: true
          artifact_registry_location: us-central1
          enable_gke_auth: true
          gke_cluster_name: production-cluster
          gke_cluster_location: us-central1-a
      
      - name: Build and push to Artifact Registry
        run: |
          docker build -t my-app .
          docker tag my-app:latest us-central1-docker.pkg.dev/my-project-id/my-repo/my-app:${{ github.sha }}
          docker push us-central1-docker.pkg.dev/my-project-id/my-repo/my-app:${{ github.sha }}
      
      - name: Deploy to GKE
        run: |
          kubectl set image deployment/my-app \
            container=us-central1-docker.pkg.dev/my-project-id/my-repo/my-app:${{ github.sha }}
          kubectl rollout status deployment/my-app
```

### Legacy Authentication (Service Account JSON)

```yaml
name: Deploy with Legacy Auth
on: [push]

jobs:
  deploy:
    runs-on: ubuntu-latest
    
    steps:
      - uses: actions/checkout@v4
      
      - name: Authenticate to GCP (Legacy)
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: my-project-id
          service_account: ${{ secrets.GCP_SA_KEY }}  # JSON key
          enable_artifact_registry: true
          artifact_registry_location: us-central1
```

## Inputs

| Input | Description | Required | Default |
|-------|-------------|----------|---------|
| `gcp_project_id` | GCP project ID | ✅ | - |
| `gcp_project_number` | GCP project number (required for WIF) | ❌ | - |
| `workload_identity_pool` | WIF pool name (auto-generated if not provided) | ❌ | `gh-pool-{project_id}-v1` |
| `workload_identity_provider` | WIF provider ID (auto-generated if not provided) | ❌ | Auto-generated |
| `service_account` | Service account email (WIF) or JSON (legacy) | ✅ | - |
| `enable_artifact_registry` | Enable Docker authentication to Artifact Registry | ❌ | `false` |
| `artifact_registry_location` | Artifact Registry location (required if enabled) | ❌ | - |
| `enable_gke_auth` | Enable GKE cluster authentication | ❌ | `false` |
| `gke_cluster_name` | GKE cluster name (required if GKE auth enabled) | ❌ | - |
| `gke_cluster_location` | GKE cluster location (required if GKE auth enabled) | ❌ | - |

## Setup Guide

### 1. Enable Required APIs

```bash
gcloud services enable \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  container.googleapis.com \
  artifactregistry.googleapis.com \
  run.googleapis.com \
  cloudbuild.googleapis.com
```

### 2. Create Workload Identity Pool

```bash
gcloud iam workload-identity-pools create "gh-pool-my-project-v1" \
  --project="my-project-id" \
  --location="global" \
  --display-name="GitHub Actions Pool"
```

### 3. Create OIDC Provider

```bash
gcloud iam workload-identity-pools providers create-oidc "gh-prov-my-project-v1" \
  --project="my-project-id" \
  --location="global" \
  --workload-identity-pool="gh-pool-my-project-v1" \
  --display-name="GitHub Provider" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner,attribute.actor=assertion.actor" \
  --issuer-uri="https://token.actions.githubusercontent.com"
```

### 4. Create Service Account

```bash
gcloud iam service-accounts create gh-deploy \
  --project="my-project-id" \
  --display-name="GitHub Actions Deploy"
```

### 5. Grant Permissions

```bash
# Basic permissions
gcloud projects add-iam-policy-binding "my-project-id" \
  --member="serviceAccount:gh-deploy@my-project-id.iam.gserviceaccount.com" \
  --role="roles/container.developer"

gcloud projects add-iam-policy-binding "my-project-id" \
  --member="serviceAccount:gh-deploy@my-project-id.iam.gserviceaccount.com" \
  --role="roles/artifactregistry.writer"

# Add more roles as needed for your use case
```

### 6. Bind GitHub Identity to Service Account

Get your project number:
```bash
gcloud projects describe my-project-id --format="value(projectNumber)"
```

Bind for specific repository (recommended):
```bash
gcloud iam service-accounts add-iam-policy-binding gh-deploy@my-project-id.iam.gserviceaccount.com \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/gh-pool-my-project-v1/attribute.repository/your-org/your-repo"

gcloud iam service-accounts add-iam-policy-binding gh-deploy@my-project-id.iam.gserviceaccount.com \
  --role="roles/iam.serviceAccountTokenCreator" \
  --member="principalSet://iam.googleapis.com/projects/PROJECT_NUMBER/locations/global/workloadIdentityPools/gh-pool-my-project-v1/attribute.repository/your-org/your-repo"
```

### 7. Configure GitHub Secrets

Add these secrets to your GitHub repository:

- `GCP_PROJECT_ID`: Your GCP project ID
- `GCP_PROJECT_NUMBER`: Your GCP project number
- `GCP_SERVICE_ACCOUNT`: Service account email (e.g., `gh-deploy@my-project-id.iam.gserviceaccount.com`)

### 8. Update Workflow Permissions

Ensure your workflow has the required permissions:

```yaml
permissions:
  id-token: write   # Required for WIF
  contents: read    # Required for actions/checkout (if used)
```

## Authentication Methods

### Workload Identity Federation (Recommended)

- **Secure**: No long-lived credentials stored in GitHub
- **Scalable**: Easy to manage across multiple repositories
- **Auditable**: Better tracking of access patterns

Requirements:
- Service account email in `service_account` input
- `gcp_project_number` must be provided
- Proper WIF setup (pool, provider, bindings)

### Legacy JSON Authentication

- **Simple**: Works with existing service account keys
- **Limited**: Requires managing and rotating JSON keys
- **Less secure**: Long-lived credentials in GitHub secrets

Requirements:
- Service account JSON in `service_account` input
- No additional WIF setup needed

## Security Features

- **Keyless Authentication**: No service account JSON keys needed with WIF
- **Least Privilege**: Service account with minimal required permissions
- **Repository Scoped**: WIF trust policies restrict access to specific repositories
- **Short-lived Tokens**: WIF tokens are valid only for the duration of the job
- **Automatic Rotation**: No manual key rotation needed

## Troubleshooting

### Common Issues

1. **"permission denied" errors**
   - Verify service account has required IAM roles
   - Check WIF bindings are correct
   - Ensure APIs are enabled

2. **"workload identity pool does not exist"**
   - Verify pool and provider names are correct
   - Check project number is accurate
   - Ensure WIF is properly configured

3. **"invalid service account"**
   - For WIF: Ensure it's an email address format
   - For legacy: Ensure it's valid JSON
   - Check service account exists in the project

4. **Artifact Registry authentication fails**
   - Verify `artifact_registry_location` is correct
   - Check service account has Artifact Registry Writer role
   - Ensure Artifact Registry API is enabled

5. **GKE authentication fails**
   - Verify cluster name and location are correct
   - Check service account has Container Developer role
   - Ensure cluster exists and is accessible

### Debug Mode

Enable debug logging by setting the `ACTIONS_STEP_DEBUG` secret to `true` in your repository.

### Getting the Project Number

```bash
gcloud projects describe PROJECT_ID --format="value(projectNumber)"
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Related Projects

- [google-github-actions/auth](https://github.com/google-github-actions/auth)
- [google-github-actions/setup-gcloud](https://github.com/google-github-actions/setup-gcloud)
- [google-github-actions/get-gke-credentials](https://github.com/google-github-actions/get-gke-credentials)