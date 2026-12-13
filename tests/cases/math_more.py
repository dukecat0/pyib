"""math members beyond the basics: trigonometric and hyperbolic functions,
erf/erfc (GELU), atan2/hypot/copysign/fmod, trunc, degrees/radians,
isnan/isinf/isfinite and isclose with tolerances."""
import math

xs = [0.0, 0.5, -1.25, 3.0]
for x in xs:
    print(x, math.tan(x), math.atan(x), math.tanh(x), math.erf(x), math.erfc(x), math.sinh(x), math.cosh(x))
print(math.asin(0.5), math.acos(0.5), math.log1p(1e-10), math.expm1(1e-10))
print(math.atan2(1.0, -1.0), math.hypot(3, 4), math.copysign(2.0, -0.0), math.fmod(7.5, 2), math.fmod(-7, 3))
print(math.trunc(-2.7), math.trunc(3.9), math.degrees(math.pi), math.radians(180))
print(math.isnan(float("nan")), math.isnan(1.0), math.isinf(-math.inf), math.isinf(1e308), math.isfinite(2), math.isfinite(math.nan))
print(math.isclose(0.1 + 0.2, 0.3), math.isclose(1.0, 1.1), math.isclose(1.0, 1.05, rel_tol=0.1),
      math.isclose(0.0, 1e-12, abs_tol=1e-9), math.isclose(math.inf, math.inf), math.isclose(math.inf, 1e308))


def gelu(x):
    return 0.5 * x * (1.0 + math.erf(x / math.sqrt(2.0)))


print([round(gelu(v), 6) for v in (-1.0, 0.0, 1.0, 2.5)])
