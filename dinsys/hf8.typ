#import "@preview/thmbox:0.3.0": *
#import "@preview/lilaq:0.5.0" as lq
#import "@preview/cetz:0.4.2"
#import "@preview/intextual:0.1.0": flushr, intertext-rule
#show: thmbox-init()

#set text(font: "Times New Roman")
#set page(numbering: "1")

#show math.equation.where(block: false): box

#let exercise-counter = counter("exercise")
#show: sectioned-counter(exercise-counter, level: 1)
#let exercise = exercise.with(counter: exercise-counter)

#let solution = proof.with(
    title: "Solution", 
)

#align(center)[
  #text(blue, size: 25pt)[*Homework 8*] \

  Toffalini Leonardo
]

#exercise[
  Determine the global phase protrait of the following system.
  $
    cases(
      dot(x)&= y^2 - 4x^2,
      dot(y)&= 8 - 4y
    )
  $
]

#solution[
  First we will calculate $N_1$ and $N_2$, the lines where $dot(x) = 0$ and $dot(y) = 0$, respectively.

  $
    N_1 &= {(x, y) in RR^2 : y = plus.minus 2x} \
    N_2 &= {(x, y) in RR^2 : y = 2}.
  $

  $N_2$ is a horizontal line, where above it $dot(y) < 0$ and below it $dot(y) > 0$.

  $N_1$ are two crossing lines with slopes $2$ and $-2$, where between above or
  below both lines $dot(x) > 0$ and on the other two regions $dot(x) < 0$.

  With the regions specified and directions calculated on them we can draw the
  general direction in which trajectories will tend, as can be seen in
  @fig:8-3.

  To further characterize the global phase portrait, let us check the stability
  of the equilibrium points, i.e. where $N_1$ and $N_2$ cross. There are two
  equilibria: $p_1 = (-1, 2)$ and $p_2 = (1, 2)$. The Jacobian at these two
  equilibria are
  $
    J(-1, 2) = mat(8, 4; 0, -4) quad "and" quad J(1, 2) = mat(-8, 4; 0, -4).
  $

  From this we can see that $p_1$ is a saddle point, and $p_2$ is
  asymptotically stable.

  #figure(
    image("phase_portrait_8-3.jpeg", width: 50%),
    caption: [Global phase portrait of the system.]
  )<fig:8-3>
]

#pagebreak()


#exercise[
  Determine the global phase protrait of the following system.
  $
    cases(
      dot(x)&= -y - x y,
      dot(y)&= x + x^2
    )
  $
]

#solution[
  Using $x = r cos phi$ and $y = r sin phi$ we can rewrite the system as
  $
    cases(
      dot(r) cos phi - r sin phi &= dot(x) &= - r sin phi - r^2 sin phi cos phi,
      dot(r) sin phi + r cos phi &= dot(y) &= r cos phi + r^2 cos^2 phi
    )
  $

  Multiplying the first equation with $cos phi$ and the second with $sin phi$,
  then adding the two we get
  $
    dot(r) = - r sin phi cos phi - r^2 sin phi cos^2 phi + r sin phi cos phi + r^2 sin phi cos^2 phi
  $
  which all simplifies to give $dot(r) = 0$.

  Multiplying the first equation with $sin phi$ and the second with $cos phi$,
  then subtracting the two we get
  $
    r dot(phi) &= r cos^2 phi + r^2 cos^3 phi + r sin^2 phi + r^2 sin^2 phi cos phi \
    &= r + r^2 cos phi (cos^2 phi + sin^2 phi) = r (1 + r cos phi),
  $
  in conclusion $dot(phi) = 1 + r cos phi$.

  In all cases the radius does not change, meaning we get circles as
  trajectories, however, the angle does change and we need to break it down
  into three cases.

  _Case 1:_ $0 < r < 1$ \
  In this case $1 + r cos phi > 0$ for any $phi$, meaning that the trajectories
  spin around counter clockwise with constant radius.

  _Case 2:_ $r = 1$ \
  In this case $1 + r cos phi = 0$ if $phi = k pi$ for some $k in ZZ_0^+$, and
  $1 + r cos phi > 0$ otherwise, meaning that the trajectories spin around
  counter clockwise, except when $phi$ is exactly $k pi$, then it is an
  equilibrium point.

  _Case 3:_ $r > 1$ \
  Let $alpha = arccos (- 1/r)$, then 
  $
    cases(
      cos phi < -1/r quad "if" alpha < phi < 2 pi - alpha,
      cos phi > -1/r quad "otherwise".
    )
  $
  All this means that when $r > 0$ the trajectories are circles where the
  orbiting direction is clockwise for $phi in (alpha, 2 pi - alpha)$ and
  counter clockwise otherwise. See @fig:8-4 for visual representation.

  #figure(
    image("phase_portrait_8-4.jpeg", width: 50%),
    caption: [Global phase portrait of the system.]
  )<fig:8-4>
]

