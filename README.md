Work in progress, no results yet.

# formula-rewrite-referee

Question: does feedback from a referee help a small model to rewrite formulas that lose accuracy in floating point, without changing what they mean?

## Result

The line at the top stays until a second check of these results is complete.

On 30 formulas and on inputs that no arm saw, the number of formulas that became more accurate and still mean the same was:

- Feedback loop: 29 of 30.
- Blind retry: 26 of 30.
- One try: 25 of 30.
- Herbie 2.3: 16 of 30.

![Bar chart of the four arms](results/chart.svg)

By the rule below, the loop did not fail.
It beats one try and it beats blind retry.

Do not read much into this.
The loop beats blind retry by 3 formulas: F08, F15 and F25.
F15 and F25 are two forms of the same polynomial (Rump's example).
They were in one prompt, and the model gave the same answer for both.
So the difference between the loop and blind retry rests on 2 model calls.
It is a sign that feedback can help. It is not proof.

Herbie made all 30 formulas more accurate.
On 14 of them the referee found that the meaning changed by more than 4 ULP.
In the cases I opened (F13, F16, F17), the cause is a truncated series: a small mean error, but not the same value.
This rule is the paper's rule for equivalence. Herbie does not aim at it.

"Fixed" does not mean accurate.
For example, the loop's answer for F15 passes, and its mean error is still about 22 bits.

The run used 17 of the 60 allowed model calls, with no repeats.
The model was `claude-haiku-5-5` through `claude -p`, on 28 December 2026.

## Set before the first run

These three items were committed before the first real run and did not change.

### The number

The share of 30 formulas that became more accurate and still mean the same, on inputs that no arm saw.

- "More accurate": the mean error in bits falls by at least 1 bit.
- "Still means the same": on every valid input, the rewrite in high precision, rounded to Float64, is within 4 ULP of the reference, and it is defined wherever the original is.

### Baselines

- Herbie 2.3, with the same preconditions and the same referee.
- The same model with one try and no feedback.

### Failure rule

The feedback loop fails if it does not beat one try.
The loop contains the first try, so this comparison favours the loop by construction.
So feedback counts as useful only if the loop also beats blind retry.
Blind retry gets the same number of extra tries without feedback, and the same referee picks the try.
With 30 formulas, a difference of a few formulas means little.

## Second plan (28 December 2026, before the first new call)

The first run below used Haiku once. We saw its results before we wrote this plan.
We had made no call to Opus.

- Six runs: `claude-opus-5-6` three times and Haiku three times. The finished run is Haiku run 1.
- The number, the baselines and the failure rule are the same as above, and they apply to each run.
- The loop is useful for a model only if it beats blind retry in at least two of that model's three runs.
- The referee, the thresholds, the formulas and the feedback inputs do not change.
- Each run has its own folder in `runs/`. Each run may repeat at most 10 calls for missing lines.
- One new fresh judgement covers all six runs and Herbie, after the last answer is committed. It uses new inputs.
- If a model fixes nearly all formulas with one try, the count has no room to show a difference. We will say so.
- We also report the mean error after the rewrite, over the 30 formulas. A rewrite that does not pass counts with the error of the original. A second column takes every answer as given.
- Added after the first result, and not part of the number: for each formula where Herbie changed the meaning, the largest gap in ULP.

## All results

<!-- results -->
| Arm | More accurate and same meaning | Also equal to 2^-100 | More accurate, meaning changed | Passed feedback inputs, failed fresh |
|---|---|---|---|---|
| one try | 25 of 30 | 25 of 30 | 2 | 0 |
| loop | 29 of 30 | 27 of 30 | 0 | 0 |
| blind retry | 26 of 30 | 25 of 30 | 0 | 0 |
| Herbie | 16 of 30 | 13 of 30 | 14 | 0 |

| Loop against blind retry | Formulas |
|---|---|
| Only the loop fixed it | 3 |
| Only blind retry fixed it | 0 |
| Both | 26 |
| Neither | 1 |

| Formula | one try | loop | blind retry | Herbie |
|---|---|---|---|---|
| F01 NMSE problem 3.3.6 | fixed | fixed | fixed | fixed |
| F02 NMSE example 3.7 | fixed | fixed | fixed | fixed |
| F03 NMSE problem 3.2.1, positive | fixed | fixed | fixed | - |
| F04 NMSE p42, positive | fixed | fixed | fixed | - |
| F05 An eigenvalue calculation from TNG | fixed | fixed | fixed | - |
| F06 NMSE problem 3.4.4 | fixed | fixed | fixed | fixed |
| F07 NMSE p42, negative | fixed | fixed | fixed | - |
| F08 NMSE problem 3.4.5 | - | fixed | - | - |
| F09 NMSE example 3.9 | - | fixed | fixed | - |
| F10 Probabilities in a clustering algorithm | - | - | - | - |
| F11 NMSE problem 3.4.2 | fixed | fixed | fixed | - |
| F12 NMSE problem 3.3.4 | fixed | fixed | fixed | fixed |
| F13 NMSE problem 3.4.1 | fixed | fixed | fixed | - |
| F14 NMSE example 3.3 | fixed | fixed | fixed | fixed |
| F15 Rump's example revisited for floating point | - | fixed | - | - |
| F16 NMSE problem 3.4.3 | fixed | fixed | fixed | - |
| F17 NMSE example 3.8 | fixed | fixed | fixed | - |
| F18 NMSE section 3.11 | fixed | fixed | fixed | fixed |
| F19 NMSE problem 3.3.1 | fixed | fixed | fixed | fixed |
| F20 NMSE problem 3.2.1, negative | fixed | fixed | fixed | - |
| F21 NMSE problem 3.3.2 | fixed | fixed | fixed | fixed |
| F22 NMSE problem 3.3.5 | fixed | fixed | fixed | fixed |
| F23 NMSE section 3.5 | fixed | fixed | fixed | fixed |
| F24 Complex sine and cosine | fixed | fixed | fixed | fixed |
| F25 Rump's example, from C program | - | fixed | - | fixed |
| F26 NMSE example 3.6 | fixed | fixed | fixed | fixed |
| F27 NMSE example 3.10 | fixed | fixed | fixed | fixed |
| F28 Rump's example, with pow | fixed | fixed | fixed | - |
| F29 NMSE example 3.4 | fixed | fixed | fixed | fixed |
| F30 NMSE example 3.1 | fixed | fixed | fixed | fixed |
<!-- /results -->

The raw results are in `results/fresh.toml` and `results/summary.toml`.
Every prompt and raw answer is in `calls.jsonl`.
The fresh inputs have their seed from commit `9d0e33ac3c56e45555043382f7376a56ac6760f0`, which holds all answers.

## How it works

1. `select.jl` takes 30 formulas from FPBench by rule: a mean error of at least 5 bits, then a seeded random order. 34 formulas qualified.
2. The model writes one line of Julia for each formula. Three formulas share one prompt.
3. `src/referee.jl` reads that line as text. It rebuilds it from allowed operations only, and rejects everything else.
4. The same function runs on `Float64` and on `BigFloat`.
5. The `BigFloat` reference starts at 2,400 bits and doubles until two results agree to 2^-100.
6. The loop gets up to two more turns with feedback. Blind retry gets up to two more tries without it. Both use separate feedback inputs.
7. `judge.jl` judges every arm on at least 1,000 fresh random inputs plus special values. Extra points near each branch limit check the meaning only.

## The trap in high precision

Compute `(1 + x) - 1` with `x = 1e-300`.
At 128 bits the result is 0. At 256 bits the result is also 0.
"Two precisions agree" is then true, and the answer is wrong.

So the referee starts above the exponent range of `Float64`.
A higher power brings the trap back: `(1 + x^10) - 1` gives 0 at both 2,400 and 4,800 bits.
So an exact zero counts only at 19,200 bits or more.
`selfcheck.jl` shows both cases.

This is still not a proof. A false value that is not zero can pass in the same way.

## What Julia made easier

One checked syntax tree becomes one function, and that function runs in both arithmetics:

```julia
f = lambda(body, vars)              # body is the rebuilt, checked expression
f(Float64, x)                       # what the program computes
setprecision(BigFloat, 2400) do     # what the mathematics says
    f(BigFloat, BigFloat(x))
end
```

`Meta.parse` gives the syntax tree, and `BigFloat` is in the standard library.
The referee needs no package.

Where Julia did not help:

- `BigFloat` does not say whether it has enough bits. The doubling rule is ours.
- The standard library has no interval arithmetic, so the referee samples and cannot prove.
- A domain error is an exception, so the referee wraps every operation.

## How to run it

Everything runs in GitHub Actions on `ubuntu-24.04` with Julia 1.13.4.

```sh
julia selfcheck.jl                    # planted mistakes must be caught
julia judge.jl fresh 9d0e33ac3c56e45555043382f7376a56ac6760f0
julia report.jl                       # summary, table and chart
```

The workflow `referee` runs the checks on each push.
The workflow `herbie` installs Herbie and writes its rewrites.
`run_rounds.py` makes the model calls. It stops on a round that is already judged, so a new model run needs an empty `answers/`, `calls.jsonl` and `results/feedback.toml`.

Herbie 2.3 does not pin its library Rival 3.
With the newest Rival 3, it crashed on 6 of the 30 formulas.
The workflow takes Rival 3 as it was at the Herbie release, and then all 30 formulas have output.

## Limits

- 24 of the 30 formulas come from one textbook (Hamming). Herbie's own benchmarks contain them, and a model has probably seen the usual fixes.
- 3 formulas are forms of Rump's example (F15, F25, F28). F03 and F20, and F04 and F07, are plus and minus roots of one equation. The rule chose them, so they stay.
- One small model, one run, and three formulas in each prompt.
- Herbie gets one seed. The paper keeps the best of five.
- Inputs are uniform over bit patterns, so most are very large or very small. A good mean error says little about ordinary values.
- Sampling is not proof. A branch that runs only in `Float64` is checked for accuracy, not for meaning.
- Feedback and fresh inputs share the special values, such as 0 and 1.
- The stricter verdict (2^-100) removes 2 of the loop's 29: F08 and F09 use series.

## Paper and this repository

The paper is [arXiv 2604.04854](https://arxiv.org/abs/2604.04854), "Assessing Large Language Models for Stabilizing Numerical Expressions".

| Item | Paper | Ours | Gap |
|---|---|---|---|
| Formulas | 2,037 composed expressions | 30 FPBench formulas | Far smaller and easier |
| Models | 4 models | 1 small model | One model only |
| Equivalence | SymPy check, then 4 ULP on samples | 4 ULP on samples, plus a 2^-100 verdict | No symbolic check |
| Domain | May grow, may not shrink | The same | None |
| Reference | Fixed 256 bits | 2,400 bits or more, until it settles | Ours is stricter |
| Improved | Less error on all sampled inputs (as the text says) | Mean error falls by at least 1 bit | The shares are not comparable |
| Error in bits | At most 53 | The same | None |
| Herbie | 5 seeds, best kept | 1 seed | Herbie may score lower here |
| Loop | Up to 5 turns, best kept | Up to 3 turns, plus blind retry | The control is new here |

The paper reports 67.2% for models and 93.7% for Herbie.
Our shares are higher for the model and lower for Herbie with the meaning rule.
The formulas and the "improved" rule are different, so do not compare the numbers.

## Credits and similar work

- [FPBench](https://github.com/FPBench/FPBench) (MIT) gives the formulas. A copy is in `third_party/FPBench/`.
- [Herbie](https://github.com/herbie-fp/herbie) rewrites formulas for accuracy. Here it is the baseline, and our referee judges its output.
- [FunctionAccuracyTests.jl](https://github.com/JuliaMath/FunctionAccuracyTests.jl) tests Julia functions in ULP against a reference. It does not judge rewrites from an untrusted writer.
- [JuliaBench](https://github.com/JuliaBench/JuliaBench) tests models on Julia software tasks. It is not about floating-point accuracy.

MIT license for our code.
