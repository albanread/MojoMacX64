# Patches to the standard library

Every change this fork makes to Modular's standard library, so that a future
sync knows what to carry forward and why. A patch that only exists as a diff
is a patch someone re-applies blindly or drops silently.

**Write an entry when you change anything under `mojo/stdlib/`.** Say what
was wrong, not just what changed — the reasoning is the part a merge conflict
destroys.

The staged copies are downstream of this tree and are not edited by hand:

    mojo/stdlib/std/…                      the source of truth
    dist/CocoaMojo/lib/mojo/stdlib/…       staged by tools/make-dist.sh
    ~/Library/Application Support/Roast/…  the editable copy Roast installs

Changing one of the copies and not this tree means the next `make-dist.sh`
throws the change away.

---

## 2026-08-31 — the keyword-argument call surface (`std.objc.typed`, `std.sys._cocoakb`)

**Files:** `std/objc/typed.mojo`, `std/sys/_cocoakb.mojo`

**What and why.** Sprints P1 and P2 of `cocoa_improvements_design.md`: the
call direction grew its keyword form, for calls and for construction.
`win.setFrame(aRect, display=True)` now means `setFrame:display:`, and
`NSWindow(contentRect=..., styleMask=...)` constructs a window — the labels
are the selector's trailing parts (or, for construction, name an initialiser
or a factory class method), assembled into selectors INSIDE the SQL
(`?2 || ':' || ?4 || ':'`; `'initWith' || upper(substr(?2,1,1)) ||
substr(?2,2) || ...`), because joining them in Mojo would be string surgery,
which does not fold, and a result type conditioned on it would stay
symbolic. Three queries per label count for calls (selector, kind, class)
and two for construction (form, selector), five label counts, mirroring the
name-keyed tier; `Bound`/`BoundClass` gained `__call_kw_param__` overloads
and `Obj` gained static `__init_kw_param__` overloads, both re-dispatched to
by the compiler's new call hooks (names as StringLiteral parameters, values
positional). Verified by `spikes/s5-cocoakb/kwargs_call_test.mojo` and
`kwargs_init_test.mojo` (fold canary, instance/class/two-label calls,
init-form and factory-form construction against live objects) plus
`must_fail_kwarg_label.mojo` and `must_fail_kwarg_init.mojo` (a bad label of
either kind is a compile error naming the class and the labels).

**Carry forward:** yes — this is the fork's own surface, like the rest of
`std.objc`. On an upstream sync, the whole file moves aside rather than
merging.

---

## 2026-08-30 — `String._realloc_mutable` doubled on every copy-on-write

**File:** `std/collections/string/string.mojo`

**Symptom.** Roast died stepping the debugger:

    ABORT: std/memory/alloc.mojo: alloc failed: returned a null pointer

with the process's memory **flat** the whole way — 118 MB, never climbing.

**Cause.** `_realloc_mutable` grew with `max(capacity, capacity_bytes() * 2)`.
Doubling is an *append* heuristic: it buys amortised O(1) growth for a
string being built up. But this function is also how a **shared** string is
made unique — `_unsafe_mutable_ptr` calls it with the capacity the string
already has whenever `_is_unique()` is false:

```mojo
var new_cap = max(self.capacity_bytes(), capacity)
elif not self._is_unique() or new_cap > self.capacity_bytes():
    self._realloc_mutable(new_cap)
```

So every copy-on-write doubled a buffer that did not need to grow. The
diagnostic, with the content length beside it:

    want= 18874368   capacity= 9437184    cap_bytes= 9437184    byte_len= 4288
    want= 37748736   capacity= 18874368   cap_bytes= 18874368   byte_len= 4998
    want= 75497472   capacity= 37748736   cap_bytes= 37748736   byte_len= 5025
    want= 603979776  capacity= 301989888  cap_bytes= 301989888  byte_len= 6457

Five kilobytes of content, a capacity walking to 600 MB. Memory stayed flat
because each step frees the buffer before it, which is why this looked like
one absurd request rather than a runaway — it was the last doubling in a
chain.

**Patch.** Double only when the request actually exceeds the current
capacity. Otherwise honour it as given: a copy needs the size it has.

**Carry forward:** yes, and check upstream first — if this is fixed there,
take theirs.

---

## 2026-08-30 — `String._realloc_mutable` asked the allocator for zero bytes

**File:** `std/collections/string/string.mojo`

