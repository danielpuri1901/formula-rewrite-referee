# formula-rewrite-referee

**Can an AI repair math formulas that a computer calculates wrong?**

Computers round every number.
In some formulas, these small errors grow until the answer is useless.
Often you can fix that by writing the same formula in another way.
This project asks Claude to do that for 30 formulas, and it checks each answer with very exact numbers.

**Result:** formulas fixed, of 30, over three runs per model.

| Who | First try | After up to two more tries with a hint |
|---|---|---|
| Claude Opus 5.6 | 26 to 28 | 29 |
| Claude Haiku 5.5 | 24 to 26 | 28 to 29 |
| Herbie, the classic tool | 16 | |

For Opus, more tries without a hint worked almost as well.

**Why Julia:** Julia is made for math and science.
The same formula can run with normal numbers and with very exact ones, and that is how the check works.

**Limit:** 24 of the 30 formulas come from one textbook, so the models have probably seen the usual fixes.

<details>
<summary>How to run it, all numbers, and how it was tested</summary>

Question: does feedback from a referee help a small model to rewrite formulas that lose accuracy in floating point, without changing what they mean?

## Result

**In short:** Opus 5.6 fixes almost everything with one try, so feedback has nothing to add.
Haiku gains a little from feedback.
Herbie, the classic tool, lowers the mean error of all 30 formulas, but for 14 of them its value is off by more than 4 ULP at some input.
ULP counts the steps between neighbouring `Float64` numbers.

Formulas that became more accurate and still mean the same, of 30, on inputs that no arm saw:

| Model, run | One try | Feedback loop | Blind retry |
|---|---|---|---|
| Opus 5.6, run 1 | 26 | 29 | 28 |
| Opus 5.6, run 2 | 26 | 29 | 29 |
| Opus 5.6, run 3 | 28 | 29 | 29 |
| Haiku, run 1 | 25 | 29 | 26 |
| Haiku, run 2 | 26 | 28 | 28 |
| Haiku, run 3 | 24 | 28 | 27 |

Herbie 2.3 fixed 16 of 30.

![Bar chart of all arms and runs](results/chart.svg)

The rule was set before the runs: the loop is useful for a model only if it beats blind retry in at least two of three runs.

- **Opus 5.6: not useful.** The loop beats blind retry in 1 of 3 runs.
- **Haiku: useful by the rule.** The loop beats blind retry in 2 of 3 runs. The margins are 3, 0 and 1 formulas, so this is a weak sign.

The loop beats one try in all six runs.
It contains the first try, so that comparison favours it.

### Opus had little room left

No arm fixed F10, so 29 is the highest count in these runs.
Opus reached 28 or 29 with blind retry, so the loop could add at most one formula.
The mean error after the rewrite shows a little more.
It is in bits, the originals have 29.6, and a rewrite that does not pass counts as the original.

| Opus run | One try | Feedback loop | Blind retry |
|---|---|---|---|
| 1 | 4.2 | 1.2 | 2.5 |
| 2 | 3.0 | 0.4 | 0.4 |
| 3 | 1.3 | 0.4 | 0.4 |

For comparison, the Haiku loop has 7.1 to 7.5.

### Most Opus failures on the first try were a rule of our referee

Apart from F10, every formula that Opus failed with one try was rejected before any check of the mathematics.
The referee compares numbers only.
Opus sometimes compared two conditions, as in `(a < 0) != (c < 0)`, and once wrote `\|\|` where Julia needs `||`.
The prompt did not say that conditions cannot be compared.
The rule was not changed after the runs started.

After the results, we checked those answers again.
`grammar_check.jl` spells out the comparison of two conditions with `&&` and `||`, and gives the answer to the same referee with the same inputs.
All 11 refused Opus answers then pass, 7 of them first tries (`results/grammar-check.toml`).
With that change, Opus would fix 29 of 30 with one try in all three runs.
The table above keeps the registered count.

So for Opus, the step from one try to any retry measures a second chance to write allowed syntax, not better mathematics.
The feedback names the rejected operation, and blind retry gets no hint.

### Herbie

