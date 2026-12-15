// DRAFT, not part of the report: results at H = 0.1 not yet in math-proj-3.typ
// Data in data/diag/ (oracle_h01.csv from linear_oracle.c, fine_<tag>.csv from eval_wandb_invest.py,
// ridge_1024.csv from an env simulation of fixed linear rules).
#import "plots.typ": *
#show: lq.set-diagram(cycle: npg)
#set page(paper: "a4", margin: 2cm)
#set text(size: 10pt)
#set par(justify: true)

#let D = "data/diag/"
#let orc = csv(D + "oracle_h01.csv", row-type: dictionary)
#let run(tag) = csv(
  if tag == "sweep_h01" { "data/sem3_fine/fine_sweep_h01.csv" } else { D + "fine_" + tag + ".csv" },
  row-type: dictionary)
#let ridge = csv(D + "ridge_1024.csv", row-type: dictionary)
#let C2 = (best: npg.at(1), nolevel: npg.at(4), report: npg.at(8))
#let e = 1.2
#let ticks = (128, 1024, 8192, 65536).map(t => (t, str(t)))

= Draft: what we learned at $H = 0.1$ since the last report version

== The best linear rule is a sharper benchmark than the paper's strategy

#figure(
  lq.diagram(
    width: 10.5cm, height: 7cm, xscale: "log", yscale: "log",
    xlabel: [horizon $T$], ylabel: [return $\/ T^(1.2)$],
    xaxis: (ticks: ticks), legend: (position: left + horizon, dx: 100% + 0.5em),
    lq.plot(col(orc, "T"), orc.map(r => float(r.with_level) / calc.pow(float(r.T), e)),
      mark: "o", mark-size: 3pt, color: C2.best, label: [best linear rule]),
    lq.plot(col(orc, "T"), orc.map(r => float(r.paper_cstar) / calc.pow(float(r.T), e)),
      mark: "s", mark-size: 3pt, stroke: (dash: "dashed"), color: C.scaled, label: [paper $times c^*$]),
    lq.plot(col(orc, "T"), orc.map(r => float(r.without_level) / calc.pow(float(r.T), e)),
      mark: "d", mark-size: 3pt, stroke: (dash: "dashed"), color: C2.nolevel, label: [best linear rule without $S_t$]),
    {
      let r = run("sweep_h01")
      lq.plot(col(r, "T"), r.map(x => float(x.mean) / calc.pow(float(x.T), e)),
        mark: "+", mark-size: 3pt, color: C2.report, label: [RL, report version])
    },
    {
      let r = run("o1_h01")
      lq.plot(col(r, "T"), r.map(x => float(x.mean) / calc.pow(float(x.T), e)),
        mark: "x", mark-size: 3pt, stroke: 1.5pt, color: C.rl, label: [RL, position $\/ (T+1)$ input])
    },
    {
      let r = run("linpink_h01")
      lq.plot(col(r, "T"), r.map(x => float(x.mean) / calc.pow(float(x.T), e)),
        mark: "o", mark-size: 3pt, stroke: 1.5pt, color: npg.at(3), label: [RL, linear policy, pink noise])
    },
    lq.vlines(1024, stroke: (paint: gray, dash: "dotted")),
  ),
  caption: [Return divided by $T^(1+2H)$ at $H = 0.1$, so a flat line grows at the optimal rate.
    The best linear rule $phi_t = theta_0 S_t + theta_1 Delta S_t + theta_2 Delta S_(t-1) + theta_3 Delta S_(t-2) - kappa X_t \/ (T+1)$
    is fitted exactly on $T in [128, 1024]$ and evaluated up to $T = 65536$. It grows at rate $1.19$--$1.22$
    and earns about $2.3$ times the paper's strategy at its best scale. Without the price level $S_t$
    (but with 15 past increments) the best linear rule grows at rate $1.00$. The dotted line marks the
    longest training horizon.],
) <fig:diag-growth>

== Changing inputs and training helped once and then stopped helping

