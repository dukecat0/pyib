/* pyib selection only; upstream files remain byte-identical. */
#ifndef PYIB_LTM_CONFIG_H
#define PYIB_LTM_CONFIG_H
#if defined(__APPLE__) && defined(__aarch64__) && !defined(__STDC_IEC_559__) && !defined(__GCC_IEC_559)
#define __STDC_IEC_559__ 1
#endif
#define LTM_NOTHING
#define MP_FIXED_CUTOFFS
#define BN_MP_INIT_C
#define BN_MP_CLEAR_C
#define BN_MP_READ_RADIX_C
#define BN_MP_TO_RADIX_C
#define BN_MP_COUNT_BITS_C
#define BN_MP_SET_U64_C
#define BN_MP_GET_MAG_U64_C
#define BN_MP_CMP_C
#define BN_MP_ADD_C
#define BN_MP_SUB_C
#define BN_MP_MUL_C
#define BN_MP_SET_DOUBLE_C
#define BN_MP_GET_DOUBLE_C
#define BN_MP_RADIX_SMAP_C
#define BN_MP_DIV_C
#endif
