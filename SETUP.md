# GCP Workload Identity Federation Setup Guide

This guide walks you through setting up the GCP infrastructure required for the GCP Workload Identity Federation Action.

## Prerequisites

- Google Cloud SDK (`gcloud`) installed and configured
- A GCP project where you want to enable WIF authentication
- Appropriate permissions to create IAM resources

## Quick Setup

### 1. Set Environment Variables

```bash
export PROJECT_ID="your-project-id"
export GITHUB_ORG="your-github-org"
export GITHUB_REPO="your-repo-name"
export SERVICE_ACCOUNT_NAME="gh-deploy"

# Get project number
export PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format="value(projectNumber)")
echo "Project Number: $PROJECT_NUMBER"
```

### 2. Enable Required APIs

```bash
gcloud services enable \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  container.googleapis.com \
  artifactregistry.googleapis.com \
  run.googleapis.com \
  cloudbuild.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  --project=$PROJECT_ID
```

### 3. Create Workload Identity Pool

```bash
gcloud iam workload-identity-pools create "gh-pool-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global" \
  --display-name="GitHub Actions Pool for $PROJECT_ID"
```

### 4. Create OIDC Provider

```bash
gcloud iam workload-identity-pools providers create-oidc "gh-prov-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global" \
  --workload-identity-pool="gh-pool-${PROJECT_ID}-v1" \
  --display-name="GitHub Provider" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner,attribute.actor=assertion.actor" \
  --issuer-uri="https://token.actions.githubusercontent.com"
```

### 5. Create Service Account

```bash
gcloud iam service-accounts create $SERVICE_ACCOUNT_NAME \
  --project="$PROJECT_ID" \
  --display-name="GitHub Actions Deployer" \
  --description="Service account for GitHub Actions CI/CD"
```

### 6. Grant IAM Roles

#### Basic Roles (adjust based on your needs)

```bash
# Container and Kubernetes permissions
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/container.developer"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/container.clusterViewer"

# Artifact Registry permissions
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/artifactregistry.writer"

# Storage permissions
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/storage.admin"

# Cloud Build permissions
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/cloudbuild.builds.editor"

# Cloud Run permissions (optional)
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/run.admin"

# Logging and monitoring (optional)
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/logging.logWriter"

gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/monitoring.metricWriter"
```

### 7. Bind GitHub Identity to Service Account

#### Option A: Specific Repository (Recommended)

```bash
# Workload Identity User binding
gcloud iam service-accounts add-iam-policy-binding \
  "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/attribute.repository/${GITHUB_ORG}/${GITHUB_REPO}"

# Service Account Token Creator binding
gcloud iam service-accounts add-iam-policy-binding \
  "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/iam.serviceAccountTokenCreator" \
  --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/attribute.repository/${GITHUB_ORG}/${GITHUB_REPO}"
```

#### Option B: Organization-wide (Less Secure)

```bash
# Workload Identity User binding for entire org
gcloud iam service-accounts add-iam-policy-binding \
  "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/attribute.repository_owner/${GITHUB_ORG}"

# Service Account Token Creator binding for entire org
gcloud iam service-accounts add-iam-policy-binding \
  "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/iam.serviceAccountTokenCreator" \
  --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/attribute.repository_owner/${GITHUB_ORG}"
```

### 8. Get Configuration Values

```bash
echo "=== GitHub Secrets Configuration ==="
echo "GCP_PROJECT_ID: $PROJECT_ID"
echo "GCP_PROJECT_NUMBER: $PROJECT_NUMBER"
echo "GCP_SERVICE_ACCOUNT: ${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
echo ""
echo "=== WIF Provider (for manual configuration) ==="
echo "WIF_PROVIDER: projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/providers/gh-prov-${PROJECT_ID}-v1"
echo ""
echo "=== WIF Pool ==="
echo "WIF_POOL: gh-pool-${PROJECT_ID}-v1"
```

### 9. Configure GitHub Repository

Add these secrets to your GitHub repository:

1. Go to your GitHub repository
2. Navigate to **Settings** → **Secrets and variables** → **Actions**
3. Add the following repository secrets:

| Secret Name | Value |
|-------------|-------|
| `GCP_PROJECT_ID` | Your project ID |
| `GCP_PROJECT_NUMBER` | Your project number |
| `GCP_SERVICE_ACCOUNT` | Service account email |

