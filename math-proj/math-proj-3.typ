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

= Introduction
Consider a market in which the price of a risky asset follows a fractional
Brownian motion $S_t$ with Hurst index $H$, $t in [0, T]$. A trader holds
$X_t^1$ units of the asset and $X_t^0$ units of cash, trades at a finite rate
$phi.alt_t$, and pays a temporary nonlinear price impact $lambda abs(phi.alt_t)^alpha$,
$alpha > 1$, $lambda > 0$:
$
  X_t^1(phi.alt) = integral_0^t phi.alt_u dif u, quad
  X_t^0(phi.alt) = - integral_0^t phi.alt_u S_u dif u - integral_0^t lambda abs(phi.alt_u)^alpha dif u .
$
Among the strategies $cal(A)(T)$ that start and end with no position
($X_T^1 = 0$), the goal is to maximise the expected terminal cash
$EE[X_T^0(phi.alt)]$. Guasoni, Nika and Rásonyi @rasonyi_nika show that the
simple strategy
$
  phi.alt_t = "sgn"(S_t (H - 1\/2)) abs(S_t)^(1\/(alpha - 1)),
$
contrarian for $H < 1\/2$ and momentum for $H > 1\/2$, followed by a linear
liquidation, is _asymptotically optimal_: its expected profit grows like
$T^(1 + H alpha\/(alpha - 1))$, the best possible rate, and its Sharpe ratio is
bounded, insensitive to the horizon and asymmetric in $H$.

The goal of this project is to learn a trading strategy with reinforcement
learning (RL) that competes with this result on three fronts:
+ *fixed horizons*: earn at least as much as the analytical strategy for each finite $T$;
+ *rate*: grow at the optimal rate $T^(1 + H alpha\/(alpha-1))$;
+ *across $H$*: do both for every Hurst index, in expected profit and in Sharpe ratio.
Because here the optimum is known, this setting serves as a validation of the
method: if RL matches a provably optimal strategy where ground truth exists, we
can be more confident in it for market models where no such result is known.
Throughout, $alpha = 2$ and $lambda = 0.01$, so the optimal rate is $T^(1 + 2H)$.

= Previous work
In my BSc thesis a PPO @ppo agent, trained separately for each horizon, beat
the analytical strategy for $T <= 512$. In the first semester the environment
was rewritten in C on PufferLib @suarez2025pufferlib (1.5k to 1.5M steps per
second). In the second semester the actions became continuous and the horizon
was randomised, so that one policy serves all $T$. That policy beat the
analytical strategy by 1.4 to 2.3 times for $H = 0.1$ and $T <= 2048$, but fell
behind for $T >= 131072$, and for $H in {0.8, 0.9}$ it stayed one to two orders
of magnitude below. Both observations were unexplained.

= Method
== Environment, policy and training
Time is discrete. An episode of horizon $T$ has $T$ trading steps followed by a
linear liquidation of the position over $T + 1$ steps, which the agent does not
control. Prices are exact fBm samples (circulant embedding) at integer times. The
policy is an LSTM with a Gaussian head trained with PPO; its action is clipped
to $[-5, 5]$ and multiplied by a per-$H$ `action_scale`, so the trade is capped
at $abs(phi.alt_t) <= K = 5 dot "action_scale"$ (@sec:cap explains why the cap
matters). The reward is the one-step mark-to-market change of wealth plus the
terminal cash, multiplied by a per-$H$ reward scale so that it stays inside the
$[-1, 1]$ clamp of the training loop. One policy is trained per $H$ for
$5 dot 10^8$ steps (about 7 minutes on one RTX 4090), with $T$ drawn uniformly
from $[128, 1024]$ in every episode.

