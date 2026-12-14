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

#import "plots.typ": *
#show: lq.set-diagram(cycle: npg)

= Introduction
Consider a market in which the price $S_t$ of a risky asset follows a fractional
Brownian motion with Hurst index $H$ on $[0, T]$. A trader holds $X_t^1$ units
of the asset and $X_t^0$ units of cash, trades at a finite rate $phi.alt_t$,
and pays a temporary nonlinear price impact $lambda abs(phi.alt_t)^alpha$ with
$alpha > 1$ and $lambda > 0$:
$
  X_t^1(phi.alt) = integral_0^t phi.alt_u dif u, quad
  X_t^0(phi.alt) = - integral_0^t phi.alt_u S_u dif u - integral_0^t lambda abs(phi.alt_u)^alpha dif u .
$
The trader wants to maximise the expected terminal cash $EE[X_T^0(phi.alt)]$
over the strategies $cal(A)(T)$ that start and end with no position
($X_T^1 = 0$). Guasoni, Nika and Rásonyi @rasonyi_nika show that the simple
strategy
$
  phi.alt_t = "sgn"(S_t (H - 1\/2)) abs(S_t)^(1\/(alpha - 1))
$
followed by a linear liquidation is _asymptotically optimal_. It is contrarian
for $H < 1\/2$ and momentum for $H > 1\/2$. Its expected return grows like
$T^(1 + H alpha\/(alpha - 1))$, the best possible rate, and its Sharpe ratio is
bounded, insensitive to the horizon and asymmetric in $H$.

The goal of this project is to learn a trading strategy with reinforcement
learning (RL) that competes with this result on three fronts:
+ *fixed horizons*: earn at least as much as the analytical strategy for each finite $T$,
+ *rate*: grow at the optimal rate $T^(1 + H alpha\/(alpha-1))$,
+ *across $H$*: do both for every Hurst index, in expected return and in Sharpe ratio.
Since the optimum is known here, this setting tests the method: if RL matches a
provably optimal strategy, we can trust it more in market models where no
optimal strategy is known.
Henceforth, $alpha = 2$ and $lambda = 0.01$, so the optimal rate is $T^(1 + 2H)$.

= Previous work
In my BSc thesis a PPO @ppo agent, trained separately for each horizon, beat
the analytical strategy for $T <= 512$. In the first semester we rewrote the
environment in C on PufferLib @suarez2025pufferlib, which sped up the
simulation from 1.5k to 1.5M steps per second. In the second semester we made
the actions continuous and randomised the horizon, so that one policy could
serve all $T$. That policy beat the analytical strategy by a factor of 1.4 to
2.3 for $H = 0.1$ and $T <= 2048$, but fell behind it for $T >= 131072$. For
$H in {0.8, 0.9}$ its return stayed one to two orders of magnitude below that
of the analytical strategy. Both observations were unexplained.

= Method
== Environment, policy and training <sec:env>
Time is discrete. An episode of horizon $T$ has $T$ trading steps followed by a
linear liquidation of the position over $T + 1$ steps, which the agent does not
control. Prices are exact fBm samples at integer times. The policy is an LSTM
trained with PPO. It outputs the mean of a Gaussian distribution with a learned
standard deviation, and the action is sampled from this distribution, clipped
to $[-5, 5]$ and multiplied by a per-$H$ `action_scale`. The trade is therefore
capped at $abs(phi.alt_t) <= K = 5 dot "action_scale"$, and @sec:cap explains
why this cap matters. The reward is the one-step mark-to-market change of
wealth, $X_(t+1)^1 (S_(t+1) - S_t) - lambda abs(phi.alt_t)^alpha$, multiplied
by a per-$H$ reward scale so that it stays inside the $[-1, 1]$ clamp of the
training loop. We train one policy per $H$ for $5 dot 10^8$ steps (about
7 minutes on one RTX 4090), drawing $T$ uniformly from $[128, 1024]$ in every
episode.

