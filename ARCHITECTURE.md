# Architecture: Noir ZK Proofs on Stellar

## System Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                         NOIR ZK PROOF SYSTEM                        │
│                         On Stellar Testnet                          │
└─────────────────────────────────────────────────────────────────────┘

┌───────────────┐       ┌──────────────┐       ┌──────────────────┐
│  1. CIRCUIT   │  ───▶ │  2. PROVER   │  ───▶ │  3. VERIFIER     │
│  DEFINITION   │       │  (Off-chain) │       │  (On-chain)      │
└───────────────┘       └──────────────┘       └──────────────────┘
     Noir                 Barretenberg           Soroban Contract
```

## Detailed Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                          OFF-CHAIN COMPONENTS                           │
└─────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────────┐
│ Step 1: Circuit Definition (Noir)                                   │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌────────────────┐                                                 │
│  │  main.nr       │  Circuit: x + y = expected_sum                  │
│  ├────────────────┤                                                 │
│  │ fn main(       │  Private inputs: x, y                           │
│  │   x: Field,    │  Public input: expected_sum                     │
│  │   y: Field,    │                                                 │
│  │   pub sum: ... │  Constraints:                                   │
│  │ ) {            │  - x + y == expected_sum                        │
│  │   assert(...)  │  - x < 1000000 (range check)                    │
│  │ }              │  - y < 1000000 (range check)                    │
│  └────────────────┘                                                 │
│         │                                                            │
│         │ nargo compile                                             │
│         ▼                                                            │
│  ┌────────────────┐                                                 │
│  │ Circuit JSON   │  R1CS Constraints (~50 KB)                      │
│  │ + VK           │  Verification Key (for verifier)                │
│  └────────────────┘                                                 │
└──────────────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────────────────┐
│ Step 2: Witness Generation                                          │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌────────────────┐                                                 │
│  │ Prover.toml    │  Private witness data                           │
│  ├────────────────┤                                                 │
│  │ x = "3"        │  ◀─── Secret inputs (not revealed)              │
│  │ y = "7"        │                                                 │
│  │ sum = "10"     │  ◀─── Public input                              │
│  └────────────────┘                                                 │
│         │                                                            │
│         │ nargo execute                                             │
│         ▼                                                            │
│  ┌────────────────┐                                                 │
│  │ witness.gz     │  Satisfying assignment to all wires             │
│  └────────────────┘                                                 │
└──────────────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────────────────┐
│ Step 3: Proof Generation (Barretenberg)                             │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌────────────────┐   ┌─────────────────┐                          │
│  │ Circuit        │   │ Witness         │                          │
│  │ (constraints)  │   │ (x=3, y=7)      │                          │
│  └────────┬───────┘   └────────┬────────┘                          │
│           │                     │                                   │
│           └──────────┬──────────┘                                   │
│                      │ nargo prove                                  │
│                      ▼                                               │
│           ┌──────────────────────┐                                  │
│           │  Barretenberg        │                                  │
│           │  Proving System      │                                  │
│           ├──────────────────────┤                                  │
│           │ 1. Setup phase       │                                  │
│           │    (load circuit)    │                                  │
│           │ 2. Witness poly      │   Ultra Plonk Protocol:          │
│           │    commitment        │   - Polynomial commitments       │
│           │ 3. Permutation       │   - Permutation argument         │
│           │    argument          │   - Plookup (lookup tables)      │
│           │ 4. Quotient poly     │   - KZG commitments              │
│           │    computation       │   - BN254 curve operations       │
│           │ 5. Opening proofs    │                                  │
│           │    (KZG)             │   ~10 seconds on modern CPU      │
│           └──────────┬───────────┘                                  │
│                      │                                               │
│                      ▼                                               │
│           ┌──────────────────────┐                                  │
│           │  Proof               │  Components:                     │
│           │  (~512 bytes)        │  - Wire commitments (256 bytes)  │
│           ├──────────────────────┤  - Permutation poly (64 bytes)   │
│           │ 0x4a3f2b1c...        │  - Opening evals (128 bytes)     │
│           │ ...256+ bytes...     │  - Batch proof (64 bytes)        │
│           └──────────────────────┘                                  │
│                      │                                               │
│                      │ extract_proof_data.py                        │
│                      ▼                                               │
│           ┌──────────────────────┐                                  │
│           │  proof_data.json     │                                  │
│           ├──────────────────────┤                                  │
│           │ {                    │                                  │
│           │   "proof_hex": "0x"  │                                  │
│           │   "public_inputs": [ │                                  │
│           │     10               │  ◀─── Only public data           │
│           │   ]                  │       (sum revealed)             │
│           │ }                    │                                  │
│           └──────────────────────┘                                  │
└──────────────────────────────────────────────────────────────────────┘
                           │
                           │ Submit to blockchain
                           ▼

┌─────────────────────────────────────────────────────────────────────────┐
│                          ON-CHAIN COMPONENTS                            │
│                        (Stellar Testnet)                                │
└─────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────────┐
│ Step 4: Contract Deployment                                         │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌────────────────┐                                                 │
│  │ lib.rs         │  Soroban Smart Contract                         │
│  ├────────────────┤                                                 │
│  │ impl Verifier {│  Functions:                                     │
│  │   initialize() │  - Store verification key                       │
│  │   verify_proof │  - Validate proof structure                     │
│  │   store_result │  - Check public inputs                          │
│  │   query_status │  - Record verifications                         │
│  │ }              │  - Query history                                │
│  └────────┬───────┘                                                 │
│           │ cargo build --target wasm32-unknown-unknown             │
│           ▼                                                          │
│  ┌────────────────┐                                                 │
│  │ verifier.wasm  │  Compiled contract (~150 KB)                    │
│  └────────┬───────┘                                                 │
│           │                                                          │
│           │ soroban contract deploy                                 │
│           ▼                                                          │
│  ┌─────────────────────────────────────────────────────┐            │
│  │         Stellar Testnet Ledger                      │            │
│  │  ┌───────────────────────────────────────────────┐  │            │
│  │  │ Contract: CA3D5KRYM6CB7OX6...              │  │            │
│  │  │ WASM: [binary data]                          │  │            │
│  │  │ Storage: { vk: [...] }                       │  │            │
│  │  └───────────────────────────────────────────────┘  │            │
│  └─────────────────────────────────────────────────────┘            │
└──────────────────────────────────────────────────────────────────────┘
                           │
                           │ Contract ready
                           ▼
┌──────────────────────────────────────────────────────────────────────┐
│ Step 5: Proof Verification                                          │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  User submits:                                                       │
│  ┌──────────────────┐    ┌─────────────────┐                       │
│  │ Proof            │    │ Public Inputs   │                       │
│  │ 0x4a3f2b...      │    │ [10]            │                       │
│  └────────┬─────────┘    └────────┬────────┘                       │
│           │                       │                                 │
│           └───────────┬───────────┘                                 │
│                       │ soroban contract invoke                     │
│                       ▼                                              │
│  ┌─────────────────────────────────────────────────┐               │
│  │  Soroban Contract: verify_proof()               │               │
│  ├─────────────────────────────────────────────────┤               │
│  │                                                  │               │
│  │  ┌────────────────────────────────────────┐    │               │
│  │  │ 1. Structural Validation               │    │               │
│  │  ├────────────────────────────────────────┤    │               │
│  │  │ ✓ Check proof size (256-4096 bytes)    │    │               │
│  │  │ ✓ Verify not all zeros                 │    │               │
│  │  │ ✓ Basic format checks                  │    │               │
│  │  └────────────────────────────────────────┘    │               │
│  │                 │                               │               │
│  │                 ▼                               │               │
│  │  ┌────────────────────────────────────────┐    │               │
│  │  │ 2. Public Input Validation             │    │               │
│  │  ├────────────────────────────────────────┤    │               │
│  │  │ ✓ Check input count = 1                │    │               │
│  │  │ ✓ Verify input[0] == 10                │    │               │
│  │  └────────────────────────────────────────┘    │               │
│  │                 │                               │               │
│  │                 ▼                               │               │
│  │  ┌────────────────────────────────────────┐    │               │
│  │  │ 3. Cryptographic Verification          │    │               │
│  │  ├────────────────────────────────────────┤    │               │
│  │  │ ✗ SKIPPED (Not feasible)               │    │               │
│  │  │                                         │    │               │
│  │  │ Would require:                          │    │               │
│  │  │ - Parse proof into G1/G2 points         │    │               │
│  │  │ - Compute 4 BN254 pairings              │    │               │
│  │  │ - Check: e(A,B) = e(α,β)·e(L,γ)·e(C,δ) │    │               │
│  │  │                                         │    │               │
│  │  │ Cost: ~225M instructions                │    │               │
│  │  │ Budget: ~500k instructions              │    │               │
│  │  │ Status: 450x OVER BUDGET ❌             │    │               │
│  │  └────────────────────────────────────────┘    │               │
│  │                 │                               │               │
│  │                 ▼                               │               │
│  │  ┌────────────────────────────────────────┐    │               │
│  │  │ 4. Record Result                       │    │               │
│  │  ├────────────────────────────────────────┤    │               │
│  │  │ ✓ Hash proof                           │    │               │
│  │  │ ✓ Store in persistent storage          │    │               │
│  │  │ ✓ Record timestamp                     │    │               │
│  │  │ ✓ Return verification status           │    │               │
│  │  └────────────────────────────────────────┘    │               │
│  │                 │                               │               │
│  └─────────────────┼───────────────────────────────┘               │
│                    ▼                                                │
│  ┌─────────────────────────────────────────────────┐               │
│  │  Contract Storage (Persistent)                  │               │
│  ├─────────────────────────────────────────────────┤               │
│  │  vk: 0x01010101... (verification key)           │               │
│  │  verified: {                                    │               │
│  │    0xa3d2f1e...: 1698765432 (timestamp)         │               │
│  │    0xb4e3c2d...: 1698765499                     │               │
│  │  }                                              │               │
│  └─────────────────────────────────────────────────┘               │
│                    │                                                │
│                    ▼                                                │
│         ┌──────────────────┐                                       │
│         │ Return: true     │                                       │
│         └──────────────────┘                                       │
└──────────────────────────────────────────────────────────────────────┘
```

