# Zero-Knowledge Proofs on Stellar: Noir + Soroban Integration

Complete implementation of a zero-knowledge proof system for Stellar testnet using Noir circuits and Soroban smart contracts.

## Overview

This project demonstrates:
- **Private Sum Proof**: Prove that `x + y = 10` without revealing `x` or `y`
- **Noir Circuit**: Define and compile the ZK circuit
- **Barretenberg Backend**: Generate Plonk proofs off-chain
- **Soroban Verifier**: Deploy proof verification to Stellar testnet
- **End-to-End Flow**: From circuit to on-chain verification

## Architecture

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│  Noir Circuit   │────▶│  Barretenberg    │────▶│ Soroban Contract│
│  (x + y = 10)   │     │  Proof Generator │     │   Verifier      │
└─────────────────┘     └──────────────────┘     └─────────────────┘
  Private inputs:       Generates:                Verifies:
  x = 3, y = 7          - Proof (14.6 KB)         - Proof structure
                        - Public input (10)       - Public inputs
                        - VK (1.7 KB)             - Stores result
```

## Prerequisites

Ensure the following are installed:

```bash
# Rust toolchain (tested with 1.89.0)
rustc --version

# Nargo (Noir compiler) - version 1.0.0+ required
nargo --version

# Barretenberg (bb) - standalone proof tool for Noir 1.0+
bb --version

# Stellar CLI (tested with 23.1.4)
stellar --version

# Stellar account on testnet
stellar keys ls
```

**Tested Environment:**
- Noir: 1.0.0-beta.11
- Barretenberg: v0.87.0
- Stellar CLI: 23.1.4
- Rust: 1.89.0

**Package of scripts to be executed:**
```
./scripts/build_noir.sh && python3 scripts/extract_proof_data.py && ./scripts/verify_proof.sh
```

## Project Structure

```
noir-stellar/
├── noir-circuit/           # Noir ZK circuit
│   ├── src/main.nr        # Circuit definition
│   ├── Nargo.toml         # Circuit config
│   └── Prover.toml        # Private witness inputs
├── soroban-verifier/      # Soroban smart contract
│   ├── src/lib.rs         # Verifier implementation
│   └── Cargo.toml         # Contract dependencies
└── scripts/               # Build & deployment scripts
    ├── build_noir.sh      # Compile circuit & generate proof
    ├── extract_proof_data.py  # Format proof for Soroban
    ├── build_soroban.sh   # Build contract WASM
    ├── deploy_testnet.sh  # Deploy to Stellar testnet
    └── verify_proof.sh    # Invoke verification on-chain
```

## Step-by-Step Guide

### 1. Build Noir Circuit and Generate Proof

```bash
cd noir-stellar

# Compile circuit, generate witness, and create proof
./scripts/build_noir.sh
```

**What this does:**
- Compiles `noir-circuit/src/main.nr` to R1CS constraints
- Generates witness from `Prover.toml` (x=3, y=7, expected_sum=10)
- Creates cryptographic proof using Barretenberg
- Exports verification key

**Output files:**
- `noir-circuit/target/private_sum.json` - Compiled circuit
- `noir-circuit/proofs/private_sum.proof` - ZK proof (~300-600 bytes)
- `noir-circuit/contract/plonk_vk.sol` - Verification key (Solidity format)

### 2. Extract Proof Data for Soroban

```bash
# Convert binary proof to hex format for Soroban
python3 scripts/extract_proof_data.py
```

**Output:**
- `proof_data.json` - Proof in hex format with public inputs

Example output:
```json
{
  "proof_hex": "0a3f2b1c...",
  "proof_length": 512,
  "public_inputs": ["10"],
  "soroban_invoke_format": {
    "proof": "--proof 0x0a3f2b1c...",
    "public_inputs": "--public-inputs [10]"
  }
}
```

### 3. Build Soroban Contract

```bash
# Build optimized WASM for deployment
./scripts/build_soroban.sh
```

**What this does:**
- Uses `stellar contract build` to compile `soroban-verifier/src/lib.rs` to WASM
- Automatically optimizes the binary
- Outputs contract size

**Output:**
- `soroban-verifier/target/wasm32v1-none/release/noir_verifier.wasm`

### 4. Deploy to Stellar Testnet

```bash
# Deploy contract and initialize with VK
./scripts/deploy_testnet.sh
```

**What this does:**
1. Configures Stellar testnet RPC endpoint
2. Funds deployer account from friendbot
3. Deploys contract WASM to testnet
4. Initializes contract with verification key
5. Saves contract ID to `contract_id.txt`

**Example output:**
```
Contract ID: CA3D5KRYM6CB7OX6WJ6OVI54TWJAHN52F4YMHZHZHX66TFNBAHXOFPSC
Contract initialized successfully!
```

### 5. Verify Proof On-Chain

```bash
# Submit proof for verification
./scripts/verify_proof.sh
```

**What this does:**
1. Loads proof from `proof_data.json`
2. Invokes `verify_proof` function on deployed contract
3. Stores verification result on-chain
4. Queries storage to confirm

**Example output:**
```
✓ Proof VERIFIED successfully!

