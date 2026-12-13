#import "@preview/lilaq:0.6.0" as lq
#import "@preview/intextual:0.1.1": flushr, intertext-rule
#show: intertext-rule

#set text(size: 12pt, font: "New Computer Modern Math")
#set par(justify: true, first-line-indent: 1em)
#set page(margin: 4em, numbering: "1")

// Title
#align(center)[
  #text(size: 1.2em)[= Algorithmic Trading with \ Reinforcement Learning]
  #v(0.5em)
  #text(size: 1.2em)[Third semester report]

  #v(0.5em)
  #text(size: 1.25em)[Leonardo Toffalini]
  #v(-0.5em)
  #text(size: 1em)[Supervised by András Lukács]
]
#v(2em)

#set heading(numbering: "1.1")

= Introduction
During this semester we continued where we left off after my undergraduate
thesis and the first two semesters. Given the length constraints of the present
report, we only focus on defining the problem at hand and briefly mention some
notable achievements.

Consider a modeled financial market wherein the price of a risky asset adheres
to an adapted process $S_t$, where $t in [0, T]$. In our case $S_t$ is a
fractional Brownian motion. The trader may trade at finite rates on the risky
asset, though they incur a temporary nonlinear price impact as a consequence.
The family of feasible strategies available to the trader is
$
  S(T) := {phi.alt : phi.alt "is a " RR"-valued optional process and" integral_0^T abs(phi.alt) dif u < infinity "a.s."}.
$

The trader's initial asset position is represented by $z = (z^0, z^1)$, where
$z^0$ is the number of units of the riskless asset, and $z^1$ represents the
number of units of risky assets.

The number of units of the risky asset at time $t in [0, T]$, after following
the strategy $phi.alt$ is given by
$
  X_t^1(phi.alt) := z^1 + integral_0^t phi.alt_u dif u.
$

The aggregate position in the riskless asset is defined in a comparable manner,
albeit incorporating the effect of price impact. The trader incurs a
superlinear penalty associated with the trading speed, as determined by
parameters $alpha > 1$ and $lambda > 0$. The aggregate position in the riskless
asset at time $t in [0, T]$ is given by
$
  X_t^0(phi.alt) := z^0 - integral_0^t phi.alt_u S_u dif u - integral_0^t lambda abs(phi.alt_u)^alpha dif u.
$

Let $cal(A)(T)$ be the family of feasible strategies starting with zero initial
capital, and with the final position composed exclusively of the riskless
asset, and a well-defined notion of expected terminal riskless asset position,
that is
$
  cal(A)(T) := {phi.alt in S(T) : X_T^1 = 0, quad EE[X_T^0(phi.alt)_(-)] < infinity},
$
where $x_(-) = -min(x, 0)$.

The objective of our problem is to identify the strategy $phi.alt in cal(A)(T)$
that realizes maximal expected profits of the riskless asset.

It can be shown that there exists an optimal strategy for any time horizon $T$
that achieves maximal returns @rasonyi_nika. It can also be shown that a simple
contrarian strategy in the anti persistent case, and a momentum strategy in the
persistent case with linear liquidation after $T\/2$ steps achieves
asymptotically optimal returns, that is of order $T^(H (1 + kappa) + 1)$
@rasonyi_nika, when $kappa -> 1\/(alpha - 1)$.

The goal of this project, and that of my undergraduate thesis, is to compete
with the analytical results by learning a strategy that compares in its
expected returns. We will learn such a strategy using reinforcement learning
(RL).

#import "plots.typ": *

= Previous work
== BSc and first semester
During my undergraduate thesis a PPO @ppo agent, trained separately for each
horizon, outperformed the analytical strategy for $T <= 512$ but not beyond. In
the first semester the environment was reimplemented in C on top of PufferLib
@suarez2025pufferlib (from about 1.5k to 1.5M steps per second), which made
large hyperparameter sweeps with CARBS @carbs possible, and the liquidation of
the accumulated position was fixed to a linear schedule.

