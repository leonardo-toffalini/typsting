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
over the strategies $cal(A)(T)$ that start and end with no position ($X_0^1 =
X_T^1 = 0$). Guasoni, Nika and Rásonyi @rasonyi_nika show that the simple
strategy
$
  phi.alt_t = "sgn"(S_t (H - 1\/2)) abs(S_t)^(1\/(alpha - 1))
$
followed by a linear liquidation is _asymptotically optimal_. The strategy is
contrarian for $H < 1\/2$ and momentum for $H > 1\/2$, its expected return
grows like $T^(1 + H alpha\/(alpha - 1))$, which is the best possible rate/*, and
its Sharpe ratio is bounded, does not depend on the horizon and is asymmetric
in $H$*/.

The goal of this project is to learn a trading strategy with reinforcement
learning (RL) that competes with this result on three fronts:
+ *fixed horizons*: earn at least as much as the analytical strategy for each finite $T$,
+ *rate*: grow at the optimal rate $T^(1 + H alpha\/(alpha-1))$,
+ *across $H$*: do both for every Hurst index/*, in expected return and in Sharpe ratio*/.
Since the optimum is known in this setting, it is a good test for the method,
meaning that if RL can match a provably optimal strategy, then we can trust it
more in market models where no optimal strategy is known.
From here on we fix $alpha = 2$ and $lambda = 0.01$, so the optimal rate is
$T^(1 + 2H)$.

= Previous work
During my BSc thesis we showed that a PPO @ppo agent, trained separately for
each horizon, beats the analytical strategy for $T <= 512$. In the first
semester we rewrote the environment in C on PufferLib @suarez2025pufferlib,
which sped up the simulation from 1.5k to 1.5M steps per second. In the second
semester we made the actions continuous and randomised the horizon, so that a
single policy could serve all $T$. This policy beat the analytical strategy for
$H = 0.1$ and $T <= 2048$, but fell behind it for $T >= 131072$, and for $H in
{0.8, 0.9}$ its return stayed well below that of the analytical strategy. At
the time we could not explain either of these observations.

= Method
== Environment, policy and training <sec:env>
Unlike in @rasonyi_nika, time is discrete in our environment, for practical
reasons. However, it can be shown @nagy_rasonyi that for $H < 1\/2$ the
discrete-time model, with the position liquidated by the end, has the same
optimal growth rate as the continuous one. Prices are exact fBm trajectories
sampled at integer times. An episode of horizon $T$ consists of $T$ trading
steps followed by a forced linear liquidation of the position over $T + 1$
steps, which the agent has no input on.  The policy is an LSTM trained with
PPO, which outputs the mean of a Gaussian distribution with a learned standard
deviation, an architecture inspired by OpenAI Five @berner2019dota. The action is sampled from this distribution, clipped to $[-5, 5]$
and multiplied by a per-$H$ `action_scale`, meaning that the trade is capped at
$abs(phi.alt_t) <= K = 5 dot "action_scale"$. We explain why this cap matters
in @sec:cap. The reward is the one-step mark-to-market change of wealth,
$X_(t+1)^1 (S_(t+1) - S_t) - lambda abs(phi.alt_t)^alpha$, multiplied by a
per-$H$ reward scale so that it stays inside the $[-1, 1]$ clamp of the
training loop. We train one policy per $H$ for $500$M steps (about 11 to 14
minutes on one RTX 4090), drawing $T$ uniformly from $[128, 1024]$ in every
episode.

// We choose the cap based on the longest training horizon, so that it is large
// enough for the policy to trade like the best multiple of the analytical
// strategy (@sec:cstar), and we scale the reward so that it stays in a range
// where PPO trains well. 

In the first runs, as in the second semester, we replaced the reward of the
last step with the whole terminal cash, after the forced liquidation. This
counts the trading return twice, once through the dense rewards and once at the
end, while the cost of liquidating the position is counted only once, through a
single delayed reward. Therefore the reward associated with the return
dominated over the reward associated with the liquidation. With $gamma = 0.999$
and $lambda_"GAE" = 0.99$ credit reaches only about $1\/(1 - gamma
lambda_"GAE") approx 90$ steps back, so most of the trades that built the
position never see the cost of liquidating it. The _fixed reward_ removes the
double count and charges the liquidation friction at the time the position is
built. To do this, every trading step adds $Phi(X_(t+1)^1) - Phi(X_t^1)$ to the
reward, where 
$
  Phi(x) = -lambda (T + 1) dot abs(x / (T + 1))^alpha