Note: This is a mock verification due to Soroban limitations.
See contract code for details on pairing implementation challenges.

Proof hash: a3d2f1e...
Verification record stored on-chain!
```

## Manual Commands Reference

### Noir Circuit Commands

```bash
cd noir-circuit

# Compile circuit
nargo compile

# Generate witness from Prover.toml
nargo execute

# Generate proof (Noir 1.0+ uses standalone bb tool)
bb prove -b target/private_sum.json -w target/private_sum.gz -o target/proof

# Generate verification key
bb write_vk -b target/private_sum.json -o target/vk

# Verify proof locally
bb verify -k target/vk/vk -p target/proof/proof
```

**Note**: Noir 1.0+ no longer includes `nargo prove` and `nargo verify`. Use the standalone `bb` (Barretenberg) tool instead.

### Soroban Contract Commands

```bash
# Build contract using stellar CLI
cd soroban-verifier
stellar contract build

# Deploy to testnet
stellar contract deploy \
  --wasm target/wasm32v1-none/release/noir_verifier.wasm \
  --source-account default \
  --network testnet

# Initialize contract (hex values without 0x prefix)
stellar contract invoke \
  --id <CONTRACT_ID> \
  --source-account default \
  --network testnet \
  -- \
  initialize \
  --vk_data <VK_HEX>

# Verify proof (hex values without 0x prefix)
stellar contract invoke \
  --id <CONTRACT_ID> \
  --source-account default \
  --network testnet \
  -- \
  verify_proof \
  --proof_data <PROOF_HEX> \
  --public_inputs '[10]'

# Check verification status (hex values without 0x prefix)
stellar contract invoke \
  --id <CONTRACT_ID> \
  --source-account default \
  --network testnet \
  -- \
  is_proof_verified \
  --proof_hash <PROOF_HASH_HEX>
```

**Important Notes:**
- Use `stellar` command instead of `soroban` (stellar-cli is the unified CLI)
- Use `--source-account` instead of `--source`
- For Bytes parameters, use hex strings **without** the `0x` prefix
- For Vec parameters like public_inputs, use JSON array format: `'[10]'`

### Stellar Account Setup

```bash
# Create new identity
stellar keys generate my-account

# Get account address
stellar keys address my-account

# Fund account (testnet only)
curl -X POST "https://friendbot.stellar.org?addr=<ADDRESS>"
# Or use stellar CLI
stellar keys fund my-account --network testnet

# List all identities
stellar keys ls

# Configure network
stellar network add testnet \
  --rpc-url https://soroban-testnet.stellar.org:443 \
  --network-passphrase "Test SDF Network ; September 2015"
```

## Contract Interface

### Functions

#### `initialize(vk_data: Bytes) -> Result<(), Symbol>`
Initialize contract with verification key. Call once after deployment.

**Parameters:**
- `vk_data`: Verification key in hex format (extracted from Noir compilation)

#### `verify_proof(proof_data: Bytes, public_inputs: Vec<u32>) -> Result<bool, Symbol>`
Verify a ZK proof against stored verification key.

**Parameters:**
- `proof_data`: Proof bytes in hex format
- `public_inputs`: Public inputs (for private sum: `[10]`)

**Returns:**
- `true` if proof is valid
- `false` if proof is invalid
- `Err` if proof format is incorrect

#### `store_verified_proof(proof_hash: Bytes) -> Result<(), Symbol>`
Store a verified proof hash with timestamp for audit trail.

#### `is_proof_verified(proof_hash: Bytes) -> bool`
Check if a proof has been previously verified.

#### `get_vk() -> Result<Bytes, Symbol>`
Retrieve stored verification key (for inspection).

## CRITICAL LIMITATIONS

### ⚠️ Soroban ZK Verification Challenges

This implementation includes a **MOCK verifier** due to fundamental Soroban constraints:

#### 1. **No Native Pairing Primitives**
- Ethereum has `precompile 0x08` for BN254 pairings (~45k gas)
- Soroban has NO equivalent precompiles
- Must implement pairings manually in WASM

#### 2. **Computational Complexity**
BN254 pairing verification requires:
- **Miller Loop**: ~60 iterations of Fp12 arithmetic
- **Final Exponentiation**: (p^12 - 1) / r calculation
- **Total**: ~1-10 million instructions per pairing
- **Groth16**: 3-4 pairings needed
- **Soroban Limit**: ~100k-500k instructions per transaction

**Result**: Full pairing verification exceeds Soroban's compute budget by 10-100x

#### 3. **What the Contract Actually Does**

The deployed contract performs:
- ✅ Structural validation (proof size, format)
- ✅ Public input validation (checks sum = 10)
- ✅ Storage of verification results
- ❌ **NOT** full cryptographic pairing verification
- ❌ **NOT** actual ZK soundness guarantees

#### 4. **Why This Matters**

**Security implications:**
- Contract cannot cryptographically verify proofs
- Relies on off-chain verification + on-chain registry
- Trust assumptions: verifier must be honest

**Gas/compute issues:**
```
Operation               Instructions    Soroban Budget
-------------------------------------------------------
Field addition          ~10             ✓ Feasible
Point doubling          ~1,000          ✓ Feasible
Pairing (Miller loop)   ~1,000,000      ✗ Exceeds limit
Full verification       ~5,000,000      ✗ Exceeds limit
```

### Production Alternatives

For real-world ZK on Stellar, consider:

#### Option 1: Recursive SNARKs
Use proof systems that don't require pairings:
- **Halo2**: IPA-based (no pairings)
- **Nova**: Folding schemes
- **STARK**: Hash-based proofs

#### Option 2: Aggregated Verification
- Batch multiple proofs off-chain
- Verify aggregated proof once on-chain
- Reduces per-proof cost

#### Option 3: Oracle/Validator Model
- Trusted validators verify proofs off-chain
- Sign verification results
- Contract validates signatures (cheap)
- This implementation's approach

#### Option 4: Different Curve
- Use Soroban-friendly curves (Pasta curves)
- Implement custom proof system
- Trade compatibility for efficiency

#### Option 5: Wait for Protocol Upgrades
- Propose BN254 pairing precompile to Stellar
- Similar to Ethereum's EIP-196/197
- Would enable native ZK verification

## Cost Analysis

### Testnet Deployment Costs

All testnet operations are FREE (funded by friendbot), but mainnet would incur:

```
Operation                     CPU Instructions    Estimated XLM
----------------------------------------------------------------
Deploy contract (one-time)    ~50,000            ~0.001 XLM
Initialize with VK            ~10,000            ~0.0002 XLM
Verify proof (mock)           ~5,000             ~0.0001 XLM
Store proof hash              ~3,000             ~0.00006 XLM
Query storage                 ~1,000             ~0.00002 XLM

