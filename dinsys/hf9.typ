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

#let div(x) = $"div"(#x)$

#align(center)[
  #text(blue, size: 25pt)[*Homework 9*] \

  Toffalini Leonardo
]

#exercise[
  Determine whether the following systems have periodic orbits.
  1. 
  $
    cases(
      dot(x)&= 2 x - y + 36 x^3 - 15 y^2,
      dot(y)&= x + 2 y + x^2 y + y^5
    )
  $

  2. 
  $
    cases(
      dot(x)&= y - x(x^2 + y^2),
      dot(y)&= -x - y (x^2 + y^2)
    )
  $
]

#solution[
  For the first system, $div(f) = (2 + 108 x^2) + (2 + x^2 + 5 y^4) = 4 + 109
  x^2 + 5y^4$, which is positive for any $x, y in RR$. By the Bendixson
  criterion with $H = RR^2$ it follows that there may not be any periodic
  orbits in $H = RR^2$, since $div(f)$ does not change signs in $H$.

  For the second system, $div(f) = (- (x^2 + y^2) - 2 x^2) = (- (x^2 + y^2) - 2
  y^2) = -4 (x^2 + y^2)$, which is non positive for any $x, y in RR$. By the
  Bendixson criterion with $H = RR^2$ it follows that there may not be any
  periodic orbits in $H = RR^2$, since $div(f)$ does not change signs in $H$,
  and it vanishes only at $(x, y) = (0, 0)$ which is a single curve that is
  allowed in the Bendixson criterion.
]

#pagebreak()


#exercise[
  Determine whether the following system has a periodic orbit.
  $
    cases(
      dot(x)&= y,
      dot(y)&= y (1 - x^2 - 2 y^2) - x
    )
  $
]

#solution[
  Let $V(x, y) = x^2 + y^2$, we want to show that there is a compact open set
  $K$ that is positively invariant, which does not contain any equilibria.

  If we can show that for some $R > 0$ if $x^2 + y^2 > R$ then $dot(V)(x(t),
  y(t)) < 0$ along a solution $(x(t), y(t))$, and for some $r > 0$ if $x^2 +
  y^2 < r$ then $dot(V)(x(t), y(t)) > 0$ along a solution, then we get that the
  set $K = {(x, y) in RR^2: r^2 < x^2 + y^2 < R^2}$ is positively invariant.

  Carrying out the calculations we get
  $
    dot(V)(x(t), y(t)) &= 2 x dot(x) + 2 y dot(y) \
    &= 2 x y + 2 y^2 (1 - x^2 - 2 y^2) - 2 x y \
    &= 2 y^2 (1 - x^2 - 2 y^2).
  $

  If $x^2 + y^2 > 1$ then $dot(V)(x, y) < 0$ since $dot(V)(x, y) = 2 y^2 (1 -
  (x^2 + y^2) - y^2) <= 1 - (x^2 + y^2) < 0$.

  Next, we want to find $r > 0$ such that $1 - x^2 - 2 y^2 > 0$ whenever $x^2 +
  y^2 > 0$. We get $1 - x^2 - 2 y^2 = 1 - r^2 - y^2 >= 1 - 2 r^2$, since $y^2
  <= r^2$. By the previous calculation we conclude that $r^2 = 1/2$.

  In conclusion we get that the set $K = {(x, y) in RR^2 : 1/2 < x^2 + y^2 <
  1}$ is a Bendixson bag, since it is positively invariant, compact, and the
  only equilibrium of the system is $(0, 0)$ which sits outside $K$.

  Therefore, by the Poincarè--Bendixson theorem we get that there must be a
  periodic orbit inside $K$.
]

#pagebreak()


#exercise[
  Show that the unit radius circle lying in the $(x, y)$ plane is a periodic
  orbit of the following system, and determine it's stable and unstable
  manifolds.
  $
    cases(
      dot(x)&= -y + x(x^2 + y^2 - 1),
      dot(y)&= x + y(x^2 + y^2 - 1),
      dot(z)&= -z
    )
  $
]

#solution[
  We can clearly see that the $z = 0$ plane is invariant, meaning that whenever
  $z=0$, then the trajecotry remains in the $z = 0$, since $dot(z) = 0$. By the
  previous argument we can focus on the $(x, y)$ plane, meaning that it is
  enough to prove that the unit circle is a periodic orbit of the following
  system
  $
    cases(
      dot(x)&= -y + x(x^2 + y^2 - 1),
      dot(y)&= x + y(x^2 + y^2 - 1).
    )
  $

  Let $V(x, y) = x^2 + y^2$, let us calculate what happens to the solutions of
  the dynamical system along the level sets of the previous Lyapunov function
  $
    dot(V)(x(t), y(t)) &= 2 x dot(x) + 2 y dot(y) \
    &= -2 x y + 2 x^2 (x^2 + y^2 - 1) + 2 x y + 2 y^2 (x^2 + y^2 - 1) \
    &= 2 (x^2 + y^2) (x^2 + y^2 - 1)
  $

  By the previous calculation we see that $dot(V) = 0$ whenever $x^2 + y^2 = 1$
  meaning that the unit circle is invariant, meaning that if a trajectory
  starts on the unit circle it will remain on the unit circle. Therefore, for
  points where $x^2 + y^2 = 1$ the system further reduces to
  $
    cases(
      dot(x)&= -y,
      dot(y)&= x.
    )
  $

  By this we can clearly see that the unit circle is not only invariant, but
  the trajectories are periodic orbits, as the reduced system is a well known
  system.

  To find the periodic orbits stable and unstable manifolds it is easier to
  work with the system in polar coordinates. Let $x = r cos phi$ and $y = r sin
  phi$ and let $z$ remain in cartesian coordinates.

  $
    dot(r) cos phi - r dot(phi) sin phi &= dot(x) = - r sin phi + r cos phi (r^2 - 1) \
    dot(r) sin phi + r dot(phi) cos phi &= dot(y) = r cos phi + r sin phi (r^2 - 1) \
    ==> dot(r) &= - r sin phi cos phi + r cos^2 phi (r^2 - 1) + r cos phi sin phi + r sin^2 phi (r^2 - 1) \
    dot(r) &= r (r^2 - 1) \
    ==> r dot(phi) &= r cos^2 phi + r sin phi cos phi (r^2 - 1)+ r sin^2 phi - r sin phi cos phi (r^2 - 1) \
    dot(phi) &= 1
  $

  After all these calculations we get that the original system is equivalent to
  $
    cases(
      dot(r) &= r (r^2 - 1),
      dot(phi) &= 1,
      dot(z) &= -z.
    )
  $

  Again, from this we can see that $r = 1$ and $z = 0$ is a periodic orbit.

  To find the stable manifold of the orbit we need to find such points that
  converge to the orbit as $t -> oo$. If $r < 1$ then $dot(r) < 0$ and when $r
  > 1$ then $dot(r) > 0$, meaning that trajectories not on the periodic orbit
  tend away from the orbit. Furthermore, for any $z$ we have $z(t) -> 0$ as $t
  -> oo$. In conclusion, the stable manifold is the cylinder $W_s = {(x, y, z)
  in RR^3 : x^2 + y^2 = 1}$.

  For the unstable manifold we need the points that tend to the periodic orbit
  as $t -> -oo$. For any $z != 0$ we have $abs(z) -> oo$ as $t -> -oo$, thus $z
  = 0$. For any $r != 0$ we have $r -> 1$ as $t -> -oo$. In conclusion the
  unstable manifold is the $(x, y)$ plane without the origin $W_u = {(x, y, z)
  in RR^3 : z=0, (x, y) != 0}$
]