The cap is set to $K = 3 c^* dot 1024^H$, three standard deviations of the
price at the longest training horizon times the best constant multiple $c^*$ of
the analytical strategy (below), and the reward scale to $0.5$ divided by the
expected profit of that strategy at $T = 1024$. This rule failed for
$H in {0.6, 0.7}$, where the policies lost money at every horizon; for these and
for $H = 0.4$ runs with caps 4 and 10 times smaller were also trained, and the
best run per $H$ is reported (cap divided by 10 for $H = 0.6$, by 4 for
$H = 0.7$, the original cap for $H = 0.4$). Training on horizons up to
$4096$ was also tried: it was worse for $H = 0.1$ and diverged for $H = 0.8$,
where the cost of liquidating a large position reaches the agent only through
the delayed terminal reward.

== Benchmarks and evaluation <sec:eval>
The learnt policies are compared with three scripted strategies, run through
the same environment by a separate C evaluator:
- *paper's strategy*: the strategy of @rasonyi_nika above;
- *paper $times c^*$*: the same strategy multiplied by the constant $c^*$ that
  maximises the expected profit. The paper's strategy is optimal in rate, not in
  its constant; $c^*$ does not depend on $T$ but on $H$:
  #(Hs.map(H => [$#cstar.at(H)$ ($H = #H$)]).join[, ]);
- *best $plus.minus 5$*: the paper's strategy clipped to $abs(phi.alt) <= 5$,
  the best strategy of its form available to last semester's agent.

Every strategy is evaluated at 29 horizons $T = 128 dot 2^(k\/4)$,
$k = 0, ..., 28$, from 128 to 16384 (2000 episodes per horizon for the scripted
strategies, 4096 for the policies). The Sharpe ratio of a strategy is the mean
of its terminal profit divided by the standard deviation over episodes.

Building this evaluation uncovered several problems with the earlier one: the
evaluation script recorded only batch means; the market bound shown in the
second semester was integrated over $T$ instead of the $2T + 1$ steps of an
episode; the observation of the horizon was $0\/0$ when the horizon was fixed;
and the running observation normalisation was re-estimated on synchronised
evaluation episodes, which maps the time features to zero. All four are fixed.
Since the last two were introduced in April 2026, second-semester numbers
produced after that date may be affected.

= Why the trade cap matters <sec:cap>
#block(inset: (x: 1em), stroke: (left: 1pt + gray))[
  *Proposition.* If $phi.alt in cal(A)(T)$ satisfies $abs(phi.alt_t) <= K$
  almost surely, then
  $
    X_T^0 (phi.alt) <= K integral_0^T abs(S_t) dif t quad "a.s.", quad "hence" quad
    EE[X_T^0 (phi.alt)] <= K sqrt(2/pi) T^(1+H)/(1+H).
  $
  _Proof._ The friction term is non-positive, so
  $X_T^0 (phi.alt) <= integral_0^T abs(phi.alt_u) abs(S_u) dif u <= K integral_0^T abs(S_u) dif u$.
  Taking expectations, Tonelli's theorem lets us exchange $EE$ and $integral_0^T$,
  as the integrand is non-negative. Since $S_u tilde cal(N)(0, u^(2H))$, we have
  $EE abs(S_u) = u^H EE abs(Z) = sqrt(2\/pi) u^H$ with $Z tilde cal(N)(0, 1)$, and
  $integral_0^T u^H dif u = T^(1+H)\/(1+H)$. #h(1fr) $square$
]
The forced liquidation respects the cap, so the bound holds in the environment
with $2T + 1$ in place of $T$. Any strategy with a fixed cap therefore grows at
most like $T^(1 + H)$, while the optimum grows like $T^(1 + 2H)$: a fixed cap
loses a factor $T^(H \/ (alpha - 1))$. This explains last semester's results.
With $K = 5$ the gap opens slowly for $H = 0.1$, so the policy fell behind only
at very long horizons, and immediately for $H = 0.8$. The scripted strategies
confirm both rates at every $H$ (@fig:exp, circles and diamonds). It also means
that no fixed cap can match the optimal rate for _all_ $T$; a cap only moves
the horizon where the capped strategy falls behind. This is why the cap is set
from the longest training horizon.