We set the cap to $K = 3 tilde(c) dot 1024^H$, which is three standard
deviations of the price at the longest training horizon times a grid estimate
$tilde(c)$ of the best constant multiple of the analytical strategy
(@sec:cstar), #(Hs.map(H => [$#cgrid.at(H)$ ($H = #H$)]).join[, ]). We set the reward scale
to $0.5$ divided by the expected return of that strategy at $T = 1024$. This
rule failed for $H in {0.6, 0.7}$, where the policies lost money at every
horizon, so for these two values we use a cap 10 and 4 times smaller,
respectively.

*The terminal reward.* In the first runs, as in the second semester, we
replaced the reward of the last step with the whole terminal cash, after the
forced liquidation. This counts the trading return twice, once through the
dense rewards and once at the end. The cost of unwinding the position counts
only once, through a single delayed reward. With $gamma = 0.999$ and GAE
$lambda = 0.99$, credit reaches only about $1\/(1 - gamma lambda) approx 90$
steps back, so most of the trades that built the position never see this cost.
The _fixed reward_ removes the double count and charges the liquidation
friction when the position is built. Every trading step adds
$Phi(X_(t+1)^1) - Phi(X_t^1)$ to the reward, where
$Phi(x) = -lambda (T + 1) abs(x \/ (T + 1))^alpha$ is the friction of
liquidating $x$ over $T + 1$ steps, and the last step adds only the price P&L
of the liquidation. The rewards of an episode then sum exactly to its terminal
cash (checked numerically to $10^(-4)$ relative error), and by the shaping
theorem of @ng1999shaping (with $gamma = 1$) the optimal policy is unchanged.
We also tried training on horizons up to $4096$ with the old reward. It was
worse for $H = 0.1$ and diverged for $H = 0.8$.

== Benchmarks and evaluation <sec:eval>
We compare the learnt policies with three scripted strategies, which a
separate C evaluator runs through the same environment:
- *paper's strategy*: the strategy of @rasonyi_nika above.
- *paper $times c^*$*: the same strategy multiplied by the constant $c^*$ that
  maximises the expected return. The paper's strategy has the optimal rate but
  not the optimal constant. @sec:cstar shows that $c^*$ is unique and does not
  depend on $T$, and gives its values.
- *best $plus.minus 5$*: the paper's strategy clipped to $abs(phi.alt) <= 5$,
  the best strategy of this form that last semester's agent could reach.

We evaluate every strategy at 29 horizons $T = 128 dot 2^(k\/4)$,
$k = 0, ..., 28$, from 128 to 16384, with 2000 episodes per horizon for the
scripted strategies and 4096 for the policies. The Sharpe ratio of a strategy
is the mean of its terminal return divided by its standard deviation over
episodes.

Building this evaluation uncovered four problems with the earlier one. The
evaluation script recorded only batch means. The market bound shown in the
second semester was integrated over $T$ instead of the $2T + 1$ steps of an
episode. The observation of the horizon was $0\/0$ when the horizon was fixed.
Finally, the running observation normalisation was re-estimated on
synchronised evaluation episodes, which maps the time features to zero. We
fixed all four. The last two were introduced in April 2026, so second-semester
numbers produced after that date may be affected.

= Why the trade cap matters <sec:cap>
#block(inset: (x: 1em), stroke: (left: 1pt + gray))[
  *Proposition.* If $phi.alt in cal(A)(T)$ satisfies $abs(phi.alt_t) <= K$
  almost surely, then
  $
    X_T^0 (phi.alt) <= K integral_0^T abs(S_t) dif t quad "a.s.", quad "hence" quad
    EE[X_T^0 (phi.alt)] <= K sqrt(2/pi) T^(1+H)/(1+H).
  $
  *Proof:* The friction term is non-positive, so
  $X_T^0 (phi.alt) <= integral_0^T abs(phi.alt_u) abs(S_u) dif u <= K integral_0^T abs(S_u) dif u$.
  Taking expectations and exchanging them with the integral by Tonelli's theorem, we get
  $
    EE[X_T^0 (phi.alt)] <= K integral_0^T EE abs(S_u) dif u
      = K sqrt(2/pi) integral_0^T u^H dif u
      = K sqrt(2/pi) T^(1+H)/(1+H),
  $
  using the well-known fact that $EE abs(S_u) = sqrt(2\/pi) dot u^H$ for a
  fractional Brownian motion $S_u$. #h(1fr) $square$
]
The forced liquidation respects the cap, so the bound holds in the environment
with $2T + 1$ in place of $T$. Any strategy with a fixed cap therefore grows at
most like $T^(1 + H)$, while the optimum grows like $T^(1 + 2H)$, so a fixed
cap loses a factor $T^(H \/ (alpha - 1))$. This explains last semester's
results. With $K = 5$ the gap opens slowly for $H = 0.1$, so the policy fell
behind only at very long horizons, while for $H = 0.8$ it opens immediately.
The scripted strategies confirm both rates at every $H$ (@fig:exp, circles and
diamonds). The proposition also means that no fixed cap can match the optimal
rate for _all_ $T$. A cap only moves the horizon where the capped strategy
falls behind, which is why we set it from the longest training horizon.