$
is the friction of liquidating $x$ over $T + 1$ steps. Thus the new reward is
$r_t = r_"mtm" + r_"liq"$, where $r_"mtm"$ is the mark-to-market wealth change
reward and $r_"liq" = Phi(X_(t+1)^1) - Phi(X_t^1)$ is the change in the cost of
liquidating the position. The rewards of an
episode then sum exactly to its terminal cash and the liquidation cost is
densely distributed across all timesteps of the episode.

== Benchmarks and evaluation <sec:eval>
We compare the learnt policies with three scripted strategies run on the same
environment:
- *analytical strategy*: the strategy of @rasonyi_nika above.
- *rescaled analytical strategy*: the analytical strategy multiplied by the
  constant $c^*$ that maximises the expected return, since it has the optimal
  rate but not the optimal constant. We find $c^*$ numerically in @sec:cstar.
- *best $plus.minus 5$*: the analytical strategy clipped to $abs(phi.alt) <= 5$,
  the best strategy of this form that last semester's agent could reach.

We evaluate every strategy at horizons $T = 128 dot 2^(k\/4)$, $k = 0, ...,
28$, from 128 to 16384, with 2000 episodes per horizon for the scripted
strategies and 4096 for the policies.
/* The Sharpe ratio of a strategy
is the mean of its terminal return divided by its standard deviation over
episodes. */

// While building this evaluation we found four problems with the earlier one:
// the evaluation script recorded only batch means, the market bound shown in the
// second semester was integrated over $T$ instead of the $2T + 1$ steps of an
// episode, the observation of the horizon was $0\/0$ when the horizon was fixed,
// and the running observation normalisation was re-estimated on synchronised
// evaluation episodes, which maps the time features to zero. We fixed all four,
// but since the last two were introduced in April 2026, second-semester numbers
// produced after that date may be affected.

= Why the trade cap matters <sec:cap>
#block(inset: (x: 1em), stroke: (left: 1pt + gray))[
  *Proposition.* If $phi.alt in cal(A)(T)$ satisfies $abs(phi.alt_t) <= K$, then
  $
    X_T^0 (phi.alt) <= K integral_0^T abs(S_t) dif t, quad "hence" quad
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
most like $T^(1 + H)$, while the optimum grows like $T^(1 + 2H)$, so a strategy
with a fixed cap can never reach the optimal growth rate. This explains last
semester's results, since with $K = 5$ the gap opens slowly for $H = 0.1$, so
the policy fell behind only at very long horizons, while for $H = 0.8$ it opens
immediately. We confirm this result by comparing the analytical strategy with
the analytical strategy that has its trades clipped at $plus.minus 5$ (@fig:exp).
The proposition also means that no fixed cap can match the optimal rate for
_all_ $T$, since a cap only moves the horizon from which the capped strategy
falls behind. This motivates us to set the cap so large that it does not take effect up
to the longest training horizon.

= The best multiple of the analytical strategy <sec:cstar>
The analytical strategy achieves the optimal rate, but nothing in the analysis
fixes its constant. Multiplying the strategy by some $c > 0$ keeps the rate, so
it is natural to ask which multiple gives the largest return. Writing out the
expected terminal cash of $c phi.alt$ with $alpha = 2$ we get
$
  EE[X_(2T)^0 (c phi.alt)]
    &= -EE[integral_0^(2T) c phi.alt_u S_u dif u] - lambda EE[integral_0^(2T) abs(c phi.alt_u)^2 dif u] \
    &= c overbrace(lr((-EE[integral_0^(2T) phi.alt_u S_u dif u])), A) - c^2 overbrace(lambda EE[integral_0^(2T) abs(phi.alt_u)^2 dif u], B) \
    &= c A - c^2 B.
$
The integrals run over
$[0, 2T]$, since $phi.alt$ also includes the liquidation after $T$, whose
trades scale with $c$ as well. This means that the expected return is a
parabola in $c$.