= Results
== Fixed horizons
@fig:fine shows the expected profit of the learnt policies against $T$ and
@fig:ratio their ratio to the paper's strategy.
For $H <= 0.3$ the policy beats the paper's strategy at all 29 horizons, by a
factor of 14 to 7 for $H = 0.1$, 10 to 2.7 for $H = 0.2$ and 4 to 1.8 for
$H = 0.3$, the factor shrinking with $T$. For $H = 0.1$ it also beats the
best rescaled strategy, by a factor of 1.4 at $T = 1024$; for $H = 0.2$ and
$0.3$ it reaches 94% and 71% of it. For $H in {0.8, 0.9}$ the policy loses
money at the shortest horizons, then beats the paper's strategy from
$T approx 300$ up to $16384$ by a factor of 2 to 4, but stays at about 30% of
the rescaled strategy. Near $H = 1\/2$ the method does not work: for
$H in {0.4, 0.6, 0.7}$ the policy beats the paper's strategy only on a narrow
range of short horizons ($T in [512, 1024]$, $[128, 304]$ and $[304, 609]$
respectively) and falls far behind beyond it. There the profit opportunity is
smallest relative to the noise: the benchmarks' Sharpe ratio is about 0.17 at
$H = 0.4$ and $0.6$, against 1.07 at $H = 0.1$.

#figure(
  grid(columns: 2, gutter: 0.5em, fine-plot("0.1"), fine-plot("0.8", legend: false)),
  caption: [Expected profit against the horizon for two Hurst indices. The
  dotted line marks the longest training horizon. 95% confidence intervals are
  smaller than the markers.],
)<fig:fine>

#figure(
  ratio-plot(),
  caption: [Profit of the learnt policy divided by that of the paper's strategy.
  Above the dashed line the policy wins.],
)<fig:ratio>

== Growth rate
@fig:exp compares the growth exponents.
The exponents of the policies have to be read with care: a policy that is
much better at short horizons than the benchmark has a flatter curve even if
it is better everywhere. For $H = 0.1$ and $0.2$ the fitted exponents (1.06
and 1.12 inside the training range) lie at or below the capped rate $1 + H$,
and the advantage over the paper's strategy shrinks slowly with $T$ (@fig:ratio).
For $H = 0.8$ the exponent between $T = 1024$ and $16384$ is 2.59, on the
optimal rate $1 + 2H = 2.6$, because the cap is not yet reached
there (no trade of the policy is within 2% of it). For $H = 0.9$ it is 2.38
against 2.8. Inside the training range the exponents for $H >= 0.8$ exceed
$1 + 2H$, an artefact of the losses at short horizons. By the proposition, all
these policies eventually grow at most like $T^(1+H)$; the cap only decides where.

#figure(
  exp-H-plot(),
  caption: [Fitted exponent $beta$ in $EE[X_T^0] prop T^beta$ for the scripted
  strategies over $T in [128, 16384]$, and for the learnt policies inside
  ($T <= 1024$) and beyond ($T >= 1024$) the training range.],
)<fig:exp>

== Sharpe ratios across $H$
@fig:sharpe compares the Sharpe ratios at $T = 1024$. The benchmarks'
Sharpe ratios are bounded and asymmetric in $H$, consistent with
@rasonyi_nika: smallest near $H = 1\/2$ and larger for $H < 1\/2$ than for
$1 - H$. The learnt policies have
much higher Sharpe ratios for small $H$: 14.7 against 1.07 for $H = 0.1$, 5.0
against 0.63 for $H = 0.2$, 0.82 against 0.38 for $H = 0.3$. For $H >= 0.7$
they are below the benchmarks (0.22 against 0.49 for $H = 0.8$); for $H = 0.6$
the policy's is higher (0.31 against 0.17) but its profit is far smaller beyond $T = 304$. Unlike the
benchmarks, whose Sharpe ratio does not depend on $T$, the policies' Sharpe
ratio does: for $H = 0.1$ it rises from 3.0 at $T = 128$ to 21.6 at $T = 4096$ and
falls to 8.9 at $T = 16384$.