= The best multiple of the analytical strategy <sec:cstar>
The paper's strategy has the optimal rate, but nothing fixes its constant.
Multiplying it by $c > 0$ keeps the rate, and the return depends on $c$ in a
simple way.

#block(inset: (x: 1em), stroke: (left: 1pt + gray))[
  *Proposition.* Let $phi.alt$ be the paper's strategy on $[0, T]$ followed by
  a linear liquidation over $[T, 2T]$, and let $f(c) = EE[X_(2T)^0 (c phi.alt)]$. Then
  $
    f(c) = A c - B c^alpha, quad
    A = EE[-integral_0^(2T) phi.alt_u S_u dif u], quad
    B = lambda EE[integral_0^(2T) abs(phi.alt_u)^alpha dif u] > 0,
  $
  so $f$ is strictly concave on $[0, infinity)$. If $A > 0$, its unique
  maximiser is $c^* = (A \/ (alpha B))^(1\/(alpha - 1))$, and $c^*$ does not
  depend on $T$.

  *Proof:* The liquidation trades at the constant rate $-X_T^1 \/ T$, and
  $X_T^1$ is linear in the strategy, so $c phi.alt$ trades at $c$ times the rate
  of $phi.alt$ on all of $[0, 2T]$. By the definition of $X^0$, pathwise
  $X_(2T)^0 (c phi.alt) = c G - c^alpha F$ with
  $G = -integral_0^(2T) phi.alt_u S_u dif u$ and
  $F = lambda integral_0^(2T) abs(phi.alt_u)^alpha dif u >= 0$. Both are
  integrable because $S$ is Gaussian, and taking expectations gives $f$, with
  $B = EE F > 0$ since $phi.alt$ is not almost surely zero. As $c^alpha$ is
  strictly convex for $alpha > 1$, $f$ is strictly concave, and
  $f'(c) = A - alpha B c^(alpha - 1) = 0$ gives $c^*$.

  For the second claim, write $phi.alt_t = g(S_t)$ on $[0, T]$ with
  $g(x) = "sgn"(x (H - 1\/2)) abs(x)^(1\/(alpha - 1))$, so that
  $g(k x) = k^(1\/(alpha - 1)) g(x)$ for $k > 0$. By self-similarity,
  $(S_(T u))_(u >= 0)$ has the law of $(T^H S_u)_(u >= 0)$. Hence, jointly in
  $u in [0, 2]$, $(phi.alt_(T u), S_(T u))$ has the law of
  $(T^(H\/(alpha - 1)) phi.alt_u^((1)), T^H S_u)$, where $phi.alt^((1))$ is
  the strategy for $T = 1$; the liquidation rate scales in the same way. The
  substitution $t = T u$ then gives
  $
    A(T) = T^(1 + H alpha\/(alpha - 1)) A(1), quad
    B(T) = T^(1 + H alpha\/(alpha - 1)) B(1),
  $
  so $A(T) \/ B(T)$, and with it $c^*$, does not depend on $T$. #h(1fr) $square$
]
With $alpha = 2$ the return is a parabola, $f(c) = A c - B c^2$, and
$c^* = A \/ (2B)$. The environment discretises this model, with prices at
integer times and a liquidation over $T + 1$ steps, so there both claims hold
only approximately. We checked them on a grid of 11 multiples
$c in [1, 30]$ at $T in {128, 512, 2048}$ for every $H$ (@fig:scale).
Every $c$ is evaluated on the same price paths, so the sample means are an
exact parabola in $c$ too: a least-squares fit of $A c - B c^2$ reproduces
every grid point up to the rounding of the output. The fitted $c^*$ differs
from its mean over the three horizons by at most 4%, except for
$H in {0.4, 0.6}$ (9% and 11%), where $A$ is small and its estimate noisy.
The values of $c^*$, averaged over the three horizons, are
#(Hs.map(H => [$#cstar.at(H)$ ($H = #H$)]).join[, ]), and the benchmark
paper $times c^*$ uses them. Near its maximum $f$ is flat:
$f(c) \/ f(c^*) = 1 - (c\/c^* - 1)^2$, so an error of 20% in $c^*$ costs only
4% of the return.

