// Figures for the third semester report and slides, drawn from the CSVs in data/
// (data/baselines.csv and data/scale_grid.csv come from PufferLib's
// pufferlib/ocean/invest/eval_baseline.c; data/policy.csv holds the RL numbers).
#import "@preview/lilaq:0.6.0" as lq

#let base = csv("data/baselines.csv", row-type: dictionary)
#let pol = csv("data/policy.csv", row-type: dictionary)
#let sgrid = csv("data/scale_grid.csv", row-type: dictionary)

#let series(H, scale, cap) = base.filter(r => r.H == H and r.scale == scale and r.cap == cap)
#let col(rows, key) = rows.map(r => float(r.at(key)))

#let policy-sources(H) = {
  let out = ()
  for r in pol.filter(r => r.H == H) {
    if r.source not in out { out.push(r.source) }
  }
  out
}
#let policy-series(H, source) = pol.filter(r => r.H == H and r.source == source)

// least-squares slope of log(mean) against log(T)
#let slope(rows) = {
  let xs = col(rows, "T").map(calc.ln)
  let ys = col(rows, "mean").map(calc.ln)
  let n = xs.len()
  let mx = xs.sum() / n
  let my = ys.sum() / n
  let sxy = xs.zip(ys).map(((x, y)) => (x - mx) * (y - my)).sum()
  let sxx = xs.map(x => (x - mx) * (x - mx)).sum()
  sxy / sxx
}
#let fmt(x) = str(calc.round(x, digits: 2))
#let exponent(H, scale, cap) = fmt(slope(series(H, scale, cap)))
#let policy-exponent(H, i) = fmt(slope(policy-series(H, policy-sources(H).at(i))))

// Proposition bound for |phi| <= K over the full episode (2T+1 steps)
#let capped-bound(T, H, K) = K * calc.sqrt(2 / calc.pi) * calc.pow(2 * T + 1, 1 + H) / (1 + H)

#let comparison-plot(H, width: 11cm, height: 7cm) = {
  let a = series(H, "1", "0")
  let s = series(H, "15", "0")
  let c = series(H, "1000", "5")
  let h = float(H)
  let pols = policy-sources(H)
  lq.diagram(
    width: width, height: height,
    xscale: "log", yscale: "log",
    xlabel: [horizon $T$], ylabel: [expected profit],
    xaxis: (ticks: col(s, "T").map(t => (t, str(int(t))))),
    legend: (position: left + top),
    lq.plot(col(s, "T"), col(s, "mean"), yerr: col(s, "ci95"), mark: "s", label: [analytical $times 15$]),
    lq.plot(col(a, "T"), col(a, "mean"), yerr: col(a, "ci95"), mark: "o", label: [analytical (S2 baseline)]),
    lq.plot(col(c, "T"), col(c, "mean"), yerr: col(c, "ci95"), mark: "d", label: [best $plus.minus 5$-capped]),
    lq.plot(col(c, "T"), col(c, "T").map(T => capped-bound(T, h, 5)), mark: none,
      stroke: (dash: "dashed"), label: [bound for $abs(phi.alt) <= 5$]),
    ..pols.map(src => {
      let p = policy-series(H, src)
      lq.plot(col(p, "T"), col(p, "mean"), mark: "x", stroke: (dash: "dotted"),
        label: src.split(" (").at(0))
    }),
  )
}

