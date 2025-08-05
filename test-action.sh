#!/bin/bash

# Test script to validate action configuration before publishing
set -e

echo "🔍 Testing GCP Federation Action Configuration..."

# Test 1: Validate action.yaml syntax
echo "📝 Validating action.yaml syntax..."
if ! python3 -c "import yaml; yaml.safe_load(open('action.yaml'))" 2>/dev/null; then
    echo "❌ action.yaml has invalid YAML syntax"
    exit 1
fi
echo "✅ action.yaml syntax is valid"

# Test 2: Check required files
echo "📁 Checking required files..."
REQUIRED_FILES=(
    "action.yaml"
    "README.md"
    "LICENSE"
    "SETUP.md"
    "CONTRIBUTING.md"
    "CHANGELOG.md"
    "setup-gcp-wif.sh"
    ".github/workflows/test.yml"
)

for file in "${REQUIRED_FILES[@]}"; do
    if [[ ! -f "$file" ]]; then
        echo "❌ Missing required file: $file"
        exit 1
    fi
done
echo "✅ All required files present"

# Test 3: Check for placeholder values
echo "🔍 Checking for placeholder values..."
if grep -r "your-org" . --exclude-dir=.git --exclude="test-action.sh" --exclude="PUBLISH.md" >/dev/null 2>&1; then
    echo "❌ Found remaining 'your-org' placeholders:"
    grep -r "your-org" . --exclude-dir=.git --exclude="test-action.sh" --exclude="PUBLISH.md"
    exit 1
fi
echo "✅ No placeholder values found"

# Test 4: Validate action inputs
echo "📋 Validating action inputs..."
if ! grep -q "gcp_project_id:" action.yaml; then
    echo "❌ Missing required input: gcp_project_id"
    exit 1
fi

if ! grep -q "service_account:" action.yaml; then
    echo "❌ Missing required input: service_account"
    exit 1
fi
echo "✅ Required inputs are present"

# Test 5: Check branding section
echo "🎨 Validating branding section..."
if ! grep -A5 "branding:" action.yaml | grep -q "icon:"; then
    echo "❌ Missing branding icon"
    exit 1
fi

if ! grep -A5 "branding:" action.yaml | grep -q "color:"; then
    echo "❌ Missing branding color"
    exit 1
fi
echo "✅ Branding configuration is valid"

echo ""
echo "🚀 All tests passed! Your action is ready for GitHub Marketplace publication."
echo ""
echo "Next steps:"
echo "1. Create repository: https://github.com/KoalaOps/gcp-federation-action"
echo "2. Run: git remote add origin https://github.com/KoalaOps/gcp-federation-action.git"
echo "3. Run: git push -u origin main"
echo "4. Create release tags and publish to marketplace"
echo ""
echo "See PUBLISH.md for detailed instructions."