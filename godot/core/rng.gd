class_name Rng
extends RefCounted

## Stateless hash-based deterministic RNG matching HINEL's core contract.
## All ML datasets and combat rolls use (seed_val, cursor) instead of unseeded randomness.

const MASK32: int = 0xFFFFFFFF


static func _imul32(a: int, b: int) -> int:
	# 32-bit unsigned wrapping multiply using split 16-bit halves to avoid 64-bit overflow.
	var ua: int = a & MASK32
	var ub: int = b & MASK32
	var a_lo: int = ua & 0xFFFF
	var a_hi: int = (ua >> 16) & 0xFFFF
	var b_lo: int = ub & 0xFFFF
	var b_hi: int = (ub >> 16) & 0xFFFF
	var low: int = a_lo * b_lo
	var mid: int = ((a_hi * b_lo + a_lo * b_hi) & 0xFFFF) << 16
	return (low + mid) & MASK32


static func random_at(seed_val: int, cursor: int) -> float:
	var h: int = ((seed_val & MASK32) ^ _imul32(cursor + 1, 0x9E3779B1)) & MASK32
	h = _imul32(h ^ (h >> 16), 0x85EBCA6B)
	h = _imul32(h ^ (h >> 13), 0xC2B2AE35)
	h = (h ^ (h >> 16)) & MASK32
	return float(h) / 4294967296.0


static func hash_string(value: String) -> int:
	var h: int = 2166136261
	var bytes: PackedByteArray = value.to_utf8_buffer()
	for b: int in bytes:
		h = (h ^ b) & MASK32
		h = _imul32(h, 16777619)
	return h & MASK32


static func combine_seed(base_seed: int, key: String) -> int:
	return ((base_seed & MASK32) ^ hash_string(key)) & MASK32
