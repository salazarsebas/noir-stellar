// Private Sum Circuit: Prove x + y = 10 without revealing x and y
fn main(x: Field, y: Field, expected_sum: pub Field) {
    // Private inputs: x, y
    // Public input: expected_sum (should be 10)

    // Constraint: x + y must equal the expected sum
    assert(x + y == expected_sum);

    // Optional: Add range constraints to ensure x and y are reasonable
    // This prevents negative numbers or overflow attacks
    assert(x as u64 < 1000000);
    assert(y as u64 < 1000000);
}