== Second semester
The action space was made continuous (a Gaussian policy with a learnable
variance on top of an LSTM core), and the horizon $T$ was randomised during
training. In the anti-persistent case $H = 0.1$ the learnt policy earned 1.4 to 2.3 times
as much as the analytical strategy of @rasonyi_nika for $128 <= T <= 2048$, and
fell below it only for $T >= 131072$. In the persistent case $H in {0.8, 0.9}$, however, the
learnt policy stayed one to two orders of magnitude below the analytical
strategy. Both observations were left unexplained.

= Current work
This semester was spent on understanding *why* the learnt policy behaves as it
does, rather than on training larger models. The main finding is that both
open problems of the second semester have a single cause: the bound on the
trading speed that the reinforcement learning formulation imposes, but the
original problem does not.

== Exact evaluation of scripted strategies <sec:eval>
To compare the policy with analytical strategies on exactly the same footing, I
wrote a small headless evaluator in C that runs scripted strategies through the
training environment itself, so prices, friction and the forced liquidation are
identical to what the agent experiences. In the environment an episode with
horizon $T$ consists of $T$ trading steps followed by $T+1$ steps of linear
liquidation, so a full episode is $2T + 1$ steps long; prices are a fractional
Brownian motion sampled at integer times, $"Var"(S_t) = t^(2H)$ (the sample
standard deviation of $S_T$ matches $T^H$ to within 4%). All numbers below are
means over 2000 episodes with 95% confidence intervals.

This evaluation reproduced the analytical baseline of the second semester at
$H = 0.1$ (121, 279, 652, 1494 at $T = 128, ..., 1024$), so that comparison was
fair. It also uncovered four problems with last semester's evaluation:

- The plotted market bound was integrated over $[0, T]$, whereas an episode
  lasts $2T + 1$ steps. The correct bound is larger by about $2^(1 + 2H)$, that
  is $2.3 times$ for $H = 0.1$ and $6 times$ for $H = 0.8$. The conclusions do
  not change, since the policy is far below either.
- The analytical baseline plotted for $H = 0.8$ could not be reproduced: in the environment it earns 3.5 to 6 times less than shown. That comparison is
  withdrawn until the cause is found.
- The evaluation script logged the *mean* over a batch of episodes and copied
  it once per requested rollout, so no spread could be estimated. The
  environment now also logs $EE[X^2]$, from which standard deviations and
  confidence intervals follow.
- In the policy evaluation all environments share one fixed horizon. The
  normalised horizon feature, $(T - T_min) \/ (T_max - T_min)$, then became
  $0 \/ 0$, and the running observation normalisation, which is not saved with
  the checkpoint, was re-estimated from a batch of synchronised episodes, which
  maps the time features to zero. The horizon is now normalised by the training
  range, and the normalisation statistics are estimated on the training horizon
  distribution and frozen before evaluating. Both features were added in April
  2026, so second-semester numbers produced after that date may be affected.

== A bound for strategies with bounded trading speed
In the environment the agent's action is clipped to $[-K, K]$ with $K = 5$, so
the learnt strategy satisfies $abs(phi.alt_t) <= K$. The analytical strategy of
@rasonyi_nika has no such restriction: for $alpha = 2$ it trades
$abs(phi.alt_t) = abs(S_t)$, which for $H = 0.8$ is around $50$ already at
$t = 128$.

#block(inset: (x: 1em), stroke: (left: 1pt + gray))[
  *Proposition.* Let $z = (0, 0)$, $S$ a fractional Brownian motion with Hurst
  index $H$, and let $phi.alt in cal(A)(T)$ satisfy $abs(phi.alt_t) <= K$ for
  all $t in [0, T]$ almost surely. Then
  $
    X_T^0 (phi.alt) <= K integral_0^T abs(S_t) dif t quad "a.s.", quad "hence" quad
    EE[X_T^0 (phi.alt)] <= K sqrt(2/pi) T^(1+H)/(1+H).
  $

  _Proof._ Since $lambda > 0$, the friction term is non-positive, so
  $X_T^0 (phi.alt) = -integral_0^T phi.alt_u S_u dif u - lambda integral_0^T abs(phi.alt_u)^alpha dif u
  <= integral_0^T abs(phi.alt_u) abs(S_u) dif u <= K integral_0^T abs(S_u) dif u$.
  By Tonelli's theorem and $S_u ~ N(0, u^(2H))$, $EE abs(S_u) = sqrt(2/pi) u^H$,
  and integrating gives the claim. #h(1fr) $square$
]