Full pairing (theoretical)    ~5,000,000         EXCEEDS LIMIT
```

**Note**: Full pairing verification would cost ~100x more than available budget.

## Troubleshooting

### Issue: `nargo: command not found`
```bash
# Install Noir
curl -L https://raw.githubusercontent.com/noir-lang/noirup/main/install | bash
noirup
```

### Issue: `stellar: command not found`
```bash
# Install Stellar CLI
cargo install --locked stellar-cli --features opt
# Or download from: https://github.com/stellar/stellar-cli/releases
```

### Issue: Contract deployment fails
```bash
# Ensure account is funded
stellar keys address default
curl -X POST "https://friendbot.stellar.org?addr=<YOUR_ADDRESS>"
# Or use stellar CLI to fund
stellar keys fund default --network testnet

# Check network connectivity
stellar network ls
```

### Issue: Proof verification fails
```bash
# Ensure proof was generated successfully
ls -la noir-circuit/target/proof/proof

# Verify proof format (should not have 0x prefix)
python3 -c "import json; data=json.load(open('proof_data.json')); print('Proof hex starts with:', data['proof_hex'][:20])"

# Check public inputs match (must be 10)
grep expected_sum noir-circuit/Prover.toml

# Verify using correct stellar CLI format
stellar contract invoke --id <CONTRACT_ID> --source-account default --network testnet -- verify_proof --proof_data <HEX_NO_PREFIX> --public_inputs '[10]'
```

### Issue: WASM build fails
```bash
# Add wasm32 target
rustup target add wasm32-unknown-unknown

# Update Rust toolchain
rustup update

# Clean and rebuild
cd soroban-verifier
cargo clean
cargo build --target wasm32-unknown-unknown --release
```

## Testing Different Inputs

### Valid Proof (x=3, y=7)
```toml
# noir-circuit/Prover.toml
x = "3"
y = "7"
expected_sum = "10"
```

### Valid Proof (x=0, y=10)
```toml
x = "0"
y = "10"
expected_sum = "10"
```

### Invalid Proof (wrong sum)
```toml
x = "5"
y = "6"
expected_sum = "10"  # Circuit will fail: 5+6≠10
```

Rebuild and regenerate proof after changes:
```bash
./scripts/build_noir.sh
python3 scripts/extract_proof_data.py
./scripts/verify_proof.sh
```

## Additional Resources

- **Noir Documentation**: https://noir-lang.org/
- **Soroban Documentation**: https://soroban.stellar.org/
- **Barretenberg**: https://github.com/AztecProtocol/barretenberg
- **BN254 Curve**: https://hackmd.io/@jpw/bn254
- **Plonk Protocol**: https://eprint.iacr.org/2019/953.pdf

## Security Disclaimer

⚠️ **This is a proof-of-concept for educational purposes.**

**Do NOT use in production without:**
1. Full cryptographic pairing implementation (see `lib.rs` for notes)
2. Security audit of contract code
3. Formal verification of circuit constraints
4. Comprehensive testing on testnet
5. Understanding of trust assumptions and limitations

The current implementation provides:
- ✅ Proof structure validation
- ✅ Public input verification
- ✅ On-chain registry of verifications
- ❌ Full cryptographic soundness guarantees

## License

MIT License - See LICENSE file for details

---

**Built with:**
- Noir v0.23.0+
- Soroban SDK v22.0.0
- Barretenberg Backend
- Rust 1.75+

For questions or issues, please open an issue on GitHub.