#let ratio-rows(tag) = {
  let r = run(tag)
  orc.filter(o => int(o.T) <= 16384).map(o => {
    let x = at-T(r, int(o.T))
    (float(o.T), float(x.mean) / float(o.with_level))
  })
}
#figure(
  lq.diagram(
    width: 12cm, height: 7cm, xscale: "log",
    xlabel: [horizon $T$], ylabel: [RL return $\/$ best linear rule],
    xaxis: (ticks: (128, 1024, 8192).map(t => (t, str(t)))),
    legend: (position: left + horizon, dx: 100% + 0.5em),
    lq.hlines(1, stroke: (paint: black, dash: "dashed")),
    lq.vlines(1024, stroke: (paint: gray, dash: "dotted")),
    ..(
      ("sweep_h01", [report version], C2.report, "+"),
      ("o1_h01", [position $\/ (T+1)$ input], C.rl, "x"),
      ("lin_h01", [same, linear policy], npg.at(3), "o"),
      ("mc_h01", [same, $gamma = lambda = 1$], npg.at(5), "s"),
      ("u1_h01", [same, trained up to $T = 16384$], npg.at(6), "d"),
      ("g4_h01", [same, $gamma = 0.99995$, up to $4096$], npg.at(9), "^"),
    ).map(((tag, lab, c, m)) => {
      let p = ratio-rows(tag)
      lq.plot(p.map(x => x.at(0)), p.map(x => x.at(1)), mark: m, mark-size: 3pt, color: c, label: lab)
    }),
  ),
  caption: [RL return as a fraction of the best linear rule at $H = 0.1$. Replacing the position input by
    position$\/(T+1)$ and the horizon input by $log T$ lifted the RL policy from 41--60% to 59--91%. Every
    later change fell back: a linear policy (same result, so the network is not the obstacle),
    full-episode returns, training on longer horizons and a discount near 1.],
) <fig:diag-ratio>

#figure(
  lq.diagram(
    width: 12cm, height: 7cm, xscale: "log",
    xlabel: [horizon $T$], ylabel: [RL return $\/$ best linear rule],
    xaxis: (ticks: (128, 1024, 8192).map(t => (t, str(t)))),
    legend: (position: left + horizon, dx: 100% + 0.5em),
    lq.hlines(1, stroke: (paint: black, dash: "dashed")),
    lq.vlines(1024, stroke: (paint: gray, dash: "dotted")),
    {
      let p = orc.filter(o => int(o.T) <= 16384)
      lq.plot(col(p, "T"), p.map(o => float(o.paper_cstar) / float(o.with_level)), mark: "s", mark-size: 3pt,
        stroke: (dash: "dashed"), color: C.scaled, label: [paper $times c^*$])
    },
    ..(
      ("o1_h01", [LSTM, white noise], C.rl, "x"),
      ("pink_h01", [LSTM, pink noise], npg.at(4), "+"),
      ("lin_h01", [linear, white noise], npg.at(1), "o"),
      ("linpink_h01", [linear, pink noise], npg.at(3), "o"),
      ("lin2_h01", [linear, no horizon input], npg.at(2), "d"),
    ).map(((tag, lab, c, m)) => {
      let p = ratio-rows(tag)
      lq.plot(p.map(x => x.at(0)), p.map(x => x.at(1)), mark: m, mark-size: 3pt, color: c, label: lab)
    }),
  ),
  caption: [Exploration noise and horizon information, at $H = 0.1$ with the position$\/(T+1)$ input.
    With pink (temporally correlated) exploration noise the linear policy learns a level-based rule close
    to the paper's and its share of the best linear rule rises with $T$ (growth rate $1.25$--$1.29$ on
    every octave). Without any horizon input the linear policy tracks the paper's strategy at every $T$
    (rate $1.16$). Pink noise hurts the LSTM policy.],
) <fig:diag-noise>

== PPO stops where a larger level weight only pays together with a sell-back