In the environment the forced liquidation also respects the bound, because it
sells $abs(X_T^1)\/(T+1) <= K T\/(T+1) < K$ units per step, so the
proposition applies with the full episode length $2T + 1$ in place of $T$.

On the other hand, the market bound and the analytical strategy of
@rasonyi_nika grow like $T^(1 + H alpha\/(alpha - 1))$, i.e. $T^(1 + 2H)$ for
$alpha = 2$. Hence, *for any fixed cap $K$, the best capped strategy falls
behind the optimum by a factor that grows like $T^(H\/(alpha-1))$*. For
$H = 0.1$ this factor grows very slowly ($T^(0.1)$), which explains why the
learnt policy kept up with the baseline for a long time and fell behind only at
$T approx 10^5$. For $H = 0.8$ it grows like $T^(0.8)$, so the learnt policy is
behind from the start.

== Empirical check
@tab:exponents compares the growth exponents fitted on a log-log scale with the
predictions. The analytical strategy grows like $T^(1 + 2H)$ and the
$plus.minus 5$-capped strategy like $T^(1 + H)$, as predicted, for both values
of $H$. Loosening the cap moves the exponent continuously from the capped to the
uncapped value (@fig:cap). The learnt policies grow at the capped rate.

#figure(
  table(
    columns: 5,
    align: (left, center, center, center, center),
    table.header([*Strategy*], [*$H = 0.1$ fitted*], [*predicted*], [*$H = 0.8$ fitted*], [*predicted*]),
    [analytical, uncapped], [#exponent("0.1", "1", "0")], [$1.2$], [#exponent("0.8", "1", "0")], [$2.6$],
    [analytical $times 15$, uncapped], [#exponent("0.1", "15", "0")], [$1.2$], [#exponent("0.8", "15", "0")], [$2.6$],
    [best $plus.minus 5$-capped], [#exponent("0.1", "1000", "5")], [$1.1$], [#exponent("0.8", "1000", "5")], [$1.8$],
    [RL policy (S2)], [#policy-exponent("0.1", 0)], [$<= 1.1$], [#policy-exponent("0.8", 0)#super[\*]], [$<= 1.8$],
  ),
  caption: [Fitted exponent $beta$ in $EE[X_T^0] approx c T^beta$ for
  $T in [128, 8192]$ ($H = 0.1$) and $T in [128, 4096]$ ($H = 0.8$); policies
  on the horizons where they were evaluated. \*Read off the second semester
  plot, approximate.],
)<tab:exponents>

#figure(
  comparison-plot("0.1", width: 11cm, height: 7cm),
  caption: [$H = 0.1$: analytical strategy of @rasonyi_nika (scale 1), the same
  strategy scaled by 15, the best strategy with $abs(phi.alt) <= 5$, the
  proposition's bound for that cap, and the learnt policies. Error bars are 95%
  confidence intervals (2000 episodes); they are smaller than the markers for
  most points.],
)<fig:h01>

#figure(
  comparison-plot("0.8", width: 11cm, height: 7cm),
  caption: [$H = 0.8$: same strategies. The learnt policy (values read off the
  second semester plot) sits on the capped curve, below the capped bound, and
  1.5 to 2.5 orders of magnitude below the scaled analytical strategy.],
)<fig:h08>

== How close is the learnt policy to the capped optimum?
Among strategies of the form $phi.alt_t = "clip"(c dot "sgn"(S_t(H - 1\/2)) abs(S_t), -5, 5)$,
the best is essentially bang-bang ($c -> infinity$): trade the maximal amount
against (for $H < 1\/2$) or with (for $H > 1\/2$) the sign of the price. The
second semester policy reached 98%, 95%, 85% and 80% of this capped optimum at
$T = 128, 256, 512, 1024$, and its trajectories are indeed close to bang-bang.
Its two-fold advantage over the analytical baseline therefore comes from
trading at full speed, not from a better use of information, and it is bounded
by the proposition.

One later checkpoint (run `n7h26l8d`) earned 433, 922 and 1901 at
$T = 128, 256, 512$, 1.35 to 1.5 times the capped optimum of
283, 618 and 1404. If this is confirmed with the new evaluation, the agent must be using more than
the sign of the current price, e.g. the strong negative autocorrelation of the
increments at lag one, which matches the autocorrelation analysis of the second
semester.

== The scale of the analytical strategy
The analytical strategy is asymptotically optimal in its *rate*, but its
constant is not tuned. Multiplying it by a constant $c$, the expected profit is
maximised at $c^* approx 15$ for both $H = 0.1$ and $H = 0.8$, and $c^*$ does
not depend on $T$ (@fig:scale). This scaled strategy earns 7 to 9 times more
than the unscaled one. A heuristic explanation: both the trading gain and the
friction, including the friction of liquidating the accumulated position, scale
like $T^(1+2H)$, so the profit behaves like $T^(1 + 2H) (a c - b c^2)$, whose
maximiser does not depend on $T$. Deriving $c^*$ in closed form is left for
future work. The scaled strategy is the stronger and fairer baseline, and the
learnt policy is currently 3 to 5 times below it at $H = 0.1$.

#figure(
  scale-plot(width: 11cm, height: 6cm),
  caption: [Mean profit of $c dot phi.alt^"analytical"$ relative to $c = 1$,
  at three horizons. The optimum $c^* approx 15$ is the same for all horizons
  and both Hurst indices; for larger $c$ the friction dominates (profits turn negative from $c = 30$
  for $H = 0.1$ and from $c = 50$ for $H = 0.8$).],
)<fig:scale>