#figure(
  scale-plot(width: 11cm, height: 7cm),
  caption: [Return of the paper's strategy multiplied by $c$, relative to
  $c = 1$, at $T = 128$, $512$ and $2048$ (three lines per colour). For a fixed
  $H$ the lines coincide, so $c^*$ does not depend on $T$.],
)<fig:scale>

= Results
For each $H$ we ran several training variants: the old and the fixed reward of
@sec:env, a curriculum that starts from the policy of a neighbouring $H$
farther from $1\/2$, and $4 times$ more training steps. The figures show the
best of them for each $H$: the old reward for $H in {0.1, 0.2, 0.3, 0.8}$, the
curriculum for $H = 0.4$, $4 times$ more steps for $H = 0.6$ and the fixed
reward for $H in {0.7, 0.9}$. All results are single training runs.

== Fixed horizons
@fig:fine shows the expected return of the learnt policies against $T$, and
@fig:ratio shows their ratio to the paper's strategy. For $H <= 0.4$ the
policy beats the paper's strategy at all 29 horizons, by a factor that shrinks
with $T$: from 14 to 7 for $H = 0.1$, 10 to 2.7 for $H = 0.2$, 4 to 1.8 for
$H = 0.3$ and 3.6 to 1.6 for $H = 0.4$. For $H = 0.1$ and $H = 0.4$ it also
beats the best rescaled strategy at $T = 1024$, by factors of 1.4 and 1.3. For
$H = 0.2$ and $0.3$ it reaches 94% and 71% of it. For $H in {0.8, 0.9}$ the
policy loses money at the shortest horizons, then beats the paper's strategy
from $T = 256$ and $T = 152$ respectively up to $16384$, by factors of up to 5
and 17. At $T = 1024$, however, it reaches only 26% and 56% of the rescaled
strategy.
For $H in {0.6, 0.7}$ the policy beats the paper's strategy only inside the
training range ($T <= 609$ and $T <= 1218$) and falls behind beyond it.
Training near $H = 1\/2$ was tried and largely fails. At $H = 1\/2$ the price
is a Brownian motion, a martingale, so no strategy earns anything in
expectation, and close to it only a small part of the next price move is
predictable: a linear predictor from the last 128 increments explains 2 to 3%
of its variance for $H in {0.4, 0.6}$, against 30% for $H = 0.1$. Every
reward then carries the unpredictable part of the move times the position, so
the policy gradient has to find a small mean in a large noise. More training,
a curriculum over $H$ and a reward with the predictable part of the move in
place of the realised one fixed $H = 0.4$, but none of them got
$H in {0.6, 0.7}$ past the training range.

#figure(
  grid(columns: 2, gutter: 0.5em, fine-plot("0.1"), fine-plot("0.8", legend: false)),
  caption: [Expected return against the horizon for two Hurst indices. The
  dotted line marks the longest training horizon. 95% confidence intervals are
  smaller than the markers.],
)<fig:fine>

#figure(
  ratio-plot(),
  caption: [Return of the learnt policy divided by that of the paper's strategy.
  Above the dashed line the policy wins.],
)<fig:ratio>

