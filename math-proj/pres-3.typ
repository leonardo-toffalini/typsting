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

#title-slide()

= Problem statement

== Fractional Brownian motion
#figure[
  #image("mmfbb_volatility_visualisation.png")
]

== Market model
Market model @rasonyi_nika:
$
  X_t^1(phi.alt) &:= z^1 + integral_0^t phi.alt_u dif u #flushr("(risky)") \
  X_t^0(phi.alt) &:= z^0 - integral_0^t phi.alt_u S_u dif u - integral_0^t lambda abs(phi.alt_u)^alpha dif u #flushr("(riskless)")
$

Goal: $max_(phi.alt in cal(A)(T)) EE[X_T^0(phi.alt)]$.

Analytical strategy @rasonyi_nika: $phi.alt_t = "sgn"(S_t (H - 1\/2)) abs(S_t)^(1\/(alpha - 1))$,
asymptotically optimal rate $T^(1 + H alpha\/(alpha-1))$.

= Previous work

== Second semester
- Continuous actions (Gaussian policy, LSTM core), randomised horizon $T$
- $H = 0.1$: policy earns 1.4--2.3$times$ the analytical strategy for $T <= 2048$,
  falls behind only at $T >= 131072$
- $H = 0.8, 0.9$: policy one to two orders of magnitude *below*
- Both left unexplained

#figure(image("eval_invest_horizon_pairs_loglog_262144.png", width: 80%))

= This semester: why?

== Exact evaluation
- Headless C evaluator: scripted strategies run through the *same* environment
  (prices, friction, forced liquidation), 2000 episodes, 95% CIs
- Episode of horizon $T$: $T$ trading steps $+$ $T + 1$ liquidation steps
- Reproduces the S2 baseline at $H = 0.1$ $arrow.r$ that comparison was fair
- Corrections to last semester:
  - market bound integrated over $[0, T]$ instead of $2T + 1$ steps (off by $2^(1+2H)$)
  - $H = 0.8$ baseline not reproducible (3.5--6$times$ too high) $arrow.r$ withdrawn
  - eval script copied one batch mean $arrow.r$ no spread; now logs $EE[X^2]$

== The agent's trades are capped
The action is clipped to $[-5, 5]$, the analytical strategy is not
($abs(phi.alt_t) = abs(S_t) approx 50$ at $t = 128$ for $H = 0.8$).

#block(inset: 0.6em, stroke: (left: 2pt + gray))[
  *Proposition.* If $abs(phi.alt_t) <= K$ a.s., then
  $
    X_T^0(phi.alt) <= K integral_0^T abs(S_t) dif t, quad
    EE[X_T^0(phi.alt)] <= K sqrt(2/pi) T^(1+H)/(1+H).
  $
  _Proof:_ friction $<= 0$, $-phi.alt S <= K abs(S)$, $EE abs(S_t) = sqrt(2\/pi) t^H$. $square$
]

Optimum grows like $T^(1 + H alpha\/(alpha - 1))$ $arrow.r$ any fixed cap loses a
factor $T^(H\/(alpha - 1))$: slowly for $H = 0.1$, immediately for $H = 0.8$.

== $H = 0.1$
#align(center, text(size: 17pt, comparison-plot("0.1", width: 20cm, height: 10.5cm)))

== $H = 0.8$
#align(center, text(size: 17pt, comparison-plot("0.8", width: 20cm, height: 10.5cm)))

== Growth exponents match the bound
#align(center, table(
  columns: 5,
  align: (left, center, center, center, center),
  table.header([*Strategy*], [*$H = 0.1$*], [*pred.*], [*$H = 0.8$*], [*pred.*]),
  [analytical], [#exponent("0.1", "1", "0")], [$1.2$], [#exponent("0.8", "1", "0")], [$2.6$],
  [analytical $times 15$], [#exponent("0.1", "15", "0")], [$1.2$], [#exponent("0.8", "15", "0")], [$2.6$],
  [best $plus.minus 5$-capped], [#exponent("0.1", "1000", "5")], [$1.1$], [#exponent("0.8", "1000", "5")], [$1.8$],
  [RL policy (S2)], [#policy-exponent("0.1", 0)], [$<= 1.1$], [#policy-exponent("0.8", 0)\*], [$<= 1.8$],
))
- S2 policy reaches 98%, 95%, 85%, 80% of the best $plus.minus 5$ strategy (bang-bang)
- Its edge over the baseline = trading at full speed

#text(size: 0.7em)[\*read off the S2 plot]

== Loosening the cap
#align(center, text(size: 17pt, cap-plot(width: 20cm, height: 10.5cm)))

== The analytical strategy is under-scaled
#align(center, text(size: 17pt, scale-plot(width: 20cm, height: 9cm)))
$c^* approx 15$ for both $H$ and all $T$: 7--9$times$ more profit. The scaled
strategy is the fair baseline; the policy is 3--5$times$ below it at $H = 0.1$.

== Removing the cap
- `action_scale`: trade $=$ clip(action, $plus.minus 5$) $times$ scale, network
  outputs stay $O(1)$
- Rewards are clamped to $[-1, 1]$ in training $arrow.r$ reward scale sized from
  the 99th percentile of step P&L
- Seeding fixed (env re-seeded from the clock before)

#align(center, table(
  columns: 4,
  table.header([*Run*], [*$H$*], [*cap*], [*reward scale*]),
  [`sem3_h01_scale4`], [0.1], [$plus.minus 20$], [$10^(-5)$],
  [`sem3_h01_scale10`], [0.1], [$plus.minus 50$], [$10^(-5)$],
  [`sem3_h08_cap5`], [0.8], [$plus.minus 5$], [$10^(-6)$],
  [`sem3_h08_scale2000`], [0.8], [$plus.minus 10^4$], [$5 dot 10^(-9)$],
))

== Results: $H = 0.1$
#align(center, text(size: 17pt, sem3-plot("0.1", width: 20cm, height: 10.5cm)))

== Results: $H = 0.8$
#align(center, text(size: 17pt, sem3-plot("0.8", width: 20cm, height: 10.5cm)))

== What lifting the cap did
- $H = 0.1$, cap $plus.minus 50$: *1.09--1.43$times$ the scaled analytical
  strategy* at every $T$ (also $T = 2048$, outside training)
  $arrow.r$ uses more than the current price
- $H = 0.1$, cap $plus.minus 20$: beats the $plus.minus 5$ optimum by 10--17%, but
  only $approx 40%$ of what $plus.minus 20$ allows
- $H = 0.8$, cap $plus.minus 10^4$: *75--115$times$ the $plus.minus 5$ ceiling*;
  still 0.33--0.80$times$ the scaled analytical, exponent 2.04 vs 2.6,
  negative at $T = 128$
- $H = 0.8$, $plus.minus 5$ with smaller reward scale: not converged (16--39% of
  the capped optimum)

#text(size: 0.7em)[One seed per run; 20480 evaluation episodes per $T$; eval now
uses frozen observation statistics from the training horizon range.]

== Future work
- Several seeds per run; tune the $H = 0.8$ runs
- What does the $H = 0.1$ policy use beyond the price?
- Closed form for the optimal scale $c^*$
- Other $alpha$, $lambda$: predicted gap $T^(H\/(alpha - 1))$
- Curriculum over the horizon distribution

== References
#text(size: 14pt, bibliography("refs.bib", full: true, title: none))

#set text(size: 25pt)
== Usage of AI tools
- Claude Code -- evaluation code, analysis and drafting
- Cursor -- Programming