#pagebreak()


#exercise[
  Determine the global phase protrait of the following system.
  $
    cases(
      dot(x)&= x y^2 - x^3,
      dot(y)&= -y^3 - 2x^2 y
    )
  $
]

#solution[
  With the Lyapunov function $V(x, y)$ we want to show three thing:
  1. $V(0, 0) = 0$
  2. $V(x, y) > 0 quad forall x, y != 0$
  3. $dot(V)(x, y) <= 0 quad forall x, y != 0$ along solutions.

  Given these three things we can conclude that the origin is a stable
  equilibrium, furthermore, if the inequality in the third point holds
  strictly, the origin is asymptotically stable.

  Other than showing the stability of the origin, we can tell where the
  trajectories pass, since the trajectories intersect the level sets of the
  Lyapunov function orthogonally, and towards the origin.

  The first two points are clear to see for $V(x, y) = a x^2 + b y^2$. What
  remains to show, is that $dot(V)(x, y) < 0$ for any $x, y != 0$.

  $
    dot(V)(x, y) &= nabla V(x, y) dot f(x, y) \
    &= mat(2 a x; 2 b y) dot mat(x y^2 - x^3; -y^3 - 2 x^2 y) \
    &= 2 a x^2 y^2 - 2 a x^4 - 2 b y^4 - 4 b x^2 y^2 \
    &= -2 a x^4 - 2 b y^4 + (2 a - 4 b) x^2 y^2
  $

  By the previous calculation, we can see that if $a = 2b$, then $dot(V)(x, y)
  < 0$ for any $x, y != 0$ along a solution. Therefore, for $V(x, y) := 2 x^2 +
  y^2$ we can concretely tell that the level sets are ellipses, and that the
  trajectories orthogonally intersect these level sets, and that the origin is
  asymptotically stable since the inequality holds strictly. See @fig:8-7 for a
  schematic representation of the global phase portrait.

  #figure(
    cetz.canvas(length: 1.45cm, {
      import cetz.draw: *

      let levels = (1.15, 1.5, 2, 3, 4)
      let outer = levels.last()
      let level-color = rgb("#1d4e89")
      let flow = rgb("#9b2226")
      let n = 48

      let rx(c) = calc.sqrt(c / 2)
      let ry(c) = calc.sqrt(c)

      line(
        (-rx(outer) - 0.48, 0),
        (rx(outer) + 0.48, 0),
        mark: (end: "stealth", fill: black),
        stroke: 0.7pt,
      )
      line(
        (0, -ry(outer) - 0.48),
        (0, ry(outer) + 0.48),
        mark: (end: "stealth", fill: black),
        stroke: 0.7pt,
      )
      content((rx(outer) + 0.58, 0.02), $x$, anchor: "west")
      content((0.06, ry(outer) + 0.52), $y$, anchor: "south-west")

      for c in levels {
        circle(
          (0, 0),
          radius: (rx(c - 1), ry(c - 1)),
          stroke: level-color + 0.75pt,
        )
      }

      // Orthogonal trajectories of 2x^2 + y^2 = c are the parabolas x = k y^2
      // (and the two axes). They run into the origin.
      let y2-on(k, c) = {
        let kk = calc.abs(k)
        kk = kk * kk
        (-1 + calc.sqrt(1 + 8 * kk * c)) / (4 * kk)
      }
      let k-of(theta) = {
        let s = calc.sin(theta)
        calc.cos(theta) / (calc.sqrt(2 * outer) * s * s)
      }

      let flow-stroke = (paint: flow, thickness: 0.8pt, cap: "round", join: "round")
      let flow-mark = (end: "stealth", fill: flow, scale: 0.7)

      for theta in (20deg, 42deg, 64deg) {
        let mag = k-of(theta)
        for sign-k in (1, -1) {
          let k = sign-k * mag
          let y-outer = calc.sqrt(y2-on(k, outer))
          for s in (1, -1) {
            let y0 = s * y-outer
            let y-at(t) = y0 * (1 - 0.97 * t)
            line(
              ..range(n + 1).map(i => {
                let y = y-at(i / n)
                (k * y * y, y)
              }),
              stroke: flow-stroke,
            )
            // Arrow sits on the curve and points toward the origin.
            let y-tail = y-at(0.22)
            let y-tip = y-at(0.40)
            line(
              (k * y-tail * y-tail, y-tail),
              (k * y-tip * y-tip, y-tip),
              stroke: flow-stroke,
              mark: flow-mark,
            )
          }
        }
      }

      circle((0, 0), radius: 0.038, fill: black, stroke: none)
    }),
    caption: [
      Schematic phase portrait for $V(x, y) = 2x^2 + y^2$. The ellipses are the
      level sets $2x^2 + y^2 = c$, trajectories cross them at orthogonally and
      tend to the origin.
    ],
  ) <fig:8-7>
]

