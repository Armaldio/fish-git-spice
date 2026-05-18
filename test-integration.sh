#!/usr/bin/env bash
set -e

# Setup PATH to include local Go bin directory where git-spice and git-spice-status are installed
export PATH="$HOME/go/bin:$PATH"
export GIT_EDITOR=true
export EDITOR=true

echo "=== Starting Integration Test ==="

# Resolve current script directory dynamically
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="${SCRIPT_DIR}/temp-test-repo"
rm -rf "$REPO_DIR"
mkdir -p "$REPO_DIR"
cd "$REPO_DIR"

echo "1. Initializing Git repository..."
git init -b main
git config user.name "Test User"
git config user.email "test@example.com"

# git-spice needs a repository with at least one commit
echo "Initial commit" > README.md
git add README.md
git commit -m "Initial commit"

# Initialize git-spice
echo "2. Initializing git-spice config..."
# git-spice uses trunk configuration to recognize root
git config spice.trunk "main"

echo "3. Creating stacked branches using git-spice..."
# Create branch-a on main
git-spice branch create branch-a -m "feat: add A"

# Create branch-b on branch-a
git-spice branch create branch-b -m "feat: add B"

# Create branch-c on branch-b
git-spice branch create branch-c -m "feat: add C"

echo "4. Testing git-spice-status on 'branch-c' (Level 3 of 3)..."
status_c=$(git-spice-status)
echo "Got prompt status: '$status_c'"
if [ "$status_c" != "🌶️ [3/3]" ]; then
    echo "ERROR: Expected '🌶️ [3/3]', got '$status_c'"
    exit 1
fi

echo "5. Testing git-spice-status on 'branch-b' (Level 2 of 3)..."
git checkout branch-b
status_b=$(git-spice-status)
echo "Got prompt status: '$status_b'"
if [ "$status_b" != "🌶️ [2/3]" ]; then
    echo "ERROR: Expected '🌶️ [2/3]', got '$status_b'"
    exit 1
fi

echo "6. Testing git-spice-status on 'branch-a' (Level 1 of 3)..."
git checkout branch-a
status_a=$(git-spice-status)
echo "Got prompt status: '$status_a'"
if [ "$status_a" != "🌶️ [1/3]" ]; then
    echo "ERROR: Expected '🌶️ [1/3]', got '$status_a'"
    exit 1
fi

echo "7. Testing git-spice-status on untracked 'main' branch..."
git checkout main
status_main=$(git-spice-status)
echo "Got prompt status: '$status_main'"
if [ "$status_main" != "" ]; then
    echo "ERROR: Expected silent empty output on untracked branch, got '$status_main'"
    exit 1
fi

echo "8. Testing raw JSON output on 'branch-b'..."
git checkout branch-b
json_out=$(git-spice-status --json)
echo "Got JSON: $json_out"

# Clean up
cd ..
rm -rf "$REPO_DIR"

echo "=== Integration Test PASSED Successfully! ==="