#figure(
  sharpe-H-plot(1024),
  caption: [Sharpe ratio of the terminal profit at $T = 1024$.],
)<fig:sharpe>

== What did the policy learn?
To see whether the policy rediscovered the analytical strategy, the prices and
the policy's mean trades were recorded for 2048 episodes at fixed horizons, and
the trade was regressed on the price $S_t$ alone and on $S_t$ together with the
last three price increments $Delta S_(t-k) = S_(t-k) - S_(t-k-1)$.
The policy has learnt the _sign structure_ of the analytical strategy but
not its form (@fig:strategy, @tab:fit). For $H < 1\/2$ it sells when the
price is high and buys when it is low, and for $H > 1\/2$ the opposite, as the
paper's strategy does; the correlation with it is 0.3 to 0.7 (0.2 for $H in {0.6, 0.7}$). But the price
level alone explains only 4 to 45% of the variance of the policy's trades.
Adding the last three price increments raises this to 58 to 71% for
$H <= 0.2$ (less for larger $H$), with large coefficients of the same sign as
the level: the policy trades against recent moves when increments are
anti-persistent ($H < 1\/2$) and with them when they are persistent. This is
sensible for a finite horizon: the conditional mean of the next fBm increment
depends on the whole past, and the recent increments carry most of the weight,
while the paper's strategy, which uses only the current price, is optimal
only up to a constant factor as $T -> infinity$. The policy never trades at
its cap. Its trades are much larger than the paper's ($c = 1$), between it and the
rescaled strategy (@fig:path).

#figure(
  path-plot(rl-tags.at("0.1") + "_T1024", "0.1"),
  caption: [The policy's trade and the rescaled analytical trade along one
  episode, $H = 0.1$, $T = 1024$.],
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
learning but a consequence of the trade cap: with any fixed cap the profit can
grow at most like $T^(1+H)$, while the optimum grows like $T^(1+2H)$. With the
cap set from the longest training horizon, one policy per Hurst index:
- beats the asymptotically optimal strategy of @rasonyi_nika at every horizon
  from 128 to 16384 for $H <= 0.3$, and from about 300 to 16384 for
  $H in {0.8, 0.9}$, by factors of 2 to 14, also far outside the training range,
  but only on narrow ranges of short horizons for $H in {0.4, 0.6, 0.7}$;
- for $H = 0.1$ also beats the best constant multiple of that strategy;
- grows at the optimal rate up to $T = 16384$ for $H = 0.8$, but not for
  small $H$, where its advantage shrinks with $T$;
- has a far higher Sharpe ratio than the benchmarks for $H <= 0.3$ and a
  lower one for $H >= 0.8$;
- learnt the sign structure of the analytical strategy (contrarian for
  $H < 1\/2$, momentum for $H > 1\/2$) but bases its trades largely on
  recent price increments rather than on the price level alone.
So where the optimum is known, RL beats it at almost every horizon, inside
and well beyond the training range, for Hurst indices away from $1\/2$
($H <= 0.3$ and $H >= 0.8$), which supports using the same approach where no
optimum is known, as long as the signal is comparably strong. The limits are as important: the cap makes the asymptotic
rate $1 + H$, so the comparison of rates holds only within a range of
horizons; near $H = 1\/2$ the method fails; the cap needed per-$H$
tuning for $H in {0.6, 0.7}$; the policies lose money at the shortest horizons for
$H >= 0.8$; and each result is a single training run.

= Future work
- Several seeds per $H$, and confidence intervals on the fitted exponents.
- Making learning work near $H = 1\/2$, where the signal is weakest (e.g. a reward normalised by its variance, longer training).
- Training on longer horizons for $H > 1\/2$, which needs the liquidation cost to reach the agent earlier than the terminal reward.
- Market models without a known optimal strategy (e.g. other Gaussian processes or rough volatility @gatheral2014volatilityrough), now that the method is validated where the optimum is known.

#bibliography("refs.bib", full: true)