#let ks = ("0", "1", "2", "4", "8", "16")
#figure(
  lq.diagram(
    width: 12cm, height: 7cm,
    xlabel: [level weight $-theta_0$], ylabel: [expected return at $T = 1024$],
    ylim: (-10000, 30000),
    legend: (position: left + horizon, dx: 100% + 0.5em),
    lq.vlines(14.5, stroke: (paint: C.scaled, dash: "dashed")),
    lq.vlines(41.1, stroke: (paint: C2.best, dash: "dashed")),
    ..ks.enumerate().map(((i, k)) => {
      let r = ridge.filter(x => x.k == k)
      if r.len() > 0 {
        (lq.plot(r.map(x => -float(x.level)), col(r, "profit"), mark: "o", mark-size: 3pt,
          color: npg.at(i), label: [sell-back $kappa = #k$]),)
      } else { () }
    }).flatten(),
  ),
  caption: [Return at $T = 1024$ of the rule $phi_t = theta_0 S_t + (-27.8, -19.1, -10.6) dot
    (Delta S_t, Delta S_(t-1), Delta S_(t-2)) - kappa X_t \/ (T+1)$, whose increment weights are those of
    the best rule without sell-back. Without sell-back ($kappa = 0$) the best level weight is small and a
    larger one loses money. With a sell-back the best level weight grows. Dashed lines: the paper's
    $c^* = 14.5$ and the best linear rule's $41.1$.],
) <fig:diag-ridge>

#figure(
  table(
    columns: 6, align: (left, right, right, right, right, right), stroke: none,
    table.hline(),
    [rule], [$theta_0$ (level)], [$theta_1$], [$theta_2$], [$theta_3$], [sell-back $kappa$],
    table.hline(stroke: 0.5pt),
    [paper $times c^*$], [$-14.5$], [0], [0], [0], [0],
    [best rule without sell-back], [$-11.0$], [$-27.8$], [$-19.1$], [$-10.6$], [0],
    [best linear rule], [$-41.1$], [$-5.0$], [$-3.0$], [$-1.5$], [8],
    table.hline(stroke: 0.5pt),
    [RL, position input, $T = 1024$], [$-25.9$], [$-13.7$], [$-9.8$], [$-4.8$], [19.6],
    [RL, position input, $T = 4096$], [$-7.6$], [$-21.8$], [$-16.5$], [$-9.0$], [3.8],
    [RL, linear policy, $T = 1024$], [$-13.5$], [$-22.9$], [$-15.7$], [$-8.7$], [12.7],
    [RL, $gamma = lambda = 1$, $T = 1024$], [$-6.2$], [$-29.2$], [$-20.4$], [$-11.2$], [2.9],
    [RL, linear, pink noise, $T = 1024$], [$-15.3$], [$5.8$], [$4.4$], [$2.6$], [6.1],
    [RL, linear, pink noise, $T = 4096$], [$-13.1$], [$4.4$], [$3.5$], [$2.1$], [4.4],
    table.hline(),
  ),
  caption: [Weights of the linear rules and least-squares fits of the RL trades on
    $(S_t, Delta S_t, Delta S_(t-1), Delta S_(t-2), X_t \/ (T+1))$, at $H = 0.1$. RL learns large weights on
    the recent increments, as the best rule without sell-back does, and a level weight between that rule's
    and the best linear rule's. Its level weight and sell-back shrink beyond the training horizons.],
) <tab:diag-weights>

== Splitting the return into a rate-1 part and a rate-$(1+2H)$ part

#figure(
  table(
    columns: 4, align: (left, left, right, right), stroke: none,
    table.hline(),
    [strategy], [fitted on], [$A$ (rate 1)], [$B$ (rate $1.2$)],
    table.hline(stroke: 0.5pt),
    [paper $times c^*$], [$128$--$16384$], [$-0.3$], [$2.7$],
    [RL, position input], [$128$--$1024$], [$4.2$], [$4.1$],
    [RL, position input], [$1024$--$16384$], [$14.3$], [$1.5$],
    [RL, linear policy], [$128$--$1024$], [$3.7$], [$3.7$],
    [RL, linear policy], [$1024$--$16384$], [$10.3$], [$2.1$],
    table.hline(),
  ),
  caption: [Weighted least-squares fit of the expected return as $A T + B T^(1.2)$. Inside the training
    horizons the RL policies carry at least the paper's rate-$1.2$ component. Beyond them that component
    shrinks and the rate-1 part from the short-term reversals dominates, which lowers the fitted growth
    exponent. Both terms are close over a few octaves, so the fits are rough.],
) <tab:diag-split>
