# formula-rewrite-referee

Question: does feedback from a referee help a small model to rewrite formulas that lose accuracy in floating point, without changing what they mean?

This file was committed before the first real run.
The next three items do not change.

## The number

The share of 30 formulas that became more accurate and still mean the same, on inputs that no arm saw.

- "More accurate": the mean error in bits falls by at least 1 bit.
- "Still means the same": on every valid input, the rewrite in high precision, rounded to Float64, is within 4 ULP of the reference, and it is defined wherever the original is.

## Baselines

- Herbie 2.3, with the same preconditions and the same referee.
- The same model with one try and no feedback.

## Failure rule

The feedback loop fails if it does not beat one try.
The loop contains the first try, so this comparison favours the loop by construction.
So feedback counts as useful only if the loop also beats blind retry.
Blind retry gets the same number of extra tries without feedback, and the same referee picks the try.
With 30 formulas, a difference of a few formulas means little.
