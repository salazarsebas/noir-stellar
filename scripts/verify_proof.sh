#!/bin/bash
set -e

NETWORK="testnet"
IDENTITY="default"

echo "======================================"
echo "Verifying Proof on Stellar Testnet"
echo "======================================"

# Load contract ID
if [ ! -f "contract_id.txt" ]; then
    echo "Error: contract_id.txt not found. Deploy contract first."
    exit 1
fi

CONTRACT_ID=$(cat contract_id.txt)
echo "Contract ID: $CONTRACT_ID"
echo ""

# Load proof data
if [ ! -f "proof_data.json" ]; then
    echo "Error: proof_data.json not found. Generate proof first."
    echo "Run: ./scripts/build_noir.sh && python3 ./scripts/extract_proof_data.py"
    exit 1
fi

# Extract proof hex from JSON
# stellar CLI expects hex without 0x prefix for Bytes type
PROOF_HEX=$(python3 -c "import json; print(json.load(open('proof_data.json'))['proof_hex'])")
PROOF_LENGTH=$(python3 -c "import json; print(json.load(open('proof_data.json'))['proof_length'])")

echo "Proof loaded:"
echo "  Length: $PROOF_LENGTH bytes"
echo "  Hex (first 64 chars): ${PROOF_HEX:0:64}..."
echo ""

# Invoke verification
echo "Invoking verify_proof..."
echo ""

RESULT=$(stellar contract invoke \
  --id "$CONTRACT_ID" \
  --source-account "$IDENTITY" \
  --network testnet \
  -- \
  verify_proof \
  --proof_data "$PROOF_HEX" \
  --public_inputs '[10]')

echo ""
echo "======================================"
echo "Verification Result"
echo "======================================"
echo "$RESULT"
echo ""

if [ "$RESULT" = "true" ]; then
    echo "✓ Proof VERIFIED successfully!"
    echo ""
    echo "Note: This is a mock verification due to Soroban limitations."
    echo "See contract code for details on pairing implementation challenges."
else
    echo "✗ Proof verification FAILED"
fi

echo ""
echo "======================================"
echo "Storing Verification Record"
echo "======================================"

# Create proof hash (SHA256 of proof data)
# stellar CLI expects hex without 0x prefix for Bytes type
PROOF_HASH=$(echo -n "$PROOF_HEX" | sha256sum | cut -d' ' -f1)
PROOF_HASH_BYTES="$PROOF_HASH"

echo "Proof hash: $PROOF_HASH"
echo "Storing verification record..."

stellar contract invoke \
  --id "$CONTRACT_ID" \
  --source-account "$IDENTITY" \
  --network testnet \
  -- \
  store_verified_proof \
  --proof_hash "$PROOF_HASH_BYTES"

echo ""
echo "Verification record stored on-chain!"
echo ""

# Verify storage
echo "Checking if proof is recorded..."
IS_VERIFIED=$(stellar contract invoke \
  --id "$CONTRACT_ID" \
  --source-account "$IDENTITY" \
  --network testnet \
  -- \
  is_proof_verified \
  --proof_hash "$PROOF_HASH_BYTES")

echo "Is proof verified in contract storage? $IS_VERIFIED"
echo ""
echo "Complete!"
