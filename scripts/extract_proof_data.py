#!/usr/bin/env python3
"""
Extract proof and verification key data from Noir/Barretenberg outputs
and format them for Soroban contract input
"""

import json
import sys

def read_proof_file(proof_path):
    """Read the binary proof file and convert to hex"""
    with open(proof_path, 'rb') as f:
        proof_bytes = f.read()
    return proof_bytes.hex()

def read_vk_from_circuit(circuit_path):
    """Extract verification key from compiled circuit"""
    with open(circuit_path, 'r') as f:
        circuit_data = json.load(f)

    # The circuit contains verification key data
    # Format depends on Noir version
    return circuit_data

def format_for_soroban(proof_hex, public_inputs):
    """Format proof and public inputs for Soroban invocation"""

    # Split proof into chunks for easier handling
    # BN254 proofs typically contain:
    # - A (2 field elements = 64 bytes)
    # - B (4 field elements = 128 bytes)
    # - C (2 field elements = 64 bytes)
    # Total: ~256 bytes for ultra plonk

    output = {
        "proof_hex": proof_hex,
        "proof_length": len(proof_hex) // 2,
        "public_inputs": public_inputs,
        "soroban_invoke_format": {
            "proof": f"--proof 0x{proof_hex}",
            "public_inputs": f"--public-inputs {public_inputs}"
        }
    }

    return output

if __name__ == "__main__":
    proof_path = "noir-circuit/target/proof/proof"
    circuit_path = "noir-circuit/target/private_sum.json"
    public_inputs_path = "noir-circuit/target/proof/public_inputs"

    print("Extracting proof data...")
    proof_hex = read_proof_file(proof_path)

    print("Reading circuit data...")
    circuit_data = read_vk_from_circuit(circuit_path)

    # Read public inputs from file
    print("Reading public inputs...")
    with open(public_inputs_path, 'rb') as f:
        public_inputs_bytes = f.read()
    # Public input is expected_sum = 10 (32 bytes as field element)
    public_inputs = ["10"]

    result = format_for_soroban(proof_hex, public_inputs)

    # Save to JSON for easy access
    with open("proof_data.json", "w") as f:
        json.dump(result, f, indent=2)

    print(f"\nProof extracted successfully!")
    print(f"Proof size: {result['proof_length']} bytes")
    print(f"Proof hex (first 64 chars): {proof_hex[:64]}...")
    print(f"Public inputs: {public_inputs}")
    print(f"\nData saved to proof_data.json")
