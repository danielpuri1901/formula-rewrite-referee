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