#figure(
  cap-plot(width: 11cm, height: 6.5cm),
  caption: [$H = 0.1$: the scaled analytical strategy ($c = 15$) under caps
  $K in {5, 10, 20, 40, infinity}$. Each doubling of $K$ raises the profit and
  the growth exponent towards the uncapped one.],
)<fig:cap>

== Removing the cap
The bound says that the agent cannot catch up with the optimum while its
trades are clipped to $plus.minus 5$. Simply widening the action bounds is a
poor fix: the policy outputs a Gaussian with initial standard deviation 1, so
exploration would be negligible on a scale of thousands. Instead the
environment now multiplies the clipped action by a configurable
`action_scale`, so the network keeps working with outputs of order one.

A second obstacle is that the training loop clamps rewards to $[-1, 1]$. With
the reward scale used so far ($10^(-3)$), the step and terminal rewards of
large positions saturate, so for $H = 0.8$ the agent cannot distinguish a good
episode from a much better one. The reward scale is now chosen per
configuration from the 99th percentile of the step profit and loss measured
with the scripted strategies.

The following runs were trained (all other settings as in the second
semester):

#figure(
  table(
    columns: 4,
    align: (left, center, center, left),
    table.header([*Run*], [*$H$*], [*Trade cap*], [*Reward scale*]),
    [`sem3_h01_scale4`], [0.1], [$plus.minus 20$], [$10^(-5)$],
    [`sem3_h01_scale10`], [0.1], [$plus.minus 50$], [$10^(-5)$],
    [`sem3_h08_cap5`], [0.8], [$plus.minus 5$], [$10^(-6)$],
    [`sem3_h08_scale2000`], [0.8], [$plus.minus 10^4$], [$5 dot 10^(-9)$],
  ),
  caption: [Training runs testing whether removing the cap (and the reward
  saturation) lets the agent pass the capped ceiling.],
)<tab:runs>

Each run trained for $5 dot 10^8$ steps (about 6.5 minutes on one RTX 4090)
and was evaluated at $T = 128, ..., 2048$ with 20480 episodes per horizon
(@fig:sem3-h01, @fig:sem3-h08, @tab:sem3). Note that $T = 2048$ lies outside
the training range $[128, 1024]$. Each configuration was trained once, so the
differences between runs carry seed noise that is not quantified yet.