To find $c^*$ we evaluate $c phi.alt$ on a grid of $c in [1, 30]$ at $T in
{128, 512, 2048}$ for every $H$ (@fig:scale), fit a parabola to the mean
returns and take its maximiser, see @tab:cstar for the values.

#figure(
  table(
    columns: Hs.len() + 1,
    align: center,
    stroke: none,
    table.hline(),
    [$H$], ..Hs.map(H => [$#H$]),
    table.hline(stroke: 0.5pt),
    [$c^*$], ..Hs.map(H => [$#cstar.at(H)$]),
    table.hline(),
  ),
  caption: [Best multiple $c^*$ of the analytical strategy, averaged over
  $T in {128, 512, 2048}$. The rescaled analytical strategy uses these values.],
)<tab:cstar>

#figure(
  scale-plot(width: 11cm, height: 7cm),
  caption: [Return of the analytical strategy multiplied by $c$, relative to
  $c = 1$, at $T = 128$, $512$ and $2048$ (three lines per colour).],
)<fig:scale>

= Results
We compare the learnt LSTM policies with the benchmarks of @sec:eval, first in
expected return at fixed horizons, then in how this return grows with $T$, and
finally we look at what the policies learnt. For each $H$ we
trained several variants, among them the two rewards of @sec:env, and the
figures show the best of them. In @sec:linear we then replace the LSTM with
a linear policy. All results are single training runs.

== Fixed horizons
@fig:fine shows the expected return of the learnt policies against $T$ for
$H = 0.1$ and $H = 0.8$. For $H = 0.1$ the policy beats all three benchmarks at
almost every horizon we evaluated, but as $T$ grows it slowly falls behind the
strongest of them, the rescaled analytical strategy. For $H = 0.8$ the policy
loses money at the shortest horizons, but beyond them it sits comfortably
between the analytical strategy and its rescaled version, and by eye it grows
at the same rate as both. The plot is not precise enough to compare these
growth rates, so we look at them more closely in @sec:growth.

We focus on values of $H$ further away from $1\/2$, and in particular on
$H = 0.1$ and $H = 0.8$, since they represent the two typical regimes of fBm,
the anti-persistent and the persistent one. We avoid values close to $1\/2$
because training there largely fails. At $H = 1\/2$ the price is a Brownian motion, a
martingale, so no strategy earns anything in expectation, and close to it only
a small part of the next price move is predictable. This means that every
reward carries the unpredictable part of the move multiplied by the position
size, so the policy gradient has to find a small mean in a large noise.

#figure(
  grid(columns: 2, gutter: 1.3cm, fine-plot("0.1", width: 7cm), fine-plot("0.8", width: 7cm, legend: false)),
  caption: [Expected return against the horizon for two Hurst indices. The
  dotted vertical line marks the longest horizon the model saw during training.
  The 95% confidence intervals are smaller than the markers.],
)<fig:fine>

The returns in @fig:fine span several orders of magnitude, which makes it hard
to see how the policy compares with the benchmarks. In @fig:ratio-cstar we
therefore divide the return of the policy by that of the strongest benchmark,
the rescaled analytical strategy, and since we trained a policy for every $H$
we show this ratio for all of them. Although the absolute returns look good,
the ratio falls with $T$ for most $H$, even for $H = 0.1$ and
$H = 0.8$, which seemed to perform well in @fig:fine. For $H = 0.1$ the policy
starts out ahead of the rescaled analytical strategy but loses its lead by
$T approx 8192$, and for $H = 0.8$ it stays below it and falls further behind
beyond the training range.

#figure(
  ratio-plot(against: "scaled", height: 5.5cm),
  caption: [Return of the learnt policy relative to that of the analytical
  strategy multiplied by its best constant $c^*$. The dotted vertical line
  marks the longest horizon the models saw during training.],
)<fig:ratio-cstar>

== Growth rate <sec:growth>
To compare growth rates, in @fig:growth we divide the expected return by the
optimal rate $T^(1+2H)$, so that a strategy growing at the optimal rate gives a
flat curve. For $H = 0.8$ the curve of the policy is flat beyond the training
range, like those of both analytical strategies, so there it does grow at the
optimal rate. For $H = 0.1$ the curve falls instead, close to the rate $1 + H$
of a fixed cap, which is why the policy loses its lead over the rescaled
analytical strategy in @fig:ratio-cstar.

