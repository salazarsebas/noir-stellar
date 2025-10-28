# Commands Cheatsheet - Noir on Stellar

Quick reference for all commands used in this project.

## Setup Commands

### Install Dependencies
```bash
# Install Noir
curl -L https://raw.githubusercontent.com/noir-lang/noirup/main/install | bash
noirup

# Install Soroban CLI
cargo install --locked soroban-cli --features opt

# Add WASM target for Rust
rustup target add wasm32-unknown-unknown

# Install wasm-opt (optional, for optimization)
brew install binaryen  # macOS
# or
apt-get install binaryen  # Linux
```

### Configure Stellar Account
```bash
# Generate identity
soroban config identity generate default

# View identity address
soroban config identity address default

# Fund testnet account
curl -X POST "https://friendbot.stellar.org?addr=$(soroban config identity address default)"

# Configure testnet network
soroban config network add \
  --global testnet \
  --rpc-url https://soroban-testnet.stellar.org:443 \
  --network-passphrase "Test SDF Network ; September 2015"
```

## Noir Circuit Commands

### Circuit Development
```bash
cd noir-circuit

# Create new Noir project
nargo new my_circuit

# Check Noir installation
nargo --version

# Check circuit syntax
nargo check

# Compile circuit to R1CS
nargo compile

# Show circuit info
nargo info
```

### Proof Generation
```bash
# Execute circuit with Prover.toml inputs (generates witness)
nargo execute witness

# Generate proof from witness
nargo prove

# Verify proof locally
nargo verify

# Generate Solidity verifier (for reference)
nargo codegen-verifier
```

### Advanced Noir
```bash
# Test circuit
nargo test

# Format code
nargo fmt

# Run with custom backend
nargo prove --backend-path /path/to/barretenberg

# Execute with custom witness name
nargo execute my_witness

# Prove with specific witness
nargo prove --witness-name my_witness
```

## Soroban Contract Commands

### Building
```bash
cd soroban-verifier

# Build contract
cargo build --target wasm32-unknown-unknown --release

# Build with specific profile
cargo build --target wasm32-unknown-unknown --profile release-with-logs

# Clean build artifacts
cargo clean

# Check contract code
cargo check

# Run tests
cargo test

# Optimize WASM
wasm-opt -Oz \
  target/wasm32-unknown-unknown/release/noir_verifier.wasm \
  -o target/wasm32-unknown-unknown/release/noir_verifier_optimized.wasm
```

### Deployment
```bash
# Deploy contract to testnet
soroban contract deploy \
  --wasm target/wasm32-unknown-unknown/release/noir_verifier.wasm \
  --source default \
  --network testnet

# Deploy and save contract ID
CONTRACT_ID=$(soroban contract deploy \
  --wasm target/wasm32-unknown-unknown/release/noir_verifier.wasm \
  --source default \
  --network testnet)
echo $CONTRACT_ID

# Install contract (without instantiation)
soroban contract install \
  --wasm target/wasm32-unknown-unknown/release/noir_verifier.wasm \
  --source default \
  --network testnet
```

### Contract Interaction
```bash
# Initialize contract
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  -- \
  initialize \
  --vk_data <VK_HEX>

# Verify proof
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  -- \
  verify_proof \
  --proof_data <PROOF_HEX> \
  --public_inputs '{"values":[10]}'

# Get verification key
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  -- \
  get_vk

# Store verified proof
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  -- \
  store_verified_proof \
  --proof_hash <HASH_HEX>

# Check if proof verified
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  -- \
  is_proof_verified \
  --proof_hash <HASH_HEX>
```

### Contract Inspection
```bash
# Read contract WASM
soroban contract fetch \
  --id <CONTRACT_ID> \
  --network testnet \
  --out-file fetched_contract.wasm

# Inspect contract metadata
soroban contract inspect \
  --wasm target/wasm32-unknown-unknown/release/noir_verifier.wasm

# Get contract footprint
soroban contract footprint \
  --id <CONTRACT_ID> \
  --network testnet

# Simulate invocation (dry run)
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  --simulate \
  -- \
  verify_proof \
  --proof_data <PROOF_HEX> \
  --public_inputs '{"values":[10]}'
```

## Network Management

### Network Configuration
```bash
# List configured networks
soroban config network ls

# Add network
soroban config network add \
  --global <NETWORK_NAME> \
  --rpc-url <RPC_URL> \
  --network-passphrase <PASSPHRASE>

# Remove network
soroban config network rm <NETWORK_NAME>

# Set default network
soroban config network use <NETWORK_NAME>
```

### Network Info
```bash
# Get current network
soroban config network ls | grep "*"

# Test RPC connection
curl -X POST https://soroban-testnet.stellar.org:443 \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"getHealth","id":1}'

# Check account on network
soroban contract invoke \
  --id <CONTRACT_ID> \
  --network testnet \
  -- \
  --help
```

## Identity Management

```bash
# Generate new identity
soroban config identity generate <NAME>

# List all identities
soroban config identity ls

# Show identity address
soroban config identity address <NAME>

# Show identity secret
soroban config identity show <NAME>

# Remove identity
soroban config identity rm <NAME>

# Import identity from secret
soroban config identity add <NAME> --secret-key <SECRET>

# Fund testnet account
soroban config identity fund <NAME> --network testnet
```

## Debugging Commands

### Noir Debugging
```bash
# Run with verbose output
nargo compile --verbose

# Show constraint count
nargo info --print-acir

# Debug witness generation
nargo execute --show-output

# Check for unused variables
nargo check --deny-warnings

# Profile compilation
nargo compile --profile
```