#let scale-plot(width: 11cm, height: 6cm) = {
  let curves = ()
  for H in ("0.1", "0.8") {
    for T in ("128", "512", "2048") {
      let rows = sgrid.filter(r => r.H == H and r.T == T)
      let ref = float(rows.find(r => r.scale == "1").mean)
      curves.push(lq.plot(col(rows, "scale"), col(rows, "mean").map(m => m / ref),
        mark: if H == "0.1" { "o" } else { "s" },
        stroke: if H == "0.1" { 1pt } else { (dash: "dashed") },
        label: [$H = #H$, $T = #T$]))
    }
  }
  lq.diagram(
    width: width, height: height,
    xlabel: [scale $c$], ylabel: [profit relative to $c = 1$],
    ylim: (-9, 10),
    legend: (position: left + bottom),
    ..curves,
  )
}

#let cap-plot(width: 11cm, height: 6.5cm) = {
  let caps = (("1000", "5", [$K = 5$]), ("15", "10", [$K = 10$]), ("15", "20", [$K = 20$]),
    ("15", "40", [$K = 40$]), ("15", "0", [$K = infinity$]))
  lq.diagram(
    width: width, height: height,
    xscale: "log", yscale: "log",
    xlabel: [horizon $T$], ylabel: [expected profit],
    xaxis: (ticks: (128, 512, 2048, 8192).map(t => (t, str(t)))),
    legend: (position: left + top),
    ..caps.map(((sc, cap, lab)) => {
      let r = series("0.1", sc, cap)
      lq.plot(col(r, "T"), col(r, "mean"), yerr: col(r, "ci95"), mark: "o",
        label: [#lab (exp. #fmt(slope(r)))])
    }),
  )
}

// Third-semester runs with the cap lifted (data/sem3/eval_*.csv, 20480 episodes per T)
#let sem3(tag) = csv("data/sem3/eval_sem3_" + tag + ".csv", row-type: dictionary)
#let sem3-runs = (
  "0.1": (("h01_scale4", [RL, cap $plus.minus 20$]), ("h01_scale10", [RL, cap $plus.minus 50$])),
  "0.8": (("h08_cap5", [RL, cap $plus.minus 5$]), ("h08_scale2000", [RL, cap $plus.minus 10^4$])),
)

#let sem3-plot(H, width: 11cm, height: 7cm) = {
  let refs = (
    (series(H, "1", "0"), [analytical (S2 baseline)], "o"),
    (series(H, "15", "0"), [analytical $times 15$], "s"),
    (series(H, "1000", "5"), [best $plus.minus 5$-capped], "d"),
  )
  lq.diagram(
    width: width, height: height,
    xscale: "log", yscale: "log",
    xlabel: [horizon $T$], ylabel: [expected profit],
    xaxis: (ticks: (128, 256, 512, 1024, 2048, 4096, 8192).map(t => (t, str(t)))),
    xlim: (100, 2600),
    legend: (position: left + top),
    ..refs.map(((r, lab, m)) => {
      let r = r.filter(x => float(x.T) <= 2048)
      lq.plot(col(r, "T"), col(r, "mean"), mark: m, stroke: (dash: "dashed"), label: lab)
    }),
    ..sem3-runs.at(H).map(((tag, lab)) => {
      // log axis: negative means (h08_scale2000 at T = 128) are left out
      let r = sem3(tag).filter(x => float(x.mean) > 0)
      lq.plot(col(r, "T"), col(r, "mean"), yerr: col(r, "ci95"), mark: "x", stroke: 1.5pt, label: lab)
    }),
  )
}

// ---- Fine T grid, all H (data/baselines_fine.csv from eval_baseline.c, 2000 episodes) ----
#let fine = csv("data/baselines_fine.csv", row-type: dictionary)
#let Hs = ("0.1", "0.2", "0.3", "0.4", "0.6", "0.7", "0.8", "0.9")
#let fine-series(H, strat) = fine.filter(r => r.H == H and r.strategy == strat)
#let sharpe(r) = float(r.mean) / float(r.std)
#let at-T(rows, T) = rows.filter(r => int(r.T) == T).at(0, default: none)
// least-squares log-log slope over rows with T in [lo, hi] and positive mean
#let slope-in(rows, lo, hi) = {
  let r = rows.filter(r => int(r.T) >= lo and int(r.T) <= hi and float(r.mean) > 0)
  if r.len() >= 3 { slope(r) } else { none }  // none: (almost) all means negative
}

// ---- RL policies on the fine grid (data/sem3_fine/fine_<tag>.csv, 4096 episodes per T) ----
// rl-tags maps H to the run evaluated for that H; filled in as runs finish
#let rl-tags = (
  "0.1": "sweep_h01", "0.2": "sweep_h02", "0.3": "sweep_h03", "0.4": "sweep_h04",
  "0.6": "retry_h06b", "0.7": "retry_h07", "0.8": "sweep_h08", "0.9": "sweep_h09",
)
#let rl-Hs = Hs.filter(H => H in rl-tags)
#let rl(H) = csv("data/sem3_fine/fine_" + rl-tags.at(H) + ".csv", row-type: dictionary)
#let cstar = ("0.1": 15, "0.2": 12, "0.3": 7, "0.4": 5, "0.6": 5, "0.7": 12, "0.8": 20, "0.9": 25)

// profit against T for one H: paper's strategy, scaled, capped, RL
#let fine-plot(H, width: 7.5cm, height: 6cm, legend: true) = lq.diagram(
  width: width, height: height, xscale: "log", yscale: "log",
  title: [$H = #H$],
  xlabel: [horizon $T$], ylabel: [expected profit],
  xaxis: (ticks: (128, 1024, 8192).map(t => (t, str(t)))),
  legend: if legend { (position: left + top) } else { none },
  ..(("paper", [paper ($c = 1$)], "o"), ("scaled", [paper $times c^*$], "s"), ("cap5", [best $plus.minus 5$], "d"))
    .map(((s, lab, m)) => {
      let r = fine-series(H, s)
      lq.plot(col(r, "T"), col(r, "mean"), mark: m, mark-size: 3pt, stroke: (dash: "dashed"), label: lab)
    }),
  {
    let r = rl(H).filter(x => float(x.mean) > 0)
    lq.plot(col(r, "T"), col(r, "mean"), mark: "x", mark-size: 3pt, stroke: 1.5pt, label: [RL])
  },
  lq.vlines(1024, stroke: (paint: gray, dash: "dotted")),
)

// RL / paper's strategy at every T, one line per H
#let ratio-plot(width: 11cm, height: 6.5cm) = lq.diagram(
  width: width, height: height, xscale: "log", yscale: "log",
  xlabel: [horizon $T$], ylabel: [RL profit / paper's strategy],
  xaxis: (ticks: (128, 512, 2048, 8192).map(t => (t, str(t)))),
  legend: (position: right + top),
  lq.hlines(1, stroke: (paint: black, dash: "dashed")),
  lq.vlines(1024, stroke: (paint: gray, dash: "dotted")),
  ..rl-Hs.map(H => {
    let r = rl(H)
    let p = fine-series(H, "paper")
    let pairs = r.map(x => (float(x.T), float(x.mean) / float(at-T(p, int(x.T)).mean))).filter(((t, q)) => q > 0)
    if pairs.len() >= 2 {
      (lq.plot(pairs.map(x => x.at(0)), pairs.map(x => x.at(1)), mark: "o", mark-size: 2pt, label: [$H = #H$]),)
    } else { () }
  }).flatten(),
)

// fitted growth exponent against H, with the two theoretical lines
#let exp-H-plot(width: 11cm, height: 6.5cm) = {
  let hs = Hs.map(float)
  lq.diagram(
    width: width, height: height,
    xlabel: [Hurst index $H$], ylabel: [exponent $beta$ in $EE[X_T^0] prop T^beta$],
    legend: (position: left + top),
    lq.plot((0.05, 0.95), (1.1, 2.9), mark: none, stroke: black, label: [$1 + 2H$ (optimal rate)]),
    lq.plot((0.05, 0.95), (1.05, 1.95), mark: none, stroke: (paint: black, dash: "dashed"), label: [$1 + H$ (any fixed cap)]),
    lq.plot(hs, Hs.map(H => slope(fine-series(H, "paper"))), mark: "o", stroke: none, label: [paper's strategy]),
    lq.plot(hs, Hs.map(H => slope(fine-series(H, "cap5"))), mark: "d", stroke: none, label: [best $plus.minus 5$]),
    ..((128, 1024, "x", [RL, $T <= 1024$]), (1024, 16384, "+", [RL, $T >= 1024$])).map(((lo, hi, m, lab)) => {
      let pts = rl-Hs.map(H => (float(H), slope-in(rl(H), lo, hi))).filter(((h, b)) => b != none)
      lq.plot(pts.map(x => x.at(0)), pts.map(x => x.at(1)), mark: m, mark-size: 6pt, stroke: none, label: lab)
    }),
  )
}

// Sharpe ratio (mean / std of terminal profit) against H at a fixed horizon
#let sharpe-H-plot(T, width: 11cm, height: 6.5cm) = lq.diagram(
  width: width, height: height,
  xlabel: [Hurst index $H$], ylabel: [Sharpe ratio at $T = #T$],
  legend: (position: center + top),
  ..(("paper", [paper ($c = 1$)], "o"), ("scaled", [paper $times c^*$], "s"), ("cap5", [best $plus.minus 5$], "d"))
    .map(((s, lab, m)) => lq.plot(Hs.map(float), Hs.map(H => sharpe(at-T(fine-series(H, s), T))),
      mark: m, stroke: (dash: "dashed"), label: lab)),
  lq.plot(rl-Hs.map(float), rl-Hs.map(H => sharpe(at-T(rl(H), T))), mark: "x", mark-size: 6pt, stroke: 1.5pt, label: [RL]),
)

// ---- What the policy learnt (data/sem3_fine/strategy_*.csv from scripts/invest_strategy_analysis.py) ----
#let strat-binned = csv("data/sem3_fine/strategy_binned.csv", row-type: dictionary)
#let strat-fit = csv("data/sem3_fine/strategy_fit.csv", row-type: dictionary)
#let strat-path = csv("data/sem3_fine/strategy_path.csv", row-type: dictionary)

// mean policy trade per price bin next to the analytical trade (c = 1 and c = c*)
#let strategy-plot(tag, H, width: 7.5cm, height: 6cm, legend: true) = {
  let r = strat-binned.filter(x => x.tag == tag)
  let c = cstar.at(H)
  lq.diagram(
    width: width, height: height,
    title: [$H = #H$, $T = #r.at(0).T$],
    xlabel: [price $S_t$], ylabel: [trade $phi.alt_t$],
    legend: if legend { (position: left + top) } else { none },
    lq.plot(col(r, "S"), col(r, "phi_analytic"), mark: none, stroke: (dash: "dashed"), label: [paper ($c = 1$)]),
    lq.plot(col(r, "S"), col(r, "phi_analytic").map(v => c * v), mark: none, stroke: (dash: "dotted"), label: [paper $times c^*$]),
    lq.plot(col(r, "S"), col(r, "phi"), yerr: col(r, "phi_std"), mark: "o", mark-size: 3pt, stroke: 1.5pt, label: [RL (mean, $plus.minus$ sd)]),
  )
}

// one episode: the policy's trade and the analytical trade over time
#let path-plot(tag, H, width: 15cm, height: 5cm) = {
  let r = strat-path.filter(x => x.tag == tag)
  let c = cstar.at(H)
  lq.diagram(
    width: width, height: height,
    xlabel: [step $t$], ylabel: [trade $phi.alt_t$],
    legend: (position: left + bottom),
    lq.plot(col(r, "t"), col(r, "phi_analytic").map(v => c * v), mark: none, stroke: (dash: "dashed"), label: [paper $times c^*$]),
    lq.plot(col(r, "t"), col(r, "phi_mean"), mark: none, stroke: 1pt, label: [RL (mean action)]),
  )
}

#let fit-row(tag, model) = strat-fit.filter(x => x.tag == tag and x.model == model).at(0)
#let coef(row, name) = {
  for kv in row.coefficients.split(";") {
    let (k, v) = kv.split("=")
    if k == name { return float(v) }
  }
}
