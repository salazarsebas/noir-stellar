# Quick Start Guide: ZK Proofs on Stellar Testnet

## Prerequisites Check

```bash
# Verify installations
nargo --version        # Noir compiler (1.0.0+ required)
bb --version           # Barretenberg (proof generator)
stellar --version      # Stellar CLI (not soroban-cli!)
rustc --version        # Rust compiler
python3 --version      # Python 3.x

# Setup Stellar identity
stellar keys generate default
stellar keys address default
```

**Tested versions:**
- Noir: 1.0.0-beta.11
- Barretenberg: v0.87.0
- Stellar CLI: 23.1.4
- Rust: 1.89.0

## Complete Workflow (5 Steps)

### Step 1: Build Noir Circuit
```bash
cd noir-stellar
./scripts/build_noir.sh
```
**Expected output**: `target/proof/proof` created (14.6 KB UltraHonk proof)

---

### Step 2: Extract Proof Data
```bash
python3 scripts/extract_proof_data.py
```
**Expected output**: `proof_data.json` created

---

### Step 3: Build Soroban Contract
```bash
./scripts/build_soroban.sh
```
**Expected output**: WASM file ~50-200 KB

---

### Step 4: Deploy to Testnet
```bash
./scripts/deploy_testnet.sh
```
**Expected output**: Contract ID saved to `contract_id.txt`

---

### Step 5: Verify Proof On-Chain
```bash
./scripts/verify_proof.sh
```
**Expected output**: `✓ Proof VERIFIED successfully!`

---

## One-Command Execution

```bash
# Run entire workflow
./scripts/build_noir.sh && \
python3 scripts/extract_proof_data.py && \
./scripts/build_soroban.sh && \
./scripts/deploy_testnet.sh && \
./scripts/verify_proof.sh
```

## File Structure After Execution

```
noir-stellar/
├── contract_id.txt                    # Deployed contract address
├── proof_data.json                    # Extracted proof in hex
├── noir-circuit/
│   ├── proofs/
│   │   └── private_sum.proof         # Generated ZK proof
│   └── target/
│       ├── private_sum.json          # Compiled circuit
│       └── witness.gz                # Witness data
└── soroban-verifier/
    └── target/wasm32-unknown-unknown/release/
        └── noir_verifier.wasm        # Compiled contract
```

## Customization

### Change Private Inputs

Edit `noir-circuit/Prover.toml`:
```toml
x = "4"      # Your secret value
y = "6"      # Your secret value
expected_sum = "10"
```

Then rebuild:
```bash
./scripts/build_noir.sh
python3 scripts/extract_proof_data.py
./scripts/verify_proof.sh
```

### Use Different Stellar Account

```bash
# Create new identity
stellar keys generate my-account

# Update scripts to use new identity
# Edit deploy_testnet.sh and verify_proof.sh:
IDENTITY="my-account"
```

## Troubleshooting

| Issue | Solution |
|-------|----------|
| `nargo: command not found` | Install Noir: `curl -L https://raw.githubusercontent.com/noir-lang/noirup/main/install \| bash && noirup` |
| `stellar: command not found` | Install Stellar CLI: `cargo install --locked stellar-cli --features opt` |
| Contract deployment fails | Fund account: `curl -X POST "https://friendbot.stellar.org?addr=$(stellar keys address default)"` or `stellar keys fund default --network testnet` |
| WASM build fails | Run: `stellar contract build` (handles targets automatically) |
| Proof verification fails | Check proof exists: `ls noir-circuit/target/proof/proof` and ensure hex has no `0x` prefix |

## Next Steps

1. **Read README.md** for detailed explanation of limitations
2. **Modify circuit** in `noir-circuit/src/main.nr` for custom logic
3. **Explore contract** in `soroban-verifier/src/lib.rs` for BN254 implementation notes
4. **Test on mainnet** (requires real XLM for fees)

## Important Notes

⚠️ **This is a MOCK verifier** - full pairing verification is not feasible in Soroban due to computational limits.

✅ **What works**: Proof structure validation, public input checks, on-chain registry

❌ **What doesn't**: Full BN254 pairing cryptographic verification (would require ~10M+ instructions, Soroban limit is ~500k)

See README.md for detailed limitations and production alternatives.