### Soroban Debugging
```bash
# Build with debug info
cargo build --target wasm32-unknown-unknown --release-with-logs

# Show detailed error
soroban contract invoke \
  --id <CONTRACT_ID> \
  --source default \
  --network testnet \
  --verbose \
  -- \
  verify_proof \
  --proof_data <PROOF_HEX> \
  --public_inputs '{"values":[10]}'

# Check WASM size
wasm-opt --version
ls -lh target/wasm32-unknown-unknown/release/*.wasm

# Analyze WASM
wasm-objdump -x target/wasm32-unknown-unknown/release/noir_verifier.wasm

# Estimate contract cost
soroban contract invoke \
  --id <CONTRACT_ID> \
  --network testnet \
  --fee 1000000 \
  -- \
  verify_proof \
  --proof_data <PROOF_HEX> \
  --public_inputs '{"values":[10]}'
```

## Data Extraction & Formatting

### Proof Data
```bash
# Convert proof to hex
xxd -p noir-circuit/proofs/private_sum.proof | tr -d '\n'

# Get proof size
wc -c < noir-circuit/proofs/private_sum.proof

# SHA256 hash of proof
sha256sum noir-circuit/proofs/private_sum.proof

# Base64 encode proof
base64 noir-circuit/proofs/private_sum.proof
```

### JSON Processing
```bash
# Pretty print proof data
cat proof_data.json | python3 -m json.tool

# Extract proof hex
python3 -c "import json; print(json.load(open('proof_data.json'))['proof_hex'])"

# Extract proof length
python3 -c "import json; print(json.load(open('proof_data.json'))['proof_length'])"

# Validate JSON
python3 -m json.tool proof_data.json > /dev/null && echo "Valid JSON"
```

## Complete Workflows

### Full Build & Deploy
```bash
# From project root
./scripts/build_noir.sh && \
python3 scripts/extract_proof_data.py && \
./scripts/build_soroban.sh && \
./scripts/deploy_testnet.sh && \
./scripts/verify_proof.sh
```

### Rebuild Circuit Only
```bash
cd noir-circuit
nargo clean
nargo compile
nargo execute witness
nargo prove
cd ..
python3 scripts/extract_proof_data.py
```

### Rebuild Contract Only
```bash
cd soroban-verifier
cargo clean
cargo build --target wasm32-unknown-unknown --release
cd ..
```

### Update & Redeploy
```bash
# Update circuit inputs
vim noir-circuit/Prover.toml

# Rebuild proof
cd noir-circuit && nargo prove && cd ..

# Extract data
python3 scripts/extract_proof_data.py

# Verify with existing contract
./scripts/verify_proof.sh
```

## Monitoring & Logs

### View Transaction
```bash
# Get recent transactions
soroban events \
  --id <CONTRACT_ID> \
  --network testnet \
  --start-ledger <LEDGER_NUM>

# Watch for new transactions
watch -n 5 'soroban events --id <CONTRACT_ID> --network testnet --count 10'
```

### Check Balances
```bash
# Check XLM balance
stellar-cli account show $(soroban config identity address default)

# Check contract balance (if applicable)
soroban contract invoke \
  --id <CONTRACT_ID> \
  --network testnet \
  -- \
  balance \
  --address $(soroban config identity address default)
```

## Environment Variables

```bash
# Set default identity
export SOROBAN_IDENTITY=default

# Set default network
export SOROBAN_NETWORK=testnet

# Set RPC URL
export SOROBAN_RPC_URL=https://soroban-testnet.stellar.org:443

# Use in commands
soroban contract deploy \
  --wasm contract.wasm \
  --source $SOROBAN_IDENTITY \
  --network $SOROBAN_NETWORK
```

## Useful Aliases

Add to `~/.bashrc` or `~/.zshrc`:

```bash
# Soroban aliases
alias sb='soroban'
alias sbc='soroban contract'
alias sbi='soroban contract invoke'
alias sbd='soroban contract deploy'
alias sbcfg='soroban config'

# Noir aliases
alias nc='nargo compile'
alias np='nargo prove'
alias nv='nargo verify'
alias nt='nargo test'

# Project specific
alias noir-build='cd noir-circuit && nargo compile && nargo prove && cd ..'
alias soroban-build='cd soroban-verifier && cargo build --target wasm32-unknown-unknown --release && cd ..'

# Combined
alias full-build='./scripts/build_noir.sh && python3 scripts/extract_proof_data.py && ./scripts/build_soroban.sh'
```

## Troubleshooting Commands

### Reset Everything
```bash
# Clean Noir build
cd noir-circuit && nargo clean && cd ..

# Clean Rust build
cd soroban-verifier && cargo clean && cd ..

# Remove generated files
rm -f proof_data.json contract_id.txt

# Rebuild from scratch
./scripts/build_noir.sh
```

### Check Versions
```bash
nargo --version
soroban --version
rustc --version
cargo --version
python3 --version
wasm-opt --version
```

### Verify Installation
```bash
# Check Noir works
nargo new test_circuit && cd test_circuit && nargo compile && cd .. && rm -rf test_circuit

# Check Soroban works
soroban config identity address default

# Check network access
curl https://soroban-testnet.stellar.org:443/health
```

## Additional Resources

### Get Help
```bash
# Noir help
nargo --help
nargo compile --help

# Soroban help
soroban --help
soroban contract --help
soroban contract invoke --help

# Cargo help
cargo build --help
```

### Documentation Links
- Noir docs: https://noir-lang.org/docs
- Soroban docs: https://soroban.stellar.org/docs
- Stellar docs: https://developers.stellar.org/docs
- Cargo docs: https://doc.rust-lang.org/cargo/

---

**Pro Tip**: Use `history | grep <command>` to find previously run commands!