== Growth rate
@fig:exp compares the growth exponents. The exponents of the policies have to
be read with care, because a policy that is much better than the benchmark at
short horizons has a flatter curve even if it is better everywhere. For $H = 0.1$ and $0.2$ the fitted exponents (1.06
and 1.12 inside the training range) lie at or below the capped rate $1 + H$,
and the advantage over the paper's strategy shrinks slowly with $T$ (@fig:ratio).
For $H = 0.8$ the exponent between $T = 1024$ and $16384$ is 2.59, on the
optimal rate $1 + 2H = 2.6$, because the policy has not yet reached the cap
there (none of its trades is within 2% of it). For $H = 0.9$ it is 2.26
against 2.8. Inside the training range the exponents for $H in {0.4, 0.8}$
exceed $1 + 2H$, an artefact of the weaker results at the shortest horizons.
By the proposition, all these policies eventually grow at most like
$T^(1+H)$, and the cap only decides from which horizon on.

#figure(
  grid(columns: 2, gutter: 0.5em, growth-plot("0.1"), growth-plot("0.8", legend: false)),
  caption: [Expected return divided by the optimal rate $T^(1+2H)$. A strategy
  growing at the optimal rate is flat. The grey lines through the RL point at
  $T = 1024$ fall at the rate $1 + H$ of any fixed cap and at the rate 1.],
)<fig:growth>

#figure(
  exp-H-plot(),
  caption: [Fitted exponent $beta$ in $EE[X_T^0] prop T^beta$ for the scripted
  strategies over $T in [128, 16384]$, and for the learnt policies inside
  ($T <= 1024$) and beyond ($T >= 1024$) the training range.],
)<fig:exp>

== Sharpe ratios across $H$
@fig:sharpe compares the Sharpe ratios at $T = 1024$. The benchmarks'
Sharpe ratios are bounded and asymmetric in $H$, consistent with
@rasonyi_nika. They are smallest near $H = 1\/2$ and larger for $H < 1\/2$ than
for $1 - H$. For $H <= 0.4$ the learnt policies have higher Sharpe ratios than all
benchmarks: 14.7 against 1.07 for $H = 0.1$, 5.0 against 0.63 for $H = 0.2$,
0.82 against 0.38 for $H = 0.3$ and 0.23 against 0.17 for $H = 0.4$. The
fixed-reward runs, which earn less there, have even higher ones (8.8, 2.3 and
0.42 for $H = 0.2, 0.3, 0.4$). For $H >= 0.6$ the policies' Sharpe ratios are
below that of the paper's strategy (0.22 against 0.49 for $H = 0.8$) or equal to it
($H = 0.9$). Unlike the benchmarks, whose Sharpe ratio does not depend on $T$,
the policies' Sharpe ratio does: for $H = 0.1$ it rises from 3.0 at $T = 128$
to 21.6 at $T = 4096$ and falls to 8.9 at $T = 16384$.

#figure(
  sharpe-H-plot(1024),
  caption: [Sharpe ratio of the terminal return at $T = 1024$.],
)<fig:sharpe>

== What did the policy learn?
To see whether the policy rediscovered the analytical strategy, we recorded
the prices and the policy's mean trades for 2048 episodes at fixed horizons. We
then regressed the trade on the price $S_t$ alone, and on $S_t$ together with
the last three price increments $Delta S_(t-k) = S_(t-k) - S_(t-k-1)$.
The policy has learnt the _sign structure_ of the analytical strategy but
not its form (@fig:strategy, @tab:fit). For $H < 1\/2$ it sells when the
price is high and buys when it is low, and for $H > 1\/2$ the opposite, as the
paper's strategy does. Its correlation with the paper's strategy is 0.33 to
0.67. But the price
level alone explains only 11 to 45% of the variance of the policy's trades.
Adding the last three price increments raises this to 58 to 71% for
$H <= 0.2$ (less for larger $H$), with large coefficients of the same sign as
the level: the policy trades against recent moves when increments are
anti-persistent ($H < 1\/2$) and with them when they are persistent. This
makes sense at a finite horizon. The conditional mean of the next fBm increment
depends on the whole past, with most of the weight on the recent increments,
while the paper's strategy uses only the current price and is optimal only up
to a constant factor as $T -> infinity$. The policy never trades at its cap.
Its trades are much larger than those of the paper's strategy ($c = 1$) and
lie between it and the rescaled strategy (@fig:path).

