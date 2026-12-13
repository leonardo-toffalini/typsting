#import "@preview/touying:0.6.1": *
#import themes.university: *
#import "@preview/intextual:0.1.0": flushr, intertext-rule
#import "plots.typ": *
#show: intertext-rule

#show: university-theme.with(
  aspect-ratio: "16-9",
  config-common(handout: true),
  config-info(
    title: [Algorithmic Trading with Reinforcement Learning],
    subtitle: [Third semester report],
    author: [Leonardo Toffalini],
    date: datetime.today(),
  ),
)

#set heading(numbering: none)
#set text(size: 22pt)

#title-slide()

= Problem

== Market model @rasonyi_nika
#grid(columns: (1fr, 1fr), gutter: 1em,
[
  Price $S_t$: fractional Brownian motion, Hurst index $H$
  $
    X_t^1 &= integral_0^t phi.alt_u dif u \
    X_t^0 &= - integral_0^t phi.alt_u S_u dif u - integral_0^t lambda abs(phi.alt_u)^alpha dif u
  $
  Goal: $max EE[X_T^0]$ with $X_T^1 = 0$.
],
image("mmfbb_volatility_visualisation.png"))

Guasoni--Nika--Rásonyi: $phi.alt_t = "sgn"(S_t (H - 1\/2)) abs(S_t)^(1\/(alpha - 1))$ is
*asymptotically optimal*, profit $prop T^(1 + 2H)$ (here $alpha = 2$).

== Goal: compete with the analytical strategy
Learn a policy with RL that competes on three fronts:
+ *fixed horizons* -- earn more for each finite $T$
+ *rate* -- grow like $T^(1+2H)$
+ *across $H$* -- in expected profit *and* Sharpe ratio

#v(1em)
*Why:* the optimum is known here $=>$ a validation. If RL matches a provably
optimal strategy, we can trust it more where no such result exists.

= Why last semester fell short

== Last semester
- One policy for all $T$ (randomised horizon), trades capped at $abs(phi.alt) <= 5$
- $H = 0.1$: 1.4--2.3$times$ the analytical strategy for $T <= 2048$, behind for $T >= 131072$
- $H = 0.8, 0.9$: one to two orders of magnitude *below*

#v(1em)
Explanation: the cap.

== A fixed cap limits the rate
*Proposition.* If $abs(phi.alt_t) <= K$, then
$
  EE[X_T^0] <= K sqrt(2\/pi) T^(1+H)\/(1+H).
$
#grid(columns: (1.1fr, 1fr), gutter: 1em, align: horizon,
[
- capped: at most $T^(1 + H)$, optimum: $T^(1 + 2H)$
- no fixed cap works for _all_ $T$; it only moves where it binds
- $=>$ set the cap from the longest training horizon:
  $K = 3 c^* dot 1024^H$
],
text(size: 13pt, exp-H-plot(width: 12cm, height: 8cm)))

= Results

== Setup
- One policy per $H in {0.1, ..., 0.9}$, PPO + LSTM, $5 dot 10^8$ steps (7 min on a 4090)
- Training horizons $T tilde U[128, 1024]$
- Evaluation: 29 horizons from 128 to 16384, 4096 episodes each
- Benchmarks:
  - *paper* ($c = 1$): the analytical strategy
  - *paper $times c^*$*: best constant multiple (optimal in rate, not in constant)
  - *best $plus.minus 5$*: what last semester's agent could reach

== Fixed horizons
#align(center, text(size: 14pt, grid(columns: 2, gutter: 1.5em,
  fine-plot("0.1", width: 11cm, height: 9cm), fine-plot("0.8", width: 11cm, height: 9cm, legend: false))))

== Fixed horizons across $H$
#grid(columns: (1.4fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, ratio-plot(width: 13cm, height: 9.5cm)),
  [
    - $H <= 0.3$: beats the paper at *all* 29 horizons (×14 to ×1.8)
    - $H = 0.1$: beats even paper $times c^*$ (×1.4)
    - $H >= 0.8$: beats the paper from $T approx 300$, loses at short $T$
    - $H in {0.4, 0.6, 0.7}$: wins only on narrow short ranges -- weakest signal near $1\/2$
  ])

== Growth rate
#grid(columns: (1.4fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, exp-H-plot(width: 13cm, height: 9.5cm)),
  [
    - $H = 0.8$: exponent 2.59 on $[1024, 16384]$, optimal is 2.6
    - $H <= 0.2$: advantage shrinks slowly with $T$
    - all capped: eventually $T^(1+H)$
  ])

== Sharpe ratios across $H$
#grid(columns: (1.4fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, sharpe-H-plot(1024, width: 13cm, height: 9.5cm)),
  [
    - benchmarks: bounded, smallest near $H = 1\/2$
    - RL, $H = 0.1$: 14.7 vs 1.07
    - RL, $H >= 0.8$: below the benchmarks
  ])

== What did the policy learn?
#grid(columns: (1.2fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, strategy-plot(rl-tags.at("0.1") + "_T1024", "0.1", width: 12cm, height: 9.5cm)),
  [
    - Same *sign structure*: contrarian for $H < 1\/2$, momentum for $H > 1\/2$
    - But not the same form: price level explains 4--45%
    - $+$ last 3 increments: up to 71%
    - Trades on recent moves: the next fBm increment depends on the past
  ])

= Conclusion

== Takeaway
- The gap was the cap, not learning
- Where the optimum is known, RL *beats* it at almost every horizon for $H$ away from $1\/2$ -- also beyond the training range
- $=>$ motivates RL where no optimal strategy is known

*Limits:* capped $=>$ asymptotic rate $1 + H$; fails near $H = 1\/2$; per-$H$ cap; short horizons at $H >= 0.8$; single seed

== Future work
- Several seeds per $H$
- Make it work near $H = 1\/2$
- Long horizons at $H > 1\/2$: liquidation cost must reach the agent earlier
- Market models without a known optimum (rough volatility)

== References
#text(size: 14pt, bibliography("refs.bib", full: true, title: none))

#set text(size: 25pt)
== Usage of AI tools
- Claude Code -- evaluation code, analysis and drafting
- Cursor -- Programming