@fig:exp shows the fitted growth exponents for all $H$. These have to be read
with care, because a policy that is much better than the benchmark at short
horizons has a flatter curve even if it is better everywhere, while one that is
weak at the shortest horizons has a steeper curve. As in @fig:growth, the exponent of the
policy for $H = 0.1$ lies below the capped rate $1 + H$, while the one for
$H = 0.8$ lies on the optimal rate. 

#figure(
  grid(columns: 2, gutter: 1.3cm, growth-plot("0.1", width: 7cm), growth-plot("0.8", width: 7cm, legend: false)),
  caption: [Expected return divided by the optimal rate $T^(1+2H)$. A strategy
  growing at the optimal rate is flat. The grey lines through the RL point at
  $T = 1024$ fall at the rate $1 + H$ of any fixed cap and at the rate 1.],
)<fig:growth>

#figure(
  exp-H-plot(),
  caption: [Fitted exponent $beta$ in $EE[X_T^0] prop T^beta$ for the scripted
  strategies and the learnt policies over $T in [128, 16384]$.],
)<fig:exp>

/* Sharpe section commented out to keep the report at 10 pages
== Sharpe ratios across $H$
@fig:sharpe compares the Sharpe ratios at $T = 1024$. The benchmarks'
Sharpe ratios are bounded and asymmetric in $H$, consistent with
@rasonyi_nika: they are smallest near $H = 1\/2$ and larger for $H < 1\/2$ than
for $1 - H$. For $H <= 0.4$ the learnt policies have higher Sharpe ratios than all
benchmarks: 14.7 against 1.07 for $H = 0.1$, 5.0 against 0.63 for $H = 0.2$,
0.82 against 0.38 for $H = 0.3$ and 0.23 against 0.17 for $H = 0.4$. The
fixed-reward runs, which earn less there, have even higher ones (8.8, 2.3 and
0.42 for $H = 0.2, 0.3, 0.4$). For $H >= 0.6$ the policies' Sharpe ratios are
below that of the analytical strategy (0.22 against 0.49 for $H = 0.8$) or equal to it
($H = 0.9$). Unlike the benchmarks, whose Sharpe ratio does not depend on $T$,
the policies' Sharpe ratio does: for $H = 0.1$ it rises from 3.0 at $T = 128$
to 21.6 at $T = 4096$ and falls to 8.9 at $T = 16384$.

#figure(
  sharpe-H-plot(1024),
  caption: [Sharpe ratio of the terminal return at $T = 1024$.],
)<fig:sharpe>
*/

== What did the policy learn?
To see whether the policy rediscovered the analytical strategy, we recorded the
prices and the policy's mean trades for 2048 episodes at fixed horizons, and
regressed the trade $phi.alt_t$ on the price $S_t$ alone and on $S_t$ together
with the last three price increments $Delta S_(t-k) = S_(t-k) - S_(t-k-1)$,
where $k in {0, 1, 2}$, see @tab:fit. The policy has learnt the _sign
structure_ of the analytical strategy but not its form. Like the analytical
strategy, it sells when the price is high and buys when it is low for $H <
1\/2$, and does the opposite for $H > 1\/2$ (@fig:strategy), so its trades are
clearly similar to those of the analytical strategy.

However, the current price $S_t$ alone explains less than half of their
variance, as can be seen from the $R^2$ values in @tab:fit. For $H = 0.1$ adding
the last three increments raises this to most of the variance, while for $H =
0.8$ it adds little. In both cases the increments get large coefficients of the
  same sign as the price, meaning that the policy trades against recent moves
when the increments are anti-persistent and with them when they are persistent.
This makes sense at a finite horizon, since the conditional mean of the next
fBm increment depends on the whole past, with most of the weight on the recent
increments, while the analytical strategy uses only the current price and only
attains the optimal growth rate as $T -> infinity$, not the best return at any
fixed horizon $T$.

