#!/bin/bash
set -e

echo "======================================"
echo "Building Soroban Verifier Contract"
echo "======================================"

cd soroban-verifier

# Build optimized WASM using stellar CLI
echo "Building contract with stellar CLI..."
stellar contract build

# stellar contract build automatically optimizes and outputs to target/wasm32-unknown-unknown/release/
WASM_FILE="target/wasm32-unknown-unknown/release/noir_verifier.wasm"

# Get WASM size
if [ -f "$WASM_FILE" ]; then
    WASM_SIZE=$(wc -c < "$WASM_FILE")
    echo ""
    echo "======================================"
    echo "Build Complete!"
    echo "======================================"
    echo "WASM file: $WASM_FILE"
    echo "Size: $WASM_SIZE bytes"
    echo ""
    echo "Next: Deploy to Stellar testnet"
else
    echo "Error: WASM file not found at $WASM_FILE"
    exit 1
fi
