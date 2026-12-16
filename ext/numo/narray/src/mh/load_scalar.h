#ifndef NUMO_NARRAY_MH_LOAD_SCALAR_H
#define NUMO_NARRAY_MH_LOAD_SCALAR_H 1

#include <cstring>

namespace numo {

template <class T> inline T load_scalar(const char* ptr) {
  T value;
  std::memcpy(&value, ptr, sizeof(value));
  return value;
}

} // namespace numo

#endif