In @fig:path we can see that for $H = 0.1$ the trades of the policy stay below
the cap $K = 90$, the largest being about 70, and they do not flatten out at
any level, as they would if the cap were binding. Over all recorded episodes
the mean trade never reaches the cap either. The trades are much larger than
those of the analytical strategy ($c = 1$). For $H = 0.1$ they are even larger
than those of the rescaled analytical strategy and change much faster, as they
also follow the recent increments, while for $H = 0.8$ they lie between those
of the analytical strategy and its rescaled version.

#figure(
  table(columns: 6, align: center, stroke: none, table.hline(),
    [$H$], [corr. with analytical], [$R^2$, price], [$R^2$, + increments],
      [coef. $S_t$], [coef. $Delta S_t$],
    table.hline(stroke: 0.5pt),
    ..("0.1", "0.8").map(H => {
      let tag = rl-tags.at(H) + "_T1024"
      let p = fit-row(tag, "price")
      let q = fit-row(tag, "price+increments")
      ([$#H$], [#fmt(float(p.corr_with_analytic))], [#fmt(float(p.r2))], [#fmt(float(q.r2))],
        [#fmt(coef(q, "S"))], [#fmt(coef(q, "dS_lag0"))])
    }).flatten(),
    table.hline()),
  caption: [Least-squares fits of the LSTM policy's mean trade at $T = 1024$,
  on the price alone and with the last three increments. The coefficients are
  from the fit on the price and the increments.],
)<tab:fit>

#figure(
  grid(columns: 2, gutter: 1.3cm,
    strategy-plot(rl-tags.at("0.1") + "_T1024", "0.1", width: 7cm),
    strategy-plot(rl-tags.at("0.8") + "_T1024", "0.8", width: 7cm, legend: false)),
  caption: [Mean trade of the learnt policy per price bin, $plus.minus$ one
  standard deviation within the bin, and the analytical trade, at $T = 1024$.],
)<fig:strategy>

#figure(
  path-plot(rl-tags.at("0.1") + "_T1024", "0.1"),
  caption: [The policy's trade and the rescaled analytical trade over the
  first 200 steps of one episode, $H = 0.1$, $T = 1024$.],
)<fig:path>

== A linear policy with correlated exploration <sec:linear>
To check whether the LSTM core with its Gaussian head was overparametrised, we
replaced it with the simplest policy, a linear one, whose mean is a dot product
of the normalised observation with a weight vector plus a bias. The actor has
39 parameters, one for each observation weight plus a bias term, and the critic
stays a small network. We know that the analytical strategy is simple enough to
be representable in this form. The analytical strategy earns through a position
built up over many steps, so we also made the exploration noise on the action
correlated in time, using pink noise @eberhard2023pink in place of independent
Gaussian noise, meaning that the trade is $phi.alt_t = "action_scale" dot (mu_t
+ sigma epsilon_t)$, where $mu_t$ is the output of the policy, $sigma$ a
learned constant and $epsilon_t$ pink noise with unit variance. A run of noise
with the same sign moves the position for many steps, so the agent explores
what a larger or smaller position is worth, and how hard it is to liquidate it.

According to @sec:cap any cap on the trade eventually pulls the growth
rate below the optimal one, so here we removed every bound: the action is neither squashed by
$tanh$ nor clipped. We trained two policies, one for $H = 0.1$ and one for $H =
0.8$ on $T in [128,
1024]$.

In @fig:linear we can see that for both $H$ the return of the linear policy
grows at the optimal rate up to $T = 16384$, far outside the training range,
since its curve stays level or rises. For $H = 0.1$ it beats the rescaled
analytical strategy at almost every horizon, and it earns less than the LSTM
policy at shorter horizons but more at longer ones. For $H = 0.8$ it loses
money at the shortest horizons, as the LSTM policy does, but beyond them it
beats the rescaled analytical strategy, and it earns more than the LSTM policy
at every horizon where both are profitable.

Both changes were needed. With the cap of the other runs the same policy fell
behind the rescaled analytical strategy at long horizons and its growth slowed
down, as the proposition of @sec:cap predicts. With independent noise the
capped linear policy did only about as well as the LSTM for $H = 0.1$, and the
LSTM with pink noise did worse. In @tab:lin-fit we regress the trades of the
linear policy as in @tab:fit, and also on the price together with the
normalised position $X_t^1\/(T + 1)$. We can see that the price alone explains
a much larger part of their variance than for the LSTM policies, and together
with the position most of it for $H = 0.1$ and nearly all of it for $H = 0.8$.
So the policy trades against ($H = 0.1$) or with ($H = 0.8$) the price level,
as the analytical strategy does, and through the negative coefficient on the
position it also sells back a small fixed fraction of its position at every
step. The last three increments, on the other hand, add little, meaning that
for $H = 0.1$ the linear policy drops the trades against recent moves, which is
why it earns less than the LSTM policy at shorter horizons.

