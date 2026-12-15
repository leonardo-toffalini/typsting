#import "@preview/touying:0.6.1": *
#import themes.university: *
#import "@preview/intextual:0.1.0": flushr, intertext-rule
#import "plots.typ": *
#show: lq.set-diagram(cycle: npg)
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
*asymptotically optimal*, return $prop T^(1 + 2H)$ (here $alpha = 2$).

== Goal: compete with the analytical strategy
Learn a policy with RL that competes on three fronts:
+ *fixed horizons*: earn more for each finite $T$
+ *rate*: grow like $T^(1+2H)$
+ *across $H$*: in expected return *and* Sharpe ratio

#v(1em)
The optimum is known here, so this setting tests the method. If RL matches a
provably optimal strategy, we can trust it more where no such result exists.

== The analytical strategy is under-scaled
#grid(columns: (1.4fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, scale-plot(width: 13cm, height: 9.5cm)),
  [
    - scaling the paper's strategy by $c$ keeps its rate $T^(1+2H)$
    - best multiple $c^*$: from 4.5 near $H = 1\/2$ to 25.7 at $H = 0.9$
    - for a fixed $H$, $c^*$ is the same at every $T$ (one line per $T$)
    - 2--13$times$ the return of $c = 1$
    - $=>$ *paper $times c^*$* is the fair baseline
  ])

= Why last semester fell short

== Last semester
- One policy for all $T$ (randomised horizon), trades capped at $abs(phi.alt) <= 5$
- $H = 0.1$: 1.4--2.3$times$ the analytical strategy for $T <= 2048$, behind for $T >= 131072$
- $H = 0.8, 0.9$: one to two orders of magnitude *below*

#v(1em)
The explanation is the trade cap.

== A fixed cap limits the rate
*Proposition.* If $abs(phi.alt_t) <= K$, then
$
  EE[X_T^0] <= K sqrt(2\/pi) dot T^(1+H)\/(1+H).
$
#grid(columns: (1.1fr, 1fr), gutter: 1em, align: horizon,
[
- capped: at most $T^(1 + H)$, optimum: $T^(1 + 2H)$
- a cap only moves the horizon where it binds, so none works for _all_ $T$
- $=>$ set the cap from the longest training horizon:
  $K = 3 c^* dot 1024^H$
],
text(size: 13pt, exp-H-plot(width: 12cm, height: 8cm)))

= Results

== Setup
- One policy per $H in {0.1, ..., 0.9}$, PPO + LSTM, $5 dot 10^8$ steps (7 min on a 4090)
- Training horizons $T tilde U[128, 1024]$
- Fixed reward: the old terminal reward counted the trading return twice. Now the
  episode's rewards sum to its terminal cash, and the liquidation friction is charged when the position is built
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
    - $H <= 0.4$: beats the paper at *all* 29 horizons (×14 to ×1.6)
    - $H in {0.1, 0.4}$: beats even paper $times c^*$ at $T = 1024$
    - $H >= 0.8$: beats the paper from $T approx 150$--$250$, loses at short $T$
    - $H in {0.6, 0.7}$: wins only inside the training range
  ])

== Near $H = 1\/2$: a weak signal
#text(size: 18pt)[Share of the next price move predictable from the last 128 moves:]
#align(center, text(size: 16pt, table(
  columns: 9, align: center, stroke: none, table.hline(),
  [$H$], [0.1], [0.2], [0.3], [0.4], [0.6], [0.7], [0.8], [0.9],
  table.hline(stroke: 0.5pt),
  [$R^2$], [0.30], [0.18], [0.087], [*0.024*], [*0.029*], [0.13], [0.31], [0.60], table.hline())))
#align(center, text(size: 13pt, variant-table(("0.4", "0.6", "0.7"))))
#text(size: 18pt)[More training fixes $H = 0.4$. Nothing we tried gets $H in {0.6, 0.7}$ past the training range.]

== Growth rate against the optimum
#align(center, text(size: 14pt, grid(columns: 2, gutter: 1.5em,
  growth-plot("0.1", width: 11cm, height: 8.5cm), growth-plot("0.8", width: 11cm, height: 8.5cm, legend: false))))
#text(size: 16pt)[Return $\/ T^(1+2H)$: flat $=$ optimal rate. $H = 0.1$: RL grows at rate $approx 1$, the paper's strategy at $1 + 2H$.]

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
    - RL, $H <= 0.4$: higher (14.7 vs 1.07 at $H = 0.1$)
    - RL, $H >= 0.6$: lower or equal
  ])

== What did the policy learn?
#grid(columns: (1.2fr, 1fr), gutter: 1em, align: horizon,
  text(size: 13pt, strategy-plot(rl-tags.at("0.1") + "_T1024", "0.1", width: 12cm, height: 9.5cm)),
  [
    - Same *sign structure*: contrarian for $H < 1\/2$, momentum for $H > 1\/2$
    - But not the same form: price level explains 11--45%
    - $+$ last 3 increments: up to 71%
    - Trades on recent moves: the next fBm increment depends on the past
  ])

= Conclusion

== Takeaway
- The gap was the cap, not learning
- Where the optimum is known, RL *beats* it at almost every horizon for $H <= 0.4$ and $H >= 0.8$, also beyond the training range
- $=>$ motivates RL where no optimal strategy is known

*Limits:* capped $=>$ asymptotic rate $1 + H$, $H in {0.6, 0.7}$ only inside the training range, losses at short horizons for $H >= 0.8$, single seed and best of several variants

== Future work
- Several seeds per $H$ and variant
- $H in {0.6, 0.7}$ beyond the training range: longer training horizons with the fixed reward
- Remove the noise of the liquidation P&L too
- Market models without a known optimum (rough volatility)

== References
#text(size: 14pt, bibliography("refs.bib", full: true, title: none))

#set text(size: 25pt)
== Usage of AI tools
- Claude Code: evaluation code, analysis and drafting
- Cursor: programming
