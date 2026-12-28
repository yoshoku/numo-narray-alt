#ifndef NUMO_NARRAY_MH_FORMAT_H
#define NUMO_NARRAY_MH_FORMAT_H 1

#include "load_scalar.h"

#define DEF_NARRAY_FORMAT_ELEMENT_FUNC(tDType)                                                 \
  static VALUE format_##tDType(VALUE fmt, const char* ptr) {                                   \
    const auto x = numo::load_scalar<tDType>(ptr);                                             \
    if (NIL_P(fmt)) {                                                                          \
      char s[48];                                                                              \
      int n = m_sprintf(s, x);                                                                 \
      return rb_str_new(s, n);                                                                 \
    }                                                                                          \
    return rb_funcall(fmt, '%', 1, m_data_to_num(x));                                          \
  }

/* robject formats its element without the fixed buffer above: the element is an
   arbitrary Ruby object, so the length of its to_s is not bounded by anything
   this side controls. */
#define DEF_NARRAY_ROBJ_FORMAT_ELEMENT_FUNC()                                                  \
  static VALUE format_robject(VALUE fmt, const char* ptr) {                                    \
    const auto x = numo::load_scalar<robject>(ptr);                                            \
    if (NIL_P(fmt)) {                                                                          \
      VALUE v = rb_funcall(x, id_to_s, 0);                                                     \
      StringValue(v);                                                                          \
      return rb_str_new(RSTRING_PTR(v), RSTRING_LEN(v));                                       \
    }                                                                                          \
    return rb_funcall(fmt, '%', 1, m_data_to_num(x));                                          \
  }

#define DEF_NARRAY_FORMAT_LOOP_METHOD_FUNC(tDType)                                             \
  static void iter_##tDType##_format(na_loop_t* const lp) {                                    \
    size_t n;                                                                                  \
    char* p1;                                                                                  \
    char* p2;                                                                                  \
    ssize_t s1;                                                                                \
    ssize_t s2;                                                                                \
    size_t* idx1;                                                                              \
    const char* x;                                                                             \
    VALUE y;                                                                                   \
    VALUE fmt = lp->option;                                                                    \
                                                                                               \
    INIT_COUNTER(lp, n);                                                                       \
    INIT_PTR_IDX(lp, 0, p1, s1, idx1);                                                         \
    INIT_PTR(lp, 1, p2, s2);                                                                   \
                                                                                               \
    if (idx1) {                                                                                \
      for (size_t i = 0; i < n; i++) {                                                         \
        x = p1 + *idx1;                                                                        \
        idx1++;                                                                                \
        y = format_##tDType(fmt, x);                                                           \
        SET_DATA_STRIDE(p2, s2, VALUE, y);                                                     \
      }                                                                                        \
    } else {                                                                                   \
      for (size_t i = 0; i < n; i++) {                                                         \
        x = p1;                                                                                \
        p1 += s1;                                                                              \
        y = format_##tDType(fmt, x);                                                           \
        SET_DATA_STRIDE(p2, s2, VALUE, y);                                                     \
      }                                                                                        \
    }                                                                                          \
  }                                                                                            \
                                                                                               \
  static VALUE tDType##_format(int argc, VALUE* argv, VALUE self) {                            \
    VALUE fmt = Qnil;                                                                          \
    ndfunc_arg_in_t ain[2] = { { Qnil, 0 }, { sym_option } };                                  \
    ndfunc_arg_out_t aout[1] = { { numo_cRObject, 0 } };                                       \
    ndfunc_t ndf = { iter_##tDType##_format, FULL_LOOP_NIP, 2, 1, ain, aout };                 \
    rb_scan_args(argc, argv, "01", &fmt);                                                      \
    return na_ndloop(&ndf, 2, self, fmt);                                                      \
  }

#define DEF_NARRAY_FORMAT_METHOD_FUNC(tDType)                                                  \
  DEF_NARRAY_FORMAT_ELEMENT_FUNC(tDType)                                                       \
  DEF_NARRAY_FORMAT_LOOP_METHOD_FUNC(tDType)

#define DEF_NARRAY_ROBJ_FORMAT_METHOD_FUNC()                                                   \
  DEF_NARRAY_ROBJ_FORMAT_ELEMENT_FUNC()                                                        \
  DEF_NARRAY_FORMAT_LOOP_METHOD_FUNC(robject)

#endif /* NUMO_NARRAY_MH_FORMAT_H */
