# GitHub Actions CI/CD Workflow

## Overview

This directory contains the GitHub Actions workflow configuration for automatically testing the Noir ZK Proofs on Stellar implementation.

## Workflow: `test.yml`

### Trigger Events
- **Push**: Triggers on pushes to `main` or `develop` branches
- **Pull Request**: Triggers on PRs to `main` or `develop` branches
- **Manual**: Can be triggered manually via GitHub Actions UI

### Jobs

#### 1. `test-noir-circuit`
Tests the Noir circuit compilation and proof generation.

**Steps:**
- Install Noir (v1.0.0-beta.11)
- Install Barretenberg (v0.87.0)
- Check circuit syntax
- Compile circuit
- Generate witness
- Generate proof (~14KB)
- Generate verification key
- Verify proof locally
- Test proof extraction script
- Validate proof data format

**Artifacts:** Circuit JSON, proof, VK, proof_data.json

#### 2. `test-soroban-contract`
Tests the Soroban smart contract build and validation.

**Steps:**
- Setup Rust (1.89.0) with wasm32 target
- Install Soroban CLI (22.6.0)
- Check code formatting
- Run Clippy linter
- Build contract to WASM
- Run unit tests
- Optimize WASM (if possible)
- Generate TypeScript bindings

**Artifacts:** WASM binary (optimized and unoptimized)

#### 3. `integration-test`
Runs the complete end-to-end workflow.

**Steps:**
- Install all dependencies
- Run `build_noir.sh` script
- Run `extract_proof_data.py` script
- Run `build_soroban.sh` script
- Verify all output files exist
- Print size summary

**Validates:** Complete workflow from circuit to contract

#### 4. `test-contract-interface`
Validates the Soroban contract interface.

**Steps:**
- Download contract artifacts
- Inspect contract with Soroban CLI
- Verify required functions exist:
  - `initialize`
  - `verify_proof`
  - `get_vk`
  - `store_verified_proof`
  - `is_proof_verified`

**Validates:** Contract API completeness

#### 5. `summary`
Aggregates results from all test jobs.

**Steps:**
- Check all job results
- Print summary
- Fail if any job failed

## Environment Variables

```yaml
RUST_VERSION: "1.89.0"
NOIR_VERSION: "1.0.0-beta.11"
BB_VERSION: "0.87.0"
SOROBAN_VERSION: "22.6.0"
```

## Caching Strategy

### Noir Cache
- Path: `~/.nargo`, `~/.bb`
- Key: OS + Noir version + BB version
- Speeds up: Noir and Barretenberg installation

### Rust Cache
- Path: `~/.cargo/*`, `soroban-verifier/target/`
- Key: OS + Cargo.lock hash
- Speeds up: Dependency download and compilation

## Expected Results

### Success Criteria

✅ **Noir Circuit Tests**
- Circuit compiles without errors
- Proof generated (10-20 KB)
- Proof verifies locally
- Proof data extracts correctly

✅ **Soroban Contract Tests**
- Contract builds to WASM (<100 KB)
- No format/lint errors
- Unit tests pass
- All required functions present

✅ **Integration Tests**
- Complete workflow executes
- All output files generated
- File sizes are reasonable

### Artifacts Generated

After successful run, the following artifacts are available for 7 days:

**noir-artifacts:**
- `private_sum.json` - Compiled circuit
- `proof` - ZK proof
- `vk` - Verification key
- `proof_data.json` - Formatted proof data

**soroban-artifacts:**
- `noir_verifier.wasm` - Contract WASM
- `noir_verifier_optimized.wasm` - Optimized WASM

## Running Locally

To run the same tests locally:

```bash
# Noir tests
cd noir-circuit
nargo check
nargo compile
nargo execute
bb prove -b target/private_sum.json -w target/private_sum.gz -o target/proof
bb write_vk -b target/private_sum.json -o target/vk
bb verify -k target/vk/vk -p target/proof/proof

# Soroban tests
cd ../soroban-verifier
cargo fmt --check
cargo clippy --target wasm32-unknown-unknown
cargo test
cargo build --target wasm32-unknown-unknown --release

# Integration test
cd ..
./scripts/build_noir.sh
python3 scripts/extract_proof_data.py
./scripts/build_soroban.sh
```

## Debugging Failed Runs

### Check Logs
1. Go to GitHub Actions tab
2. Click on failed run
3. Expand failed job
4. Check step logs

### Common Issues

**Noir installation fails:**
- Check Noir version compatibility
- Verify noirup script accessibility
- Check internet connectivity

**Proof size validation fails:**
- Proof must be 10-20 KB
- UltraHonk proofs are ~14KB
- If size is wrong, check circuit changes

**WASM build fails:**
- Check Rust version (1.89.0 required)
- Verify wasm32-unknown-unknown target installed
- Check Cargo.lock for dependency issues

**Contract function missing:**
- Verify all 5 required functions in lib.rs
- Check function signatures match expected interface
- Ensure #[contractimpl] attribute present

## Performance Benchmarks

Typical execution times on GitHub-hosted runners:

| Job | Duration |
|-----|----------|
| test-noir-circuit | 3-5 minutes |
| test-soroban-contract | 5-8 minutes |
| integration-test | 5-7 minutes |
| test-contract-interface | 1-2 minutes |
| **Total** | **15-25 minutes** |

## Badge

Add this badge to your README:

```markdown
![Tests](https://github.com/YOUR_USERNAME/noir-stellar/actions/workflows/test.yml/badge.svg)
```

## Customization

### Change Versions
Edit environment variables at the top of `test.yml`:

```yaml
env:
  RUST_VERSION: "1.89.0"      # Update Rust version
  NOIR_VERSION: "1.0.0-beta.11"  # Update Noir version
  BB_VERSION: "0.87.0"         # Update Barretenberg version
  SOROBAN_VERSION: "22.6.0"    # Update Soroban CLI version
```

### Add More Tests
Add new steps to existing jobs:

```yaml
- name: Custom test
  run: |
    # Your test commands here
```

### Change Trigger Branches
Modify `on` section:

```yaml
on:
  push:
    branches: [ main, develop, staging ]  # Add branches
```

## Security

**Note**: This workflow does NOT:
- Deploy to testnet/mainnet
- Use any secrets or credentials
- Access external networks (except package downloads)
- Store sensitive data

All tests run in isolated GitHub Actions runners.

## Maintenance

### Regular Updates
- Update versions quarterly
- Test with latest Noir/Soroban releases
- Update Rust toolchain annually

### When to Update
- New Noir version released
- Breaking changes in Soroban
- Security updates for dependencies
- CI/CD platform changes

## Support

For issues with the workflow:
1. Check workflow logs
2. Review this README
3. Check version compatibility
4. Open issue with logs attached

---

**Last Updated**: October 24, 2025
**Workflow Version**: 1.0.0
**Tested On**: GitHub-hosted ubuntu-latest runners
