#include "xint_macro.h"

// The minimum divided by -1 overflows, and x86 raises SIGFPE for it.
// Give the wrapped quotient, the same value as the minimum times -1.
static inline dtype m_div(dtype x, dtype y) {
  return (y == -1 && x == DATA_MIN) ? x : x / y;
}

static inline dtype m_mod(dtype x, dtype y) {
  return (y == -1 && x == DATA_MIN) ? 0 : x % y;
}

#define m_divmod(x, y, a, b)                                                                   \
  {                                                                                            \
    a = m_div(x, y);                                                                           \
    b = m_mod(x, y);                                                                           \
  }

#define m_sign(x) (((x) == 0) ? 0 : (((x) > 0) ? 1 : -1))

static inline dtype m_abs(dtype x) {
  if (x == DATA_MIN) {
    rb_raise(nary_eValueError, "cannot convert the minimum integer");
  }
  return (x < 0) ? -x : x;
}

static inline dtype int_reciprocal(dtype x) {
  switch (x) {
  case 1:
    return 1;
  case -1:
    return -1;
  case 0:
    rb_raise(rb_eZeroDivError, "divided by 0");
  default:
    return 0;
  }
}

static dtype pow_int(dtype x, int p) {
  dtype r = m_one;
  switch (p) {
  case 0:
    return 1;
  case 1:
    return x;
  case 2:
    return x * x;
  case 3:
    return x * x * x;
  }
  if (p < 0) rb_raise(nary_eValueError, "integers to negative integer powers are not allowed");
  while (p) {
    if (p & 1) r *= x;
    x *= x;
    p >>= 1;
  }
  return r;
}

static inline int64_t f_sum(size_t n, char* p, ssize_t stride) {
  int64_t x, y = 0;
  size_t i = n;
  for (; i--;) {
    x = *(dtype*)p;
    y += x;
    p += stride;
  }
  return y;
}

static inline int64_t f_prod(size_t n, char* p, ssize_t stride) {
  int64_t x, y = 1;
  size_t i = n;
  for (; i--;) {
    x = *(dtype*)p;
    y *= x;
    p += stride;
  }
  return y;
}