## Component Interaction Flow

```
┌──────────┐     ┌──────────┐     ┌──────────┐     ┌──────────┐
│  User    │     │  Noir    │     │Barretenberg│   │ Soroban  │
│          │     │ Compiler │     │  Prover   │    │ Contract │
└────┬─────┘     └────┬─────┘     └─────┬─────┘    └────┬─────┘
     │                │                  │               │
     │  Write circuit │                  │               │
     │───────────────▶│                  │               │
     │                │                  │               │
     │                │  Compile         │               │
     │                │─────────────────▶│               │
     │                │                  │               │
     │                │  Circuit JSON    │               │
     │                │◀─────────────────│               │
     │                │                  │               │
     │  Set witness   │                  │               │
     │───────────────▶│                  │               │
     │                │                  │               │
     │                │  Generate proof  │               │
     │                │─────────────────▶│               │
     │                │                  │               │
     │                │       Proof      │               │
     │                │◀─────────────────│               │
     │                │                  │               │
     │  Extract proof │                  │               │
     │◀───────────────│                  │               │
     │                │                  │               │
     │  Deploy contract                  │               │
     │───────────────────────────────────────────────────▶│
     │                │                  │               │
     │  Initialize with VK               │               │
     │───────────────────────────────────────────────────▶│
     │                │                  │               │
     │  Submit proof for verification    │               │
     │───────────────────────────────────────────────────▶│
     │                │                  │               │
     │                │                  │  Validate     │
     │                │                  │  structure    │
     │                │                  │               │
     │                │                  │  Check public │
     │                │                  │  inputs       │
     │                │                  │               │
     │                │                  │  Store result │
     │                │                  │               │
     │  Verification result (true/false) │               │
     │◀───────────────────────────────────────────────────│
     │                │                  │               │
```

