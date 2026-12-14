# `ifnz-op`: results

Replaces intermediate pass atoms with `pure`/`ifnz` conditions.

## Setup

- Intel(R) Core(TM) i3-10110U CPU @ 2.10GHz, 4 threads, 7.6 GiB RAM, Linux
- MORK `5464713`, PathMap `233fbba`, with the MM2-Helper and mm2-stdlib wiring
- Larger data: copies of the test facts with renamed individuals (categories shared)
- Old and new runs alternated; times are medians of wall-clock time
- `ifnz-op` at `f322885` against its base `153afda`; 3 runs each
- MORK without any change to its evaluator

## Time and memory

| Run | Before | `ifnz-op` | Peak before | Peak `ifnz-op` |
|---|---|---|---|---|
| Full frequent miner, 1x data, min support 2 | 5.57 s (5.55-5.75) | 4.89 s (4.60-5.36) | 71 MB | 89 MB |
| Full frequent miner, 5x data, min support 10 | 5.24 s (5.04-5.32) | 4.95 s (4.91-5.54) | 9 MB | 12 MB |
| Full frequent miner, 10x data, min support 20 | 32.83 s (32.72-33.03) | 32.32 s (31.58-33.44) | 10 MB | 14 MB |
| Conjunction expansion, 5x data, min support 2 | 4.14 s (3.93-4.29) | 3.92 s (3.90-3.96) | 8 MB | 8 MB |

On 1x data `ifnz-op` was about 12% faster. On the other cases the gain was
about 6% or less and the ranges mostly overlap, so treat those as equal. It was
not slower in any case. It used more peak memory in the full miner because of the
MORK leak described below. Results were identical in every case.

## Requirement

Needs `u8_from_bool` from MM2-Helper (branch `u8_from_bool`), because `ifnz`
treats the text `false` as true.

## MORK bug: memory leak on failed `pure` evaluations

This branch works on stock MORK. The extra memory comes from a MORK bug that the
original code also has, only less often.

`ifnz` without an `else` returns an error to mean "write nothing". On any
evaluation error `EvalScope::eval` leaves its frames on the stack, and
`ExprSink` has no `Drop`, so their buffers are never freed.

With the fix below the full miner peaks at 12 MB at 1x data, both with and
without `ifnz` (71 MB and 89 MB before).

The fix is not part of this branch:

```diff
--- a/experiments/eval/src/lib.rs
+++ b/experiments/eval/src/lib.rs
@@ -83,8 +83,16 @@ impl EvalScope {
         // self.alloc_pool.clear();
         let sink = ExprSink::new(self.get_alloc());
         self.stack.push(StackFrame { sink, rest: 1, func: nothing });
-        self.push_eval()?;
-        self.eval_impl()?;
+        if let Err(er) = self.push_eval().and_then(|_| self.eval_impl()) {
+            // ExprSink does not free its buffer on drop, so an abandoned frame
+            // would leak it. Return the buffers to the pool.
+            while let Some(frame) = self.stack.pop() {
+                if !frame.sink.expr().ptr.is_null() {
+                    self.return_alloc(frame.sink.finish());
+                }
+            }
+            return Err(er);
+        }
         let top = self.stack.pop().unwrap();
         let rv = top.sink.finish();
         Ok(rv)
@@ -136,7 +144,10 @@ impl EvalScope {
                 let prev_frame = parent_frames.last_mut().unwrap();
                 let mut data = core::mem::take(&mut top_frame.sink).finish();
                 let offset = prev_frame.sink.as_ref().len();
-                (top_frame.func)(&mut ExprSource::new(data.as_ptr()), &mut prev_frame.sink)?;
+                if let Err(er) = (top_frame.func)(&mut ExprSource::new(data.as_ptr()), &mut prev_frame.sink) {
+                    self.return_alloc(data);
+                    return Err(er);
+                }
                 trace!(target: "eval", "{:?} ==> {:?}", mork_expr::serialize(&data[..]), mork_expr::serialize(&prev_frame.sink.as_ref()[offset..]));
                 let top = self.stack.pop().unwrap();
                 // return buffer to pool
```
