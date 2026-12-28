Work in progress, no results yet.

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

## Design

- 30 formulas from [FPBench](https://github.com/FPBench/FPBench) (MIT), chosen by the rule in `select.jl`.
- The referee is `src/referee.jl`. It reads a rewrite as text, allows only listed operations, and runs the same code on `Float64` and on `BigFloat`.
- The reference starts at 2,400 bits and doubles until two results agree to 2^-100.
- An exact zero counts only at 19,200 bits or more, because two low precisions can both give a false zero.
- One try, feedback loop (up to two more turns), blind retry (up to two more tries), and Herbie.
- At most 60 model calls. One prompt holds three formulas.

## Paper and this repository

The paper is [arXiv 2604.04854](https://arxiv.org/abs/2604.04854), "Assessing Large Language Models for Stabilizing Numerical Expressions".

| Item | Paper | Ours | Gap |
|---|---|---|---|
| Formulas | 2,037 composed expressions | 30 FPBench formulas | Far smaller, and possibly in the training data |
| Models | 4 models | 1 small model (Haiku) | One model only |
| Equivalence | SymPy check, then 4 ULP on samples | 4 ULP on samples, plus a stricter 2^-100 verdict | No symbolic check |
| Domain | May grow, may not shrink | The same | None |
| Reference | Fixed 256 bits | 2,400 bits or more, until it settles | Ours is stricter |
| Improved | Less error on all sampled inputs (as the text says) | Mean error falls by at least 1 bit | Different rule, so the shares are not comparable |
| Error in bits | At most 53 | The same | None |
| Herbie | 5 seeds, best kept | 1 fixed seed | Herbie may score lower here |
| Loop | Up to 5 turns, best kept | Up to 3 turns, plus a blind retry control | The control is new here |