**Symptom.** A trap with a message that names the wrong culprit:

    alloc: `Layout.count()` must be > 0

**Cause.** The growth arithmetic was

```mojo
var new_capacity = (max(capacity, self.capacity_bytes() * 2) + 7) >> 3
var new_ptr = self._alloc(new_capacity << 3)
```

An empty inline `String` has `capacity_bytes() == 0`, so growing one by
nothing computes `(0 + 7) >> 3 == 0` and asks `alloc` for a zero-sized
layout. The allocator refuses — correctly — but the message describes the
allocator rather than the `String` that asked it for nothing.

**Patch.** Two changes, and deliberately not one:

- `new_capacity` is clamped to at least one unit, so the benign zero case
  allocates the smallest thing worth owning instead of trapping.
- A capacity that cannot hold the live length still aborts, now with a
  message that says the caller passed something that is not a size.

The second half is why this is not a blind clamp. Clamping a bad size would
allocate something small and then `memcpy` the old length into it, turning a
loud trap into silent heap corruption. A benign zero deserves a buffer; a
nonsense size deserves an abort that names itself.

**Carry forward:** yes. Neither half depends on anything else in this fork.

---

## Prior stdlib work, from the history

Most changes under `mojo/stdlib/` in this fork are not bug patches against
Modular's code — they are this fork's own surface (`std.objc`, `class`
support, the Cocoa database bridge) which happens to live in the stdlib tree.
They are listed here so an entry is never mistaken for a missing one, and
they are indexed rather than described: their reasoning is in the commits.

| Commit | What it is |
|---|---|
| `d3ce7c8a` | `std.objc.typed`: calling Cocoa as calls |
| `9c606281`, `1ffa4ce8` | `box_ref`: reaching a class's fields; nil as a state |
| `8666a03a`, `5d599de4`, `1e1217a0` | a returned class parameterises a type; the SDK chooses it |
| `bc422335`, `43121d47`, `ec26184f`, `ef6a68a6` | class fields live in the box |
| `fc991d41`, `3dfe3e02` | `class B(A)`; `@staticmethod` |
| `320832b2` | struct returns, and the IDE becomes entirely `class` |
| `e22ab603` | every `msg_send` in the IDE becomes a call |
| `5390d3b3` | fix-list entries 1–5, 7, 9 |
| `e8dd6790` | the stdlib README's fork notice |

This table was seeded from `git log -- mojo/stdlib` and is an index, not an
audit: nobody has gone back through those commits to separate a fix to
Modular's code from an addition of our own. If you touch one of them, write
it a proper entry above and delete its row here.

## `std/os/_macos.mojo` — the stat family binds the wrong symbol on x86-64

**What was wrong.** `_stat` and `_lstat` call `external_call["stat", ...]` and
`external_call["lstat", ...]`. On arm64 that is correct. On x86-64 macOS it
binds the wrong entry point, and everything stat-backed silently misreads.

macOS carries two generations of the stat family. The original has a 32-bit
`ino_t` and a correspondingly different `struct stat`; the 64-bit-inode
generation is exported under a `$INODE64` suffix, and `<sys/stat.h>` renames the
call at compile time with an `__asm` label, so C code that writes `stat` links
against `_stat$INODE64` without ever naming it. Compiling

    int probe(const char *p, struct stat *s) { return stat(p, s); }

for x86-64 emits exactly one undefined symbol: `_stat$INODE64`. arm64 has no
legacy generation — there `stat` IS the 64-bit-inode call and no renaming
happens.

`external_call` does no renaming anywhere, so it named the old entry point and
filled a modern `_c_stat` from a layout that does not match it. `st_mode` is at
offset 4 in the modern struct (sizeof 144); in the old one it is elsewhere.

**Why it survived.** The damage is quiet. `mkdir` succeeds, `exists` agrees, and
`isdir` on the directory just created answers False — so
`makedirs(p, exist_ok=True)` raises "path not created" for a path it did in fact
create. `isdir`, `isfile`, `islink`, `getsize` and `stat` are all affected, and
ordinary Mojo programs do not stat.

**The fix.** Name `stat$INODE64` / `lstat$INODE64` under
`comptime if CompilationTarget.is_x86()`, keeping the plain symbols everywhere
else. arm64 behaviour is unchanged.

**Found by** porting the IDE — its session store creates its own directory, and
that is the first code in either fork to depend on `isdir` being right.
