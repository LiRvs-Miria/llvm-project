// RED probe for https://github.com/llvm/llvm-project/issues/237126
//
// remove-dead-values erases the operands of ops it keeps alive: acc.data's
// `if` and dataOperands refer to erased arguments (replaced with ub.poison
// since #208881), and the OpenACC verifier rejects acc.data whose operands
// are not defined by data entry/exit ops or acc.getdeviceptr. The pass must
// leave the module verifiable.
//
// Minimal form: symbol-privatize only flips visibility, so a `private` func
// exercises the same RDV path as the original two-pass reproducer.
//
// FIXME: expected CHECK lines depend on the fix direction (RDV keeps acc.data
// intact vs erases it vs verifier accepts poison); add them with the fix.

// RUN: mlir-opt %s -pass-pipeline='builtin.module(remove-dead-values)' -o /dev/null

module {
  func.func private @data_if(%arg0: !llvm.ptr, %arg1: i1) {
    %c40_i64 = arith.constant 40 : i64
    %0 = acc.map_info varPtr(%arg0 : !llvm.ptr) varType(f32) size(%c40_i64 : i64) elementSize(4) name("a") descKind(none) mapFlags(to,from) -> !llvm.ptr
    acc.data if(%arg1) dataOperands(%0 : !llvm.ptr) {
      acc.terminator
    }
    return
  }
}