#figure(
  path-plot(rl-tags.at("0.1") + "_T1024", "0.1"),
  caption: [The policy's trade and the rescaled analytical trade over the
  first 200 steps of one episode, $H = 0.1$, $T = 1024$.],
)<fig:path>

#figure(
  grid(columns: 2, gutter: 0.5em,
    strategy-plot(rl-tags.at("0.1") + "_T1024", "0.1"),
    strategy-plot(rl-tags.at("0.8") + "_T1024", "0.8", legend: false)),
  caption: [Mean trade of the learnt policy per price bin ($plus.minus$ one
  standard deviation within the bin) and the analytical trade, at $T = 1024$.],
)<fig:strategy>

#figure(
  table(
    columns: 6,
    align: (center, right, right, right, right, right),
    table.header([*$H$*], [*corr. with paper*], [*$R^2$, price*], [*$R^2$, + increments*],
      [*coef. $S_t$*], [*coef. $Delta S_t$*]),
    ..rl-Hs.map(H => {
      let tag = rl-tags.at(H) + "_T1024"
      let p = fit-row(tag, "price")
      let q = fit-row(tag, "price+increments")
      ([#H], [#fmt(float(p.corr_with_analytic))], [#fmt(float(p.r2))], [#fmt(float(q.r2))],
        [#fmt(coef(q, "S"))], [#fmt(coef(q, "dS_lag0"))])
    }).flatten(),
  ),
  caption: [Least-squares fits of the policy's mean trade at $T = 1024$.],
)<tab:fit>

= Conclusion
Last semester's gap at long horizons and large $H$ was not a failure of
learning but a consequence of the trade cap: with any fixed cap the return can
grow at most like $T^(1+H)$, while the optimum grows like $T^(1+2H)$. With the
cap set from the longest training horizon, one policy per Hurst index:
- beats the asymptotically optimal strategy of @rasonyi_nika by factors of
  1.6 to 17, also far outside the training range. It wins at every horizon from
  128 to 16384 for $H <= 0.4$, and from $T approx 250$ ($H = 0.8$) and
  $T approx 150$ ($H = 0.9$) up to 16384. For $H in {0.6, 0.7}$ it wins only
  inside the training range.
- for $H in {0.1, 0.4}$ also beats the best constant multiple of that strategy
  at $T = 1024$,
- grows at the optimal rate up to $T = 16384$ for $H = 0.8$, but not for
  small $H$, where its advantage shrinks with $T$,
- has a higher Sharpe ratio than the benchmarks for $H <= 0.4$ and a lower or
  equal one for $H >= 0.6$,
- learnt the sign structure of the analytical strategy (contrarian for
  $H < 1\/2$, momentum for $H > 1\/2$) but bases its trades largely on
  recent price increments rather than on the price level alone.
So where the optimum is known, RL beats it at almost every horizon, inside and
well beyond the training range, for $H <= 0.4$ and $H >= 0.8$. This supports
using the same approach where no optimum is known, as long as the signal is
comparably strong. The results also have clear limits. Because of the cap, the
asymptotic rate is $1 + H$, so the comparison of rates holds only within a
range of horizons. For $H in {0.6, 0.7}$ the method works only inside the
training range, and the cap needed per-$H$ tuning. For $H >= 0.8$ the
policies lose money at the shortest horizons. Finally, each result is a single
training run, the best of several variants for each $H$, so the figures are on
the optimistic side.

= Future work
- Several seeds per $H$ and variant, and confidence intervals on the fitted exponents.
- $H in {0.6, 0.7}$ beyond the training range: training on longer horizons
  with the fixed reward, possibly with a curriculum over the horizon.
- Market models without a known optimal strategy (e.g. other Gaussian processes
  or rough volatility @gatheral2014volatilityrough), now that the method is
  validated where the optimum is known.

#bibliography("refs.bib", full: true)