## Data Flow

```
Private Data (Never Revealed)        Public Data (Visible)
─────────────────────────────        ────────────────────

┌──────────────┐
│ x = 3        │  ─┐
│ y = 7        │   │
└──────────────┘   │
     Secret        │
     Inputs        │
                   │              ┌─────────────────┐
                   └─────────────▶│  Noir Circuit   │
                                  │  Constraints    │
     ┌──────────────┐             └────────┬────────┘
     │ expected_sum │                      │
     │    = 10      │─────────────────────▶│
     └──────────────┘                      │
     Public Input                          ▼
                                  ┌─────────────────┐
                                  │  Proof          │
                                  │  (512 bytes)    │
                    ┌─────────────┤                 │
                    │             │  - Commitments  │
   Cannot extract ──┤             │  - Evaluations  │
   x or y from      │             │  - Opening      │
   proof alone      │             └────────┬────────┘
                    │                      │
                    └──────────────────────┘
                                           │
                                           │
                                           ▼
                              ┌────────────────────────┐
                              │   Blockchain           │
                              │   (Stellar Testnet)    │
                              ├────────────────────────┤
                              │ Proof: 0x4a3f2b...     │
                              │ Public inputs: [10]    │
                              │ Verified: true         │
                              │ Timestamp: 169876...   │
                              └────────────────────────┘
                                      ▲
                                      │
                          Anyone can verify that:
                          - Proof exists
                          - Public input is 10
                          - Verification passed

                          But CANNOT learn:
                          - Value of x
                          - Value of y
```