#pagebreak()

#exercise[
  Prove that the origin is asymptotically stable in the following system. What
  kind of stability has the origin in the linearized system?

  $
    cases(
      dot(x) &= -y - x y^2 + z^2 - x^3,
      dot(y) &= x + z^3 - y^3,
      dot(z) &= -x z - z x^2 - y z^2 - z^5
    )
  $
]

#solution[
  Let's try giving a Lyapunov function in the form $V(x, y, z) = a x^2 + b y^2
  + c z^2$, similar to what we have done in the previous problem.

  Again, the first two constraints for $V$ are clear to see, since it only has
  quadratic terms. What remains is $dot(V)(x, y, z) <^? 0$.

  $
    dot(V)(x, y, z) &= nabla V(x, y, z) dot f(x, y, z) \
    &= mat(2a x; 2b y; 2c z) dot mat(-x - x y^2 + z^2 - x^3; x + z^3 - y^3; -x z - z x^2 - y z^2 - z^5) \
    &= -2 a x y - 2 a x^2 y^2 + 2 a x z^2 - 2 a x^4 \ 
      &quad + 2 b x y + 2 b y z^3 - 2 b y^4 \ 
      &quad - 2 c x z^2 - 2 x^2 z^2 - 2 c y z^3 - 2 c z ^6 \
    &< (2 b - 2 a)x y + (2 a - 2 c) x z^2 + (2 b - 2 c) y z^3
  $

  In the last step we omited the terms where they appear with a minus sign and
  all variables are with even exponents. From this calculation we conclude that
  we must have $a = b = c$, and with this the level sets of the Lyapunov
  function are spheres, and the origin is *asymptotically* stable.

  Looking at the linearized of the original system we can see that the Jacobian at the origin is the following
  $
    f'(0, 0, 0) = mat(0, -1, 0; 1, 0, 0; 0, 0, 0),
  $
  which has eigenvalues $i, -i$, and $0$. The linearized system thus would only
  tell us that the origin is stable, but not necessarily *asymptotically*.
]
