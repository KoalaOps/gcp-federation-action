#!/bin/bash

# GCP Workload Identity Federation Setup Script
# Usage: ./setup-gcp-wif.sh PROJECT_ID GITHUB_ORG GITHUB_REPO [SERVICE_ACCOUNT_NAME]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Check if required arguments are provided
if [ $# -lt 3 ]; then
    print_error "Usage: $0 PROJECT_ID GITHUB_ORG GITHUB_REPO [SERVICE_ACCOUNT_NAME]"
    print_info "Example: $0 my-project-id MyOrg my-repo gh-deploy"
    exit 1
fi

PROJECT_ID="$1"
GITHUB_ORG="$2"
GITHUB_REPO="$3"
SERVICE_ACCOUNT_NAME="${4:-gh-deploy}"

print_info "Setting up GCP Workload Identity Federation..."
print_info "Project ID: $PROJECT_ID"
print_info "GitHub Org: $GITHUB_ORG"
print_info "GitHub Repo: $GITHUB_REPO"
print_info "Service Account: $SERVICE_ACCOUNT_NAME"

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    print_error "gcloud CLI is not installed. Please install it first."
    exit 1
fi

# Check if user is authenticated
if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" | head -1 > /dev/null; then
    print_error "Please authenticate with gcloud first: gcloud auth login"
    exit 1
fi

# Get project number
print_info "Getting project number..."
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format="value(projectNumber)" 2>/dev/null)
if [ -z "$PROJECT_NUMBER" ]; then
    print_error "Could not get project number for $PROJECT_ID. Please check the project ID and your permissions."
    exit 1
fi
print_status "Project Number: $PROJECT_NUMBER"

# Set current project
gcloud config set project "$PROJECT_ID"

print_info "Enabling required APIs..."
gcloud services enable \
  iam.googleapis.com \
  iamcredentials.googleapis.com \
  container.googleapis.com \
  artifactregistry.googleapis.com \
  run.googleapis.com \
  cloudbuild.googleapis.com \
  logging.googleapis.com \
  monitoring.googleapis.com \
  --project="$PROJECT_ID"

print_status "APIs enabled successfully"

# Create Workload Identity Pool
POOL_NAME="gh-pool-${PROJECT_ID}-v1"
print_info "Creating Workload Identity Pool: $POOL_NAME"

if gcloud iam workload-identity-pools describe "$POOL_NAME" --project="$PROJECT_ID" --location="global" &>/dev/null; then
    print_warning "Workload Identity Pool $POOL_NAME already exists"
else
    gcloud iam workload-identity-pools create "$POOL_NAME" \
      --project="$PROJECT_ID" \
      --location="global" \
      --display-name="GitHub Actions Pool for $PROJECT_ID"
    print_status "Workload Identity Pool created successfully"
fi

# Create OIDC Provider
PROVIDER_NAME="gh-prov-${PROJECT_ID}-v1"
print_info "Creating OIDC Provider: $PROVIDER_NAME"

if gcloud iam workload-identity-pools providers describe "$PROVIDER_NAME" \
    --project="$PROJECT_ID" \
    --location="global" \
    --workload-identity-pool="$POOL_NAME" &>/dev/null; then
    print_warning "OIDC Provider $PROVIDER_NAME already exists"
else
    gcloud iam workload-identity-pools providers create-oidc "$PROVIDER_NAME" \
      --project="$PROJECT_ID" \
      --location="global" \
      --workload-identity-pool="$POOL_NAME" \
      --display-name="GitHub Provider" \
      --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner,attribute.actor=assertion.actor" \
      --issuer-uri="https://token.actions.githubusercontent.com"
    print_status "OIDC Provider created successfully"
fi

# Create Service Account
SERVICE_ACCOUNT_EMAIL="${SERVICE_ACCOUNT_NAME}@${PROJECT_ID}.iam.gserviceaccount.com"
print_info "Creating Service Account: $SERVICE_ACCOUNT_EMAIL"

if gcloud iam service-accounts describe "$SERVICE_ACCOUNT_EMAIL" &>/dev/null; then
    print_warning "Service Account $SERVICE_ACCOUNT_EMAIL already exists"
else
    gcloud iam service-accounts create "$SERVICE_ACCOUNT_NAME" \
      --project="$PROJECT_ID" \
      --display-name="GitHub Actions Deployer" \
      --description="Service account for GitHub Actions CI/CD"
    print_status "Service Account created successfully"
fi

# Grant IAM roles
print_info "Granting IAM roles to service account..."

ROLES=(
    "roles/container.developer"
    "roles/container.clusterViewer"
    "roles/artifactregistry.writer"
    "roles/storage.admin"
    "roles/cloudbuild.builds.editor"
    "roles/run.admin"
    "roles/logging.logWriter"
    "roles/monitoring.metricWriter"
)

for role in "${ROLES[@]}"; do
    print_info "Granting role: $role"
    gcloud projects add-iam-policy-binding "$PROJECT_ID" \
      --member="serviceAccount:$SERVICE_ACCOUNT_EMAIL" \
      --role="$role" \
      --quiet
done

print_status "IAM roles granted successfully"

# Bind GitHub identity to service account
print_info "Binding GitHub identity to service account..."

PRINCIPAL_SET="principalSet://iam.googleapis.com/projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_NAME}/attribute.repository/${GITHUB_ORG}/${GITHUB_REPO}"

# Workload Identity User binding
gcloud iam service-accounts add-iam-policy-binding "$SERVICE_ACCOUNT_EMAIL" \
  --role="roles/iam.workloadIdentityUser" \
  --member="$PRINCIPAL_SET" \
  --quiet

# Service Account Token Creator binding
gcloud iam service-accounts add-iam-policy-binding "$SERVICE_ACCOUNT_EMAIL" \
  --role="roles/iam.serviceAccountTokenCreator" \
  --member="$PRINCIPAL_SET" \
  --quiet

print_status "GitHub identity binding completed"

# Output configuration
print_status "Setup completed successfully!"
echo ""
echo "📋 Configuration Summary:"
echo "========================="
echo "Project ID: $PROJECT_ID"
echo "Project Number: $PROJECT_NUMBER"
echo "Service Account: $SERVICE_ACCOUNT_EMAIL"
echo "WIF Pool: $POOL_NAME"
echo "WIF Provider: projects/${PROJECT_NUMBER}/locations/global/workloadIdentityPools/${POOL_NAME}/providers/${PROVIDER_NAME}"
echo "GitHub Repo: ${GITHUB_ORG}/${GITHUB_REPO}"
echo ""
echo "🔑 GitHub Secrets to Add:"
echo "=========================="
echo "GCP_PROJECT_ID: $PROJECT_ID"
echo "GCP_PROJECT_NUMBER: $PROJECT_NUMBER" 
echo "GCP_SERVICE_ACCOUNT: $SERVICE_ACCOUNT_EMAIL"
echo ""
echo "📝 Next Steps:"
echo "==============="
echo "1. Add the above secrets to your GitHub repository"
echo "2. Update your workflow to include the required permissions:"
echo "   permissions:"
echo "     id-token: write"
echo "     contents: read"
echo "3. Use the GCP Federation Action in your workflow"
echo ""
print_status "You're all set! 🚀"