#figure(
  table(columns: 7, align: center, stroke: none, table.hline(),
    [$H$], [corr. with analytical], [$R^2$, price], [$R^2$, + increments],
      [$R^2$, + position], [coef. $S_t$], [coef. $X_t^1/(T+1)$],
    table.hline(stroke: 0.5pt),
    ..csv("data/sem3_fine/strategy_linear_fit.csv", row-type: dictionary).map(r => (
      [$#r.H$], [#fmt(float(r.corr_with_analytic))], [#fmt(float(r.r2_price))],
      [#fmt(float(r.r2_increments))], [#fmt(float(r.r2_position))],
      [#fmt(float(r.coef_S))], [#fmt(float(r.coef_X))])).flatten(),
    table.hline()),
  caption: [Least-squares fits of the linear policy's mean trade at $T = 1024$,
  on the price alone, with the last three increments, and with the position.
  The coefficients are from the fit on the price and the position.],
)<tab:lin-fit>

#figure(
  grid(columns: 2, gutter: 1.3cm, linear-plot("0.1", width: 7cm),
    linear-plot("0.8", width: 7cm, legend: right + bottom, yticks: (0.1, 0.2, 0.5, 1, 2))),
  caption: [Expected return divided by the optimal rate $T^(1+2H)$, for horizons
  where it is positive. The linear policy has no bound on its trades and was
  trained with pink exploration noise on $T in [128, 1024]$. For both $H$ its
  curve stays level or rises up to $T = 16384$, so it grows at least at the
  optimal rate.],
)<fig:linear>

= Conclusion
Last semester's gap at long horizons and large $H$ was not a failure of
learning but a consequence of the trade cap, since with any fixed cap the
return can grow at most like $T^(1+H)$, while the optimum grows like
$T^(1+2H)$. With the cap set from the longest training horizon, the LSTM
policy
- beats the analytical strategy at almost every horizon for $H = 0.1$ and
  $H = 0.8$, also far outside the training range,
- beats the rescaled analytical strategy for $H = 0.1$, but its lead fades
  with $T$, and for $H = 0.8$ it stays below it,
- grows at the optimal rate up to $T = 16384$ for $H = 0.8$, while for
  $H = 0.1$ it grows no faster than the capped rate $1 + H$,
/*
- has a higher Sharpe ratio than the benchmarks for $H <= 0.4$ and a lower or
  equal one for $H >= 0.6$,
*/
- has learnt the sign structure of the analytical strategy, contrarian for
  $H < 1\/2$ and momentum for $H > 1\/2$, but for $H = 0.1$ it bases its
  trades largely on recent price increments rather than on the price level.

A linear policy with pink exploration noise and no bound on the trade grows at
the optimal rate up to $T = 16384$ for both $H$, and beats the rescaled
analytical strategy at all but the shortest horizons.

So where the optimum is known, RL beats the analytical strategy at almost every
horizon, inside and well beyond the training range. This supports using the
same approach where no optimum is known, as long as the signal is comparably
strong. The results also have clear limits. Because of the cap the LSTM
policies grow at most at the rate $1 + H$ in the long run, so the comparison of
rates holds only within a range of horizons. For $H = 0.8$ both policies lose
money at the shortest horizons. Finally, each result is a single training run,
and for the LSTM the best of several variants for each $H$, so the results are
optimistically biased.

= Future work
// - Several seeds per $H$ and variant, and confidence intervals on the fitted exponents.
- Market models without a known optimal strategy, for example other Gaussian
  processes or rough volatility @gatheral2014volatilityrough, now that the
  method is validated where the optimum is known.
- Remove the observations with small weights in the linear model and see how
  much of the performance remains.

// full: true listed 5 uncited entries, dropped to keep 10 pages
#bibliography("refs.bib", full: false)