Herbie has a mean error of 3.3 bits when every answer is taken as given. That is better than Haiku.
But on 14 formulas the referee found that the meaning changed by more than 4 ULP.
We added this check after the first result: the largest gap over the tested inputs.
It is 24 ULP for F08 and 401 ULP for F13, which is a truncated series.
On 10 of the 14 formulas it is more than 10^18 ULP, so the value is completely wrong at some input.
The table is at the end of "All results".
The 4 ULP rule is the paper's rule for equivalence, and Herbie does not aim at it.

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

## The first run

The first fresh judgement covered Haiku run 1 and Herbie.
It gave 29 for the loop, 26 for blind retry, 25 for one try and 16 for Herbie.
The new judgement, on new inputs, gives the same four counts.
The old files are in `results/first-fresh-haiku-1/`.

## All results

<!-- results -->
Formulas that became more accurate and still mean the same, of 30:

| Run | One try | Loop | Blind retry | Only loop | Only blind retry |
|---|---|---|---|---|---|
| haiku-1 | 25 | 29 | 26 | 3 | 0 |
| haiku-2 | 26 | 28 | 28 | 1 | 1 |
| haiku-3 | 24 | 28 | 27 | 2 | 1 |
| opus-1 | 26 | 29 | 28 | 1 | 0 |
| opus-2 | 26 | 29 | 29 | 0 | 0 |
| opus-3 | 28 | 29 | 29 | 0 | 0 |
| Herbie | 16 |  |  |  |  |

Also equal to 2^-100:

| Run | One try | Loop | Blind retry |
|---|---|---|---|
| haiku-1 | 25 | 27 | 25 |
| haiku-2 | 25 | 26 | 27 |
| haiku-3 | 24 | 27 | 25 |
| opus-1 | 20 | 22 | 22 |
| opus-2 | 18 | 21 | 21 |
| opus-3 | 22 | 23 | 23 |
| Herbie | 13 |  |  |

More accurate, meaning changed:

| Run | One try | Loop | Blind retry |
|---|---|---|---|
| haiku-1 | 2 | 0 | 0 |
| haiku-2 | 1 | 0 | 0 |
| haiku-3 | 3 | 0 | 0 |
| opus-1 | 0 | 0 | 0 |
| opus-2 | 0 | 0 | 0 |
| opus-3 | 0 | 0 | 0 |
| Herbie | 14 |  |  |

Passed the feedback inputs, failed the fresh ones:

| Run | One try | Loop | Blind retry |
|---|---|---|---|
| haiku-1 | 0 | 0 | 0 |
| haiku-2 | 0 | 0 | 0 |
| haiku-3 | 0 | 0 | 0 |
| opus-1 | 0 | 0 | 0 |
| opus-2 | 0 | 0 | 0 |
| opus-3 | 0 | 0 | 0 |
| Herbie | 0 |  |  |

Mean error in bits over the 30 formulas. The originals have 29.591. First number: a rewrite that does not pass counts as the original. Second number: every answer as given.

| Run | One try | Loop | Blind retry |
|---|---|---|---|
| haiku-1 | 9.187 / 7.583 | 7.146 / 7.146 | 8.361 / 8.361 |
| haiku-2 | 8.454 / 7.766 | 7.516 / 7.516 | 8.059 / 8.059 |
| haiku-3 | 9.56 / 7.816 | 7.197 / 7.197 | 7.841 / 7.841 |
| opus-1 | 4.198 / 4.266 | 1.207 / 1.207 | 2.505 / 2.505 |
| opus-2 | 2.986 / 3.054 | 0.402 / 0.402 | 0.402 / 0.402 |
| opus-3 | 1.253 / 1.321 | 0.403 / 0.403 | 0.403 / 0.403 |
| Herbie | 14.134 / 3.284 |  |  |

Runs that fixed each formula:

| Formula | haiku one try | haiku loop | haiku blind retry | opus one try | opus loop | opus blind retry | Herbie |
|---|---|---|---|---|---|---|---|
| F01 NMSE problem 3.3.6 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F02 NMSE example 3.7 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F03 NMSE problem 3.2.1, positive | 3 | 3 | 3 | 1 | 3 | 3 | 0 |
| F04 NMSE p42, positive | 3 | 3 | 3 | 1 | 3 | 3 | 0 |
| F05 An eigenvalue calculation from TNG | 3 | 3 | 3 | 3 | 3 | 3 | 0 |
| F06 NMSE problem 3.4.4 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F07 NMSE p42, negative | 3 | 3 | 3 | 2 | 3 | 3 | 0 |
| F08 NMSE problem 3.4.5 | 0 | 2 | 1 | 3 | 3 | 3 | 0 |
| F09 NMSE example 3.9 | 1 | 3 | 3 | 3 | 3 | 3 | 0 |
| F10 Probabilities in a clustering algorithm | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| F11 NMSE problem 3.4.2 | 3 | 3 | 3 | 2 | 3 | 2 | 0 |
| F12 NMSE problem 3.3.4 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F13 NMSE problem 3.4.1 | 3 | 3 | 3 | 3 | 3 | 3 | 0 |
| F14 NMSE example 3.3 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F15 Rump's example revisited for floating point | 0 | 3 | 1 | 3 | 3 | 3 | 0 |
| F16 NMSE problem 3.4.3 | 3 | 3 | 3 | 3 | 3 | 3 | 0 |
| F17 NMSE example 3.8 | 3 | 3 | 3 | 3 | 3 | 3 | 0 |
| F18 NMSE section 3.11 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F19 NMSE problem 3.3.1 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F20 NMSE problem 3.2.1, negative | 3 | 3 | 3 | 2 | 3 | 3 | 0 |
| F21 NMSE problem 3.3.2 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F22 NMSE problem 3.3.5 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F23 NMSE section 3.5 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F24 Complex sine and cosine | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F25 Rump's example, from C program | 0 | 2 | 2 | 3 | 3 | 3 | 1 |
| F26 NMSE example 3.6 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F27 NMSE example 3.10 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F28 Rump's example, with pow | 2 | 3 | 2 | 3 | 3 | 3 | 0 |
| F29 NMSE example 3.4 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |
| F30 NMSE example 3.1 | 3 | 3 | 3 | 3 | 3 | 3 | 1 |

Added after the first result, not part of the number. Where Herbie was more accurate but changed the meaning, the largest gap to the reference (the limit is 4 ULP):

| Formula | Largest gap in ULP | Inputs with no value | Input with the largest gap |
|---|---|---|---|
| F03 | 1.1e19 | 0 | a = -8.706677818234159e-227, b2 = 1.9999999999999983e-59, c = -3.689404772685262e-14 |
| F04 | 5.2e18 | 0 | a = -4.3542514272063e278, b = 1.8250615142271617e-124, c = 1.876521727574085e202 |
| F05 | 1.7e19 | 0 | a = 1.7976931348623157e308, b = 8.99335774219162e-82, c = -6.292976876689758e157, d = 1.4780495645482247e216 |
| F07 | 1.4e19 | 1 | a = 1.743358189431513e-236, b = -5.57603471941063e-25, c = -1.0292596925621258e81 |
| F08 | 24 | 0 | x = -0.0009999999999999998 |
| F09 | 1.5e7 | 0 | x = -0.00020791566600401347 |
| F10 | 1.4e19 | 0 | cp = 6.538151693200297e-124, cn = 10294.802709664, t = -1.273705095077886e-99, s = -4.623459796819206e14 |
| F11 | 4.5e18 | 0 | a = 2.0399829512776665e-10, b = 2.0884172780292786e241, eps = -1.7976931348623155e308 |
| F13 | 401 | 0 | x = -0.002 |
| F15 | 1.8e19 | 0 | a = -2.254309756618618e125, b = -2.3316794898532793e64 |
| F16 | 1.7e16 | 0 | eps = -0.9999999999999999 |
| F17 | 9.2e18 | 0 | N = 0.10000000000000006 |
| F20 | 1.2e19 | 1 | a = 6.926327731507893e-282, b2 = 1.0e-152, c = 4.680788242265463e-213 |
| F28 | 1.8e19 | 0 | a = -2.254309756618618e125, b = -2.3316794898532793e64 |
<!-- /results -->

The raw results are in `results/fresh/`, one file for each run, and in `results/summary.toml`.
Every prompt and raw answer is in `runs/<run>/calls.jsonl`.
The fresh inputs have their seed from commit `2b5b95f681acbbea717ea515f8db48783e52aba6`, which holds all answers.
The six runs used 98 model calls, with no repeats and no failed calls, on 28 December 2026.
The models were `claude-opus-5-6` and `claude-haiku-5-5`, both through `claude -p` with no tools.