## Security Model

```
┌─────────────────────────────────────────────────────────────┐
│                    TRUST BOUNDARIES                         │
└─────────────────────────────────────────────────────────────┘

TRUSTLESS (Cryptographically Verified)
┌────────────────────────────────────┐
│ ✓ Circuit compilation (provable)  │
│ ✓ Proof generation (Barretenberg) │
│ ✓ Local verification (pairings)   │
└────────────────────────────────────┘
                │
                │ Proof + Public Inputs
                ▼
TRUST REQUIRED (On-Chain Limitations)
┌────────────────────────────────────┐
│ ⚠ Full pairing check (infeasible) │
│ ⚠ Off-chain verification oracle   │
│ ✓ Structural validation (limited) │
│ ✓ Public input matching (works)   │
│ ✓ Storage immutability (works)    │
└────────────────────────────────────┘
                │
                ▼
         Registry Record
```

## Cost Comparison

```
┌──────────────────────────────────────────────────────────────┐
│           Ethereum vs Soroban ZK Verification                │
└──────────────────────────────────────────────────────────────┘

Ethereum (BN254 Precompile)
┌─────────────────────────────────────────────────────┐
│                                                     │
│  ecPairing precompile (0x08)                        │
│  ├─ Base: 45,000 gas                                │
│  └─ Per pair: 34,000 gas                            │
│                                                     │
│  Groth16 verification (4 pairings):                 │
│  = 45,000 + (3 × 34,000) = 147,000 gas              │
│  ≈ $5-20 USD (depending on gas price)               │
│                                                     │
│  Status: ✅ FEASIBLE                                │
└─────────────────────────────────────────────────────┘

Soroban (No Precompile)
┌─────────────────────────────────────────────────────┐
│                                                     │
│  Manual pairing implementation:                     │
│  ├─ Per pairing: ~72M instructions                  │
│  └─ Total (4 pairings): ~288M instructions          │
│                                                     │
│  Soroban budget: ~500k instructions                 │
│                                                     │
│  Ratio: 288M / 500k = 576x OVER BUDGET              │
│                                                     │
│  Status: ❌ NOT FEASIBLE                            │
└─────────────────────────────────────────────────────┘

Alternative: Structural Validation Only
┌─────────────────────────────────────────────────────┐
│                                                     │
│  Implemented approach:                              │
│  ├─ Proof structure check: ~1k instructions         │
│  ├─ Public input validation: ~100 instructions      │
│  └─ Storage operations: ~5k instructions            │
│                                                     │
│  Total: ~6k instructions                            │
│  Cost: ~0.0001 XLM                                  │
│                                                     │
│  Status: ✅ FEASIBLE (but limited security)         │
└─────────────────────────────────────────────────────┘
```

## Technology Stack