#figure(
  table(
    columns: 6,
    align: (left, right, right, right, right, right),
    table.header([*Run*], [*$T = 128$*], [*$256$*], [*$512$*], [*$1024$*], [*$2048$*]),
    [$H = 0.1$, $plus.minus 20$], [255], [715], [1630], [3468], [7120],
    [$H = 0.1$, $plus.minus 50$], [1173], [2848], [6279], [13386], [27774],
    [analytical $times 15$], [900], [1985], [4892], [11097], [25448],
    table.hline(),
    [$H = 0.8$, $plus.minus 5$], [$3.9 dot 10^3$], [$1.6 dot 10^4$], [$5.0 dot 10^4$], [$8.5 dot 10^4$], [$3.8 dot 10^4$],
    [$H = 0.8$, $plus.minus 10^4$], [$-7.2 dot 10^4$], [$3.0 dot 10^6$], [$1.5 dot 10^7$], [$5.1 dot 10^7$], [$1.4 dot 10^8$],
    [best $plus.minus 5$-capped], [$1.1 dot 10^4$], [$4.0 dot 10^4$], [$1.3 dot 10^5$], [$5.2 dot 10^5$], [$1.8 dot 10^6$],
    [analytical $times 15$], [$5.8 dot 10^5$], [$3.7 dot 10^6$], [$2.1 dot 10^7$], [$1.5 dot 10^8$], [$8.7 dot 10^8$],
  ),
  caption: [Mean terminal profit of the new runs, with the references of
  @sec:eval. The 95% confidence intervals are within 3.5% of the mean for
  $H = 0.1$ and within 5% for $H = 0.8$, except for the $plus.minus 5$ run at
  $T = 2048$ (15%) and the $plus.minus 10^4$ run at $T = 128$
  ($-7.2 dot 10^4 plus.minus 3.8 dot 10^4$).],
)<tab:sem3>

#figure(
  sem3-plot("0.1"),
  caption: [$H = 0.1$: the new runs against the scripted references.],
)<fig:sem3-h01>

#figure(
  sem3-plot("0.8"),
  caption: [$H = 0.8$: the new runs against the scripted references. The
  $plus.minus 10^4$ run is negative at $T = 128$ and is therefore not shown there.],
)<fig:sem3-h08>

*$H = 0.1$.* With the cap at $plus.minus 50$ the agent earns 1.09 to 1.43 times
as much as the scaled analytical strategy at every horizon, including
$T = 2048$ outside its training range, and 8 to 10 times the second-semester
baseline. Since $c = 15$ is the best constant multiple of the analytical
strategy, the agent must use more than the current price, which matches the
earlier observation on run `n7h26l8d`; the anti-persistence of the increments
is the natural candidate. With the cap at $plus.minus 20$ the agent passes the
best $plus.minus 5$-capped strategy (by 10 to 17% for $T >= 256$), but reaches
only about 40% of the scaled analytical strategy capped at $plus.minus 20$, so
it does not use the larger cap fully.

*$H = 0.8$.* With the cap at $plus.minus 10^4$ the agent earns 75 to 115 times
the $plus.minus 5$ ceiling for $T = 256, ..., 1024$, which confirms that the cap
was the bottleneck. It earns 3 to 7 times the unscaled analytical strategy, but
only 0.33 to 0.80 times the scaled one, and its growth exponent between
$T = 256$ and $1024$ is 2.04 instead of 2.6, so the gap widens with $T$. At
$T = 128$ its mean is negative with a large variance: it trades too
aggressively for short horizons. Keeping the $plus.minus 5$ cap and only
lowering the reward scale did not help: that run reaches 16 to 39% of the
capped optimum, below the second-semester policy, and its policy entropy was
still high at the end of training, so it had not converged.

= Future work
- Repeat the runs of @tab:runs with several seeds, and tune the $H = 0.8$
  runs (short horizons with the cap lifted; convergence with the cap kept).
- Find out what the $H = 0.1$ policy uses beyond the current price, for
  instance by fitting its actions on lagged price increments.
- Derive the optimal scale $c^*$ analytically, including the cost of the
  forced liquidation.
- Repeat the analysis for other values of $alpha$ and $lambda$; the
  proposition predicts a gap growing like $T^(H\/(alpha - 1))$.
- Curriculum over the horizon distribution, as planned in the second semester.

#pagebreak()
#bibliography("refs.bib", full: true)