The table script failed once after the judgement, on a sort.
We fixed `report.jl` and built the tables from the saved results. The judgement was not run again.

## How it works

1. `select.jl` took 30 formulas from FPBench by rule: a mean error of at least 5 bits, then a seeded random order. 34 formulas qualified.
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

The judging runs in GitHub Actions on `ubuntu-24.04` with Julia 1.13.4.

```sh
julia selfcheck.jl                  # planted mistakes must be caught
sha=2b5b95f681acbbea717ea515f8db48783e52aba6
for run in haiku-1 haiku-2 haiku-3 opus-1 opus-2 opus-3 herbie; do julia judge.jl fresh $run $sha; done
julia herbie_gap.jl $sha
julia report.jl                     # summary, table and chart
```

The workflow `referee` runs the checks on each push, and judges the runs in parallel jobs.
The workflow `herbie` installs Herbie and writes its rewrites.
`run_rounds.py ask` makes the model calls and skips a round that is already judged. A new model run needs a new folder name.

Herbie 2.3 does not pin its library Rival 3.
With the newest Rival 3, it crashed on 6 of the 30 formulas.
The workflow takes Rival 3 as it was at the Herbie release, and then all 30 formulas have output.

## Limits

- 24 of the 30 formulas come from one textbook (Hamming). Herbie's own benchmarks contain them, and a model has probably seen the usual fixes.
- 3 formulas are forms of Rump's example (F15, F25, F28). F03 and F20, and F04 and F07, are plus and minus roots of one equation. The rule chose them, so they stay.
- Three runs for each model give little spread. Three formulas share each prompt, so their answers are not independent.
- The second plan was written after we saw the Haiku result of run 1.
- Herbie gets one seed. The paper keeps the best of five.
- Inputs are uniform over bit patterns, so most are very large or very small. A good mean error says little about ordinary values.
- Sampling is not proof. A branch that runs only in `Float64` is checked for accuracy, not for meaning.
- Feedback and fresh inputs share the special values, such as 0 and 1.
- The stricter verdict (2^-100) lowers the Opus loop to 21 to 23. Opus often uses approximations that are good to 4 ULP only.

## Paper and this repository

The paper is [arXiv 2604.04854](https://arxiv.org/abs/2604.04854), "Assessing Large Language Models for Stabilizing Numerical Expressions".

| Item | Paper | Ours | Gap |
|---|---|---|---|
| Formulas | 2,037 composed expressions | 30 FPBench formulas | Far smaller and easier |
| Models | 4 models | Opus 5.6 and Haiku, 3 runs each | Two models |
| Equivalence | SymPy check, then 4 ULP on samples | 4 ULP on samples, plus a 2^-100 verdict | No symbolic check |
| Domain | May grow, may not shrink | The same | None |
| Reference | Fixed 256 bits | 2,400 bits or more, until it settles | Ours is stricter |
| Improved | Less error on all sampled inputs (as the text says) | Mean error falls by at least 1 bit | The shares are not comparable |
| Error in bits | At most 53 | The same | None |
| Herbie | 5 seeds, best kept | 1 seed | Herbie may score lower here |
| Loop | Up to 5 turns, best kept | Up to 3 turns, plus blind retry | The control is new here |

The paper reports 67.2% for models and 93.7% for Herbie.
Our formulas and our "improved" rule are different, so do not compare the numbers.

## Credits and similar work

- [FPBench](https://github.com/FPBench/FPBench) (MIT) gives the formulas. A copy is in `third_party/FPBench/`.
- [Herbie](https://github.com/herbie-fp/herbie) rewrites formulas for accuracy. Here it is the baseline, and our referee judges its output.
- [FunctionAccuracyTests.jl](https://github.com/JuliaMath/FunctionAccuracyTests.jl) tests Julia functions in ULP against a reference. It does not judge rewrites from an untrusted writer.
- [JuliaBench](https://github.com/JuliaBench/JuliaBench) tests models on Julia software tasks. It is not about floating-point accuracy.

MIT license for our code.

</details>