```
┌────────────────────────────────────────────────────────┐
│                   TECHNOLOGY LAYERS                    │
└────────────────────────────────────────────────────────┘

Application Layer
┌──────────────────────────────────────────────────────┐
│ Scripts (Bash, Python)                               │
│ ├─ build_noir.sh                                     │
│ ├─ extract_proof_data.py                             │
│ ├─ build_soroban.sh                                  │
│ ├─ deploy_testnet.sh                                 │
│ └─ verify_proof.sh                                   │
└──────────────────────────────────────────────────────┘
                       │
                       ▼
Circuit Layer
┌──────────────────────────────────────────────────────┐
│ Noir Language (v0.23.0+)                             │
│ ├─ DSL for ZK circuits                               │
│ ├─ Constraint generation                             │
│ └─ Witness computation                               │
└──────────────────────────────────────────────────────┘
                       │
                       ▼
Proving Layer
┌──────────────────────────────────────────────────────┐
│ Barretenberg Backend                                 │
│ ├─ Ultra Plonk proof system                          │
│ ├─ BN254 curve operations                            │
│ ├─ KZG polynomial commitments                        │
│ └─ Proof generation (~10s)                           │
└──────────────────────────────────────────────────────┘
                       │
                       ▼
Smart Contract Layer
┌──────────────────────────────────────────────────────┐
│ Soroban SDK (v22.0.0)                                │
│ ├─ Contract framework                                │
│ ├─ Storage primitives                                │
│ ├─ Cryptographic primitives (hash, sig)              │
│ └─ WASM runtime                                      │
└──────────────────────────────────────────────────────┘
                       │
                       ▼
Blockchain Layer
┌──────────────────────────────────────────────────────┐
│ Stellar Testnet                                      │
│ ├─ Consensus: SCP (Stellar Consensus Protocol)       │
│ ├─ Ledger: ~5s finality                              │
│ ├─ State: Persistent contract storage                │
│ └─ Network: soroban-testnet.stellar.org              │
└──────────────────────────────────────────────────────┘

Supporting Libraries
┌──────────────────────────────────────────────────────┐
│ ark-bn254 (v0.4.0) - BN254 curve (reference)         │
│ ark-ec (v0.4.0) - Elliptic curves                    │
│ ark-ff (v0.4.0) - Finite fields                      │
│ ark-serialize (v0.4.0) - Serialization               │
└──────────────────────────────────────────────────────┘
```

## Limitations Visualized

```
┌──────────────────────────────────────────────────────────────┐
│        What Can vs Cannot Be Done On-Chain                   │
└──────────────────────────────────────────────────────────────┘

CAN DO ✅                           CANNOT DO ❌
───────────────────────────────────────────────────────────────
Proof structure validation          Full pairing computation
Public input verification            Cryptographic soundness
Storage of verifications             Privacy guarantees
Query verification history           Trustless verification
Timestamp recording                  Zero-knowledge properties
Basic format checks                  Groth16 equation check

Reason: Computational Budget
┌─────────────────────────────────────────────────────────┐
│  Available: ~500k instructions                          │
│  Required: ~225M instructions (for full verification)   │
│  Gap: 450x                                              │
└─────────────────────────────────────────────────────────┘
```

## Future Architecture (With Precompile)

```
┌─────────────────────────────────────────────────────────────┐
│      Hypothetical: Soroban with BN254 Precompile           │
└─────────────────────────────────────────────────────────────┘

Current                              Future (Proposed)
─────────────────────────────────────────────────────────────

Manual Implementation                Native Precompile
┌──────────────────────┐            ┌──────────────────────┐
│ Rust code in WASM    │            │ Protocol-level       │
│ ~225M instructions   │            │ ~500k instructions   │
│ ❌ Doesn't fit        │            │ ✅ Fits easily        │
└──────────────────────┘            └──────────────────────┘
                                    Similar to Ethereum's:
                                    - ecAdd (0x06)
                                    - ecMul (0x07)
                                    - ecPairing (0x08)

Would enable:
✅ Full cryptographic verification
✅ Trustless ZK proofs
✅ Privacy-preserving contracts
✅ ZK rollups on Stellar
✅ Confidential transactions
```

---

This architecture demonstrates the complete flow from circuit definition to on-chain verification, while clearly showing the limitations imposed by current Soroban computational constraints.
