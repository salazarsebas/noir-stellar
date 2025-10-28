#!/bin/bash
set -e

echo "======================================"
echo "Building Noir Circuit"
echo "======================================"

cd noir-circuit

# Compile the circuit
echo "Compiling circuit..."
nargo compile

# Generate witness from Prover.toml
echo "Generating witness..."
nargo execute

# Generate proof using Barretenberg (bb) - Noir 1.0+ uses standalone bb tool
echo "Generating proof with Barretenberg..."
bb prove -b target/private_sum.json -w target/private_sum.gz -o target/proof

# Generate verification key
echo "Generating verification key..."
bb write_vk -b target/private_sum.json -o target/vk

# Copy public inputs to expected location for verification
cp target/proof/public_inputs target/public_inputs

# Verify proof locally (sanity check)
echo "Verifying proof locally..."
bb verify -k target/vk/vk -p target/proof/proof

echo ""
echo "======================================"
echo "Build Complete!"
echo "======================================"
echo "Generated files:"
echo "  - target/private_sum.json (compiled circuit)"
echo "  - target/private_sum.gz (witness data)"
echo "  - target/proof/proof (ZK proof)"
echo "  - target/proof/public_inputs (public inputs)"
echo "  - target/vk/vk (verification key)"
echo ""
echo "Next: Extract proof and public inputs for Soroban"
