#!/bin/bash
set -e

# Configuration
NETWORK="testnet"
IDENTITY="default"  # Change to your identity name

echo "======================================"
echo "Deploying to Stellar Testnet"
echo "======================================"

# Ensure we're using testnet
stellar network add \
  testnet \
  --rpc-url https://soroban-testnet.stellar.org:443 \
  --network-passphrase "Test SDF Network ; September 2015" \
  2>/dev/null || true

# Check if identity exists
if ! stellar keys ls | grep -q "$IDENTITY"; then
    echo "Identity '$IDENTITY' not found. Creating..."
    stellar keys generate "$IDENTITY"
fi

# Get the account address
ACCOUNT=$(stellar keys address "$IDENTITY")
echo "Deploying from account: $ACCOUNT"

# Fund account (testnet only)
echo "Funding account from friendbot..."
curl -X POST "https://friendbot.stellar.org?addr=$ACCOUNT" || true
sleep 2

# Build if not already built
if [ ! -f "soroban-verifier/target/wasm32-unknown-unknown/release/noir_verifier.wasm" ]; then
    echo "Contract not built. Building..."
    ../scripts/build_soroban.sh
fi

WASM_FILE="soroban-verifier/target/wasm32-unknown-unknown/release/noir_verifier.wasm"
if [ -f "soroban-verifier/target/wasm32-unknown-unknown/release/noir_verifier_optimized.wasm" ]; then
    WASM_FILE="soroban-verifier/target/wasm32-unknown-unknown/release/noir_verifier_optimized.wasm"
fi

# Deploy contract
echo "Deploying contract..."
CONTRACT_ID=$(stellar contract deploy \
  --wasm "$WASM_FILE" \
  --source-account "$IDENTITY" \
  --network testnet)

echo ""
echo "======================================"
echo "Deployment Successful!"
echo "======================================"
echo "Contract ID: $CONTRACT_ID"
echo ""

# Save contract ID for later use
echo "$CONTRACT_ID" > contract_id.txt
echo "Contract ID saved to contract_id.txt"
echo ""

# Initialize contract with verification key
echo "======================================"
echo "Initializing Contract"
echo "======================================"

# For this demo, we'll use a placeholder VK
# In production, extract this from noir-circuit/contract/plonk_vk.sol
# or from the compiled circuit JSON

# Create a dummy VK for initialization (128 bytes = 256 hex chars)
# stellar CLI expects hex without 0x prefix for Bytes type
VK_HEX=$(printf '01%.0s' {1..256})

echo "Initializing with verification key..."
stellar contract invoke \
  --id "$CONTRACT_ID" \
  --source-account "$IDENTITY" \
  --network testnet \
  -- \
  initialize \
  --vk_data "$VK_HEX"

echo ""
echo "Contract initialized successfully!"
echo ""
echo "Next: Verify a proof using scripts/verify_proof.sh"