### 10. Update Your Workflows

Add the required permissions to your workflow:

```yaml
permissions:
  id-token: write   # Required for WIF
  contents: read    # Required for actions/checkout
```

## Automated Setup Script

You can also use the provided setup script:

```bash
# Make the script executable
chmod +x setup-gcp-wif.sh

# Run the setup
./setup-gcp-wif.sh your-project-id your-github-org your-repo-name
```

## Advanced Configuration

### Multiple Environments

Create separate service accounts for different environments:

```bash
# Development environment
export SERVICE_ACCOUNT_NAME="gh-deploy-dev"
export GITHUB_REPO="dev-repo"
# Run steps 5-7 above

# Production environment  
export SERVICE_ACCOUNT_NAME="gh-deploy-prod"
export GITHUB_REPO="prod-repo"
# Run steps 5-7 above
```

### Custom Permissions

Adjust the IAM roles based on your specific needs:

```bash
# Additional roles you might need:

# Compute Engine
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/compute.admin"

# BigQuery
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/bigquery.dataEditor"

# Pub/Sub
gcloud projects add-iam-policy-binding "$PROJECT_ID" \
  --member="serviceAccount:${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
  --role="roles/pubsub.editor"
```

### Multiple Repository Access

To allow access from multiple repositories in the same organization:

```bash
# Add additional repository bindings
for REPO in "repo1" "repo2" "repo3"; do
  gcloud iam service-accounts add-iam-policy-binding \
    "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" \
    --role="roles/iam.workloadIdentityUser" \
    --member="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/gh-pool-${PROJECT_ID}-v1/attribute.repository/${GITHUB_ORG}/${REPO}"
done
```

## Validation

### Test WIF Configuration

```bash
# Verify pool exists
gcloud iam workload-identity-pools describe "gh-pool-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global"

# Verify provider exists
gcloud iam workload-identity-pools providers describe "gh-prov-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global" \
  --workload-identity-pool="gh-pool-${PROJECT_ID}-v1"

# Verify service account exists
gcloud iam service-accounts describe "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
```

### Test GitHub Action

Create a simple test workflow:

```yaml
name: Test GCP WIF
on: workflow_dispatch

jobs:
  test:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read
    
    steps:
      - name: Authenticate to GCP
        uses: your-org/gcp-federation-action@v1
        with:
          gcp_project_id: ${{ secrets.GCP_PROJECT_ID }}
          gcp_project_number: ${{ secrets.GCP_PROJECT_NUMBER }}
          service_account: ${{ secrets.GCP_SERVICE_ACCOUNT }}
      
      - name: Test authentication
        run: |
          gcloud auth list
          gcloud config get-value project
          echo "WIF authentication successful!"
```

## Troubleshooting

### Common Issues

1. **"Pool does not exist" error**
   ```bash
   # Check if pool was created correctly
   gcloud iam workload-identity-pools list --location=global --project=$PROJECT_ID
   ```

2. **"Permission denied" error**
   ```bash
   # Check service account bindings
   gcloud iam service-accounts get-iam-policy "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
   ```

3. **"Invalid project number" error**
   ```bash
   # Verify project number
   gcloud projects describe $PROJECT_ID --format="value(projectNumber)"
   ```

### Cleanup (if needed)

```bash
# Delete service account
gcloud iam service-accounts delete "${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com" --quiet

# Delete WIF provider
gcloud iam workload-identity-pools providers delete "gh-prov-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global" \
  --workload-identity-pool="gh-pool-${PROJECT_ID}-v1" \
  --quiet

# Delete WIF pool
gcloud iam workload-identity-pools delete "gh-pool-${PROJECT_ID}-v1" \
  --project="$PROJECT_ID" \
  --location="global" \
  --quiet
```

## Security Best Practices

1. **Use repository-specific bindings** instead of organization-wide
2. **Follow principle of least privilege** when granting IAM roles
3. **Regularly audit** service account permissions
4. **Monitor** WIF usage through Cloud Logging
5. **Use separate service accounts** for different environments
6. **Avoid** storing service account JSON keys in GitHub secrets

## Cost Considerations

- **Workload Identity Federation**: No additional cost
- **Service Accounts**: No additional cost
- **STS API calls**: Minimal cost (typically < $1/month)
- **IAM operations**: No additional cost for basic operations

This setup eliminates the security risk and management overhead of service account JSON keys.