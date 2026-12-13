// Figures for the third semester report and slides, drawn from the CSVs in data/
// (data/baselines.csv and data/scale_grid.csv come from PufferLib's
// pufferlib/ocean/invest/eval_baseline.c; data/policy.csv holds the RL numbers).
#import "@preview/lilaq:0.6.0" as lq

#let base = csv("data/baselines.csv", row-type: dictionary)
#let pol = csv("data/policy.csv", row-type: dictionary)
#let grid = csv("data/scale_grid.csv", row-type: dictionary)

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
      let rows = grid.filter(r => r.H == H and r.T == T)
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
