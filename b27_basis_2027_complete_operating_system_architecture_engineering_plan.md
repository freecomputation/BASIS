# B27 (BASIS 2027) — Complete Operating System Architecture & Engineering Plan

**Repository:** `https://github.com/freecomputation/BASIS`  
**Designation:** `B27` (*BASIS 2027*)  
**Target Architecture:** `x86_64` (Unified Legacy BIOS + 64-bit UEFI)  
**Primary Language:** Systems BASIC (`BASIC-0` / `BASIC-1`)  
**Stage 0 Seed Compiler:** Fortran 2018 (`b27c0`)  

---

## 1. Vision & Core Architectural Laws

**B27** is a clean-slate, deterministic computational workstation engineered specifically for computer science, algorithms, compilers, and systems research. It combines the zero-overhead, boot-straight-to-work immediacy of FreeDOS with a modern 64-bit capability microkernel, hardware memory isolation, and a razor-thin graphical framebuffer shell.

B27 is **not** a rebuild of Unix, Linux, BSD, or Windows. It explicitly rejects four legacy assumptions inherited by mainstream operating systems:

1. **No Hierarchical Mutable Filesystem** $\rightarrow$ Replaced by a **Persistent Content-Addressed Object Graph** and atomic **Versioned State Cells**.
2. **No Stateful Ambient-Authority Processes** $\rightarrow$ Replaced by deterministic **Pure Compute Cells** and capability-gated **Effect Cells**.
3. **No Mouse, Window Manager, or VT100 Teletype Emulation** $\rightarrow$ Replaced by a **Pointerless Black Box Surface** with a compositor-intercepted modal keyboard engine.
4. **No Linear Scrolling** $\rightarrow$ Replaced by **Z-Axis Semantic Frames** enforcing the strict invariant: *1 Frame = 1 Physical Screen*.

### System Naming & Toolchain Conventions

| Component | Identifier | Plane / Language | Role |
| :--- | :--- | :--- | :--- |
| **System Mark** | `B27` | Boot banner & UI header | Official machine designation |
| **Sacred Core** | `b27-core` | Plane 0 (`BASIC-0`) | Hardware write-protected microkernel (~3k–6k LOC) |
| **Native Compiler** | `b27c` | Plane 1 (`BASIC-1`) | Self-hosting Systems BASIC native compiler (~5k–8k LOC) |
| **Stage 0 Seed** | `b27c0` | Host (Fortran 2018) | Throwaway bootstrap compiler (~1.5k LOC); retired at Stage 2 |
| **Source / Snapshots** | `.b27` | Object Store | Systems BASIC source modules and content-addressed snapshots |

---

## 2. The Two-Plane Architecture: Sacred Core vs. Mutable Fabric

B27 is openly mutable and self-recompiling from within the running OS, yet physically unbrickable. This is enforced by a hard silicon boundary between **Plane 0** and **Plane 1**.

### Plane 0: The Sacred Core (`b27-core` — Untouchable)
`b27-core` is small enough to audit line by line (3,000–6,000 lines of `BASIC-0`) and is hardware write-protected at boot via page-isolated `.text` (`R-X`) and `.rodata` (`R--`) segments combined with `CR0.WP = 1`. Even a Ring 0 fault cannot overwrite Sacred Core instructions.

`b27-core` enforces exactly five permanent invariants:
1. **Isolation & Capabilities:** 4-level page tables (`CR3` + `PCID`), address spaces, and unforgeable capability tables (`CSpace`).
2. **Tickless Compute Pinning:** Dedicated CPU core reservation, Local APIC timer masking, and hardware IRQ routing.
3. **Immutable Object Verification:** Cryptographic hash verification (BLAKE3-256) of the root system image.
4. **Hardware Watchdog & Panic Switch:** A 3-second dead-man liveness timer plus a hardware-intercepted panic chord (`META + Shift + Backspace`) handled directly in the Plane 0 keyboard IRQ handler.
5. **Atomic Generation Rollback:** A fixed 128-byte dual-slot boot descriptor containing `ACTIVE_HASH`, `FALLBACK_HASH`, `WATCHDOG_MS` (default `3000`), and `STATE_FLAGS`.

**Strict `BASIC-0` Kernel Constraints:**
* **Zero Kernel Heap:** All page tables, CSpace slots, cell descriptors, and frame allocator bitmaps live in fixed boot-time static arenas sized from the physical memory map.
* **No Recursion or Unbounded Loops:** Every loop carries a static iteration bound or hardware-event termination guarantee.

### Plane 1: The Mutable Fabric (`BASIC-1` — Openly Self-Compiling)
Everything above the Sacred Core—the Black Box compositor, keyboard chords, scheduler heuristics, storage/network drivers, TCP/IP stack, Legacy C Membrane, and `b27c` itself—lives as readable, typed Systems BASIC AST objects inside the Content-Addressed Object Store.

#### The Live Mutation Loop (`[F6:MUTATE]`)
1. **Inspect & Edit:** Jump straight to the live source AST of any running Plane 1 component inside a Black Box tile and modify it in Systems BASIC.
2. **Pure Compilation:** Press `[F6:MUTATE]`. B27 spawns a Pure Compute Cell running `b27c` (Instant Path) against the edited source tree, emitting a brand-new immutable system image hash in under 200 ms without altering the running system.
3. **Atomic Hot-Swap:** `b27-core` swaps the active Versioned State Cell pointer to the new hash and starts the 3-second hardware liveness watchdog.
4. **Self-Healing Guarantee:** If the modified Fabric boots cleanly and registers a healthy input/frame heartbeat, the new hash commits to `ACTIVE_HASH`. If it panics, deadlocks, or blanks the display (or if the user triggers `META + Shift + Backspace`), `b27-core` instantaneously reverts to `FALLBACK_HASH` and hands the user the exact crash trace.

---

## 3. Storage Paradigm: Persistent Content-Addressed Object Graph

B27 eliminates mutable byte-stream files and nested directory trees (`/etc`, `/var`).

* **Typed Immutable Objects:** Every artifact—a Systems BASIC AST, a compiled binary, a matrix, a graph, an execution trace, or a network capture—is an immutable, typed object identified by its **BLAKE3-256** cryptographic hash (forming a Merkle DAG). Objects map directly into memory with zero serialization or text parsing.
* **Versioned State Cells:** Mutable state exists solely as lightweight atomic root pointers referencing an immutable object hash. Updating state swaps the pointer atomically, making crash consistency, deduplication, and instant rollback ("rewind this workspace to 3 runs ago") native OS properties.
* **Structural & Lineage Queries:** Artifacts are located by type signatures, structural tags, or derivation lineage (e.g., *all matrices produced by solver X from dataset Y*) rather than memorized folder paths.

---

## 4. Execution Model: Pure Compute Cells vs. Effect Cells

B27 replaces Unix processes, UIDs/GIDs, environment variables, and `fork()`/`exec()` with two strictly separated execution classes:

### Pure Compute Cells (`PURE`)
* **Mathematical Isolation:** Given immutable input object handles, a Pure Cell computes and returns new immutable output objects. It holds **zero filesystem, zero network, zero wall-clock nondeterminism, and zero side-effect capabilities**.
* **Automatic Memoization:** Because execution is deterministic, B27 can automatically cache and memoize expensive runs keyed by `(binary_hash, input_hashes)`.
* **Tickless Bare-Metal Speed:** Pure Cells can claim dedicated hardware cores via `CORE_CLAIM`, disabling periodic timer interrupts and routing all IRQs to Core 0 for zero OS jitter.
* **First-Class Hardware Profiling & Math:** Direct access to `RDTSC` / `RDPMC` performance counters (cycles, instructions retired, branch mispredictions, L1/L2/L3 cache misses), full AVX2/AVX-512 SIMD register preservation, and default `2 MB` / `1 GB` hugepage arenas.

### Effect Cells (`EFFECT`)
* **Isolated Userspace Services:** Storage (NVMe/VirtIO), network (NIC + TCP/IP), and the Black Box UI run as unprivileged Ring 3 Effect Cells.
* **Zero Ambient Authority:** An Effect Cell can only interact with hardware or data for which it holds an explicit, revocable capability token (`NIC_TX`, `NVME_DMA`, `STATE_COMMIT`, `FB_REGION`).
* **IOMMU DMA Isolation:** Hardware IOMMU (Intel VT-d / AMD-Vi) restricts every userspace driver's DMA strictly to its own allocated buffers.

---

## 5. The 6-Primitive Ring Portal ABI

Instead of 350+ synchronous POSIX syscalls, `b27-core` exposes a single asynchronous **Ring Portal** mapped into every cell at `0x0000_7FFF_F000_0000` (4 KB page holding 64 cache-line-aligned 64-byte `RING_OP` entries).

### Shared ABI Record (`RING_OP`)

```basic
TYPE RING_OP ALIGN 64
  OPCODE   AS U16      ' 0x01..0x06
  FLAGS    AS U16      ' SYNC | HUGEPAGE | PURE | NO_IRQ
  STATUS   AS I32      ' Written by b27-core on completion
  CAP_SRC  AS U64      ' Source capability handle (CSpace slot)
  CAP_DST  AS U64      ' Target capability handle or new slot
  ARG0     AS U64      ' Address, core mask, or object hash pointer
  ARG1     AS U64      ' Length, rights mask, or IRQ line
  ARG2     AS U64      ' Entry point or metadata
  USER_TAG AS U64      ' Echoed unmodified to completion ring
END TYPE
```

### The Six Primitives

| Opcode | Primitive | Responsibility |
| :--- | :--- | :--- |
| `0x01` | `RING_SUBMIT` | Single `SYSCALL` trap (`RAX = 0x01`, `RDI = count`) to dispatch 1–64 queued ring entries in batch. |
| `0x02` | `CELL_SPAWN` | Allocates a new isolated address space (`CR3` + `PCID`) and initial CSpace; marks cell `PURE` or `EFFECT`. |
| `0x03` | `CAP_OP` | Grants, attenuates (narrows rights), or revokes a capability (`READ`, `WRITE`, `EXEC`, `GRANT`, `MAP_DMA`, `NET`, `MUTATE`). |
| `0x04` | `OBJ_MAP` | Maps physical frames or immutable Object Store pages into a cell's VSpace (`4 KB` or `2 MB` hugepages). |
| `0x05` | `CORE_CLAIM` | Pins a cell to a dedicated hardware core, masks its Local APIC timer, and enables SIMD/PMU counters. |
| `0x06` | `IRQ_BIND` | Routes a hardware interrupt vector directly to an Effect Cell's notification ring. |

### Capability Word Format & $O(1)$ Revocation
Every internal capability descriptor is a 64-bit word:
$$\text{CAP\_WORD} = [\text{TYPE}: 4\text{b} \mid \text{RIGHTS}: 12\text{b} \mid \text{EPOCH}: 16\text{b} \mid \text{OBJECT\_INDEX}: 32\text{b}]$$
Incrementing an object's `EPOCH` in `b27-core` instantaneously invalidates every delegated handle to that resource in $O(1)$ time.

### Performance Engineering
* **Two-Tier IPC:** Register-based fast-path handoff for short control messages; lock-free shared-memory ring buffers (`io_uring`-style) for bulk I/O with zero syscalls on the hot path.
* **TLB Preservation:** Hardware **PCIDs** (`CR4.PCIDE`) tag each cell's address space so switching between clients and userspace drivers does not flush the TLB.
* **Zero-Copy Page Transfer:** Bulk data moves between NIC driver, network stack, and applications by remapping page-table entries and transferring frame capabilities rather than copying bytes.

---

## 6. Hardware Target, Unified Boot, & x86_64 Memory Map

### Unified Legacy BIOS + UEFI Boot
B27 packs a single higher-half ELF64 `b27-core.elf` into a hybrid GPT/MBR ISO (`b27.iso`) using the **Limine Boot Protocol**. Both Legacy BIOS (MBR/CSM) and 64-bit UEFI hand control to `x64_trampoline.asm` already in 64-bit Long Mode with paging enabled, interrupts masked, a physical memory map, Higher-Half Direct Map (HHDM), linear VBE/GOP framebuffer, and SMP core launch structures.

### Canonical x86_64 Virtual Memory Map

| Virtual Address Range | Region | Privileges & Enforcement |
| :--- | :--- | :--- |
| `0x0000_0000_0000_0000` – `0x0000_7FFF_EFFF_FFFF` | **Plane 1 Cell VSpace** | Ring 3 (`U=1`), isolated per cell via `CR3` + `PCID`. |
| `0x0000_7FFF_F000_0000` – `0x0000_7FFF_F000_0FFF` | **Cell Ring Portal Page** | Ring 3 RW, `NX=1`; 64 `RING_OP` slots shared with `b27-core`. |
| `0xFFFF_8000_0000_0000` – `0xFFFF_BFFF_FFFF_FFFF` | **HHDM (Physical RAM)** | Ring 0 only (`U=0`), `NX=1`; used by `mmu.b27`. |
| `0xFFFF_C000_0000_0000` – `0xFFFF_C000_FFFF_FFFF` | **Sacred Core Arenas** | Ring 0 RW, `NX=1`; fixed boot-sized static tables (no heap). |
| `0xFFFF_FFFF_8000_0000` – `0xFFFF_FFFF_FFFF_FFFF` | **`b27-core` Code/Rodata** | Ring 0 **Read-Only** (`R/W=0`, `CR0.WP=1`); `.rodata` `NX=1`. |

### Core Allocation Policy
* **Core 0 (Effect Core):** Handles I/O APIC, NVMe/NIC IRQs, PS/2/USB keyboard scan-code interception, and the liveness watchdog.
* **Cores 1..N (Compute Cores):** Available for `CORE_CLAIM` tickless pinning with `CR4.OSFXSR`, `CR4.OSXSAVE`, and `CR4.PCE` enabled.

---

## 7. Systems BASIC & The Self-Hosting Compiler (`b27c`)

Systems BASIC retains BASIC's clean, readable, zero-boilerplate syntax while stripping legacy 1980s cruft (line numbers, implicit globals, dynamic variants, slow interpreters) and adding bare-metal systems primitives.

### Language Primitives
* **Fixed-Width Types:** `U8`, `U16`, `U32`, `U64`, `I64`, `F64`, `BOOL`, `CAP`, `HASH256`, cache-aligned `TYPE ... ALIGN 64`, and fixed-capacity arenas (zero GC pauses).
* **Capability-Checked Memory Views:** `VIEW PIXELS(W * H) AS U32 FROM CAP_FB` compiles to direct indexed load/store instructions with bounds checks (elided inside verified `FOR` ranges).
* **Compile-Time Purity:** `PURE FUNCTION` statically rejects `CAP` parameters, `ASM` blocks, and mutable module state. `EFFECT SUB` requires explicit capability parameters.
* **Two-Subset Discipline:** `BASIC-0` (Plane 0: static arenas only, no recursion, bounded loops, minimal `ASM`) vs. `BASIC-1` (Plane 1: full language, SIMD `VEC4`/`VEC8` intrinsics, Object Store queries, live Fabric mutation).

### Custom Native Compiler (`b27c`)
Built in 5,000–8,000 lines of Systems BASIC with zero LLVM/GCC host dependencies:
1. **Single-Pass Typed Parser:** Parses Systems BASIC straight into immutable AST objects in the Object Store.
2. **Instant Path (Default):** Linear-scan register allocation straight to raw x86_64 machine code; rebuilds all of Plane 1 in under 200 ms on `[F6:MUTATE]`.
3. **Compute Path (`OPTIMIZE`):** Applied to `PURE FUNCTION` kernels for loop unrolling, scalar replacement, and native AVX2/AVX-512 vectorization.

### Three-Stage Self-Hosting Bootstrap
* **Stage 0 (`seed/b27c0.f90`):** Throwaway ~1,500-line Fortran 2018 cross-compiler using flat static arrays (zero dynamic pointers). Emits NASM Intel-syntax x86_64 assembly with 16-byte stack alignment and zero red-zone usage. Compiles `b27-core` and Stage 1 `b27c`.
* **Stage 1:** Native `b27c` runs inside Plane 1 and compiles its own source tree.
* **Stage 2 (Fixed-Point Proof):** Stage 1 recompiles itself to emit Stage 2. When `BLAKE3(Stage 1) == BLAKE3(Stage 2)`, Fortran is retired permanently and B27 is 100% self-hosting.

---

## 8. The Black Box Surface: Pointerless & Zero-Scroll

The entire UI is a single userspace Effect Cell writing directly to the linear framebuffer—zero X11, Wayland, widget toolkits, cursor drivers, or pixel hit-testing. It understands only three primitives: **text grids**, **pixel buffers**, and the **top-bar function-key deck**.

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ [F1:+CELL] [F2:WEB] [F3:NET:UP] [F4:STORE] [F5:CAP] [F6:MUTATE]  Z:0/2 │ B27 │
├──────────────────────────────────────────────┬───────────────────────────────┤
│ $ run sieve @obj:9f4a                        │ [ CAPABILITY GRAPH ]          │
│ [#1] Table<PrimeStats> (0.614s, 50.8M rows)  │  [aa] term-1 : STORE(RO)      │
│   [as] inspect  [ad] plot  [af] pipe-to-cell │  [ab] web-0  : NET(443)       │
│                                              │  [ac] sieve  : PURE (NO I/O)  │
│ $ _                                          │  > press label to revoke/edit │
└──────────────────────────────────────────────┴───────────────────────────────┘
```

### Pointerless Input Engine
* **Compositor-Intercepted Secure Attention Key (`META`):** Intercepted before scan codes reach any cell. Untrusted code can never trap focus or collide with OS chords.
* **Function-Key Deck:** `F1` (+Cell), `F2` (Web), `F3` (Net/Airgap), `F4` (Object Store), `F5` (Capability Graph), `F6` (Live Mutate).
* **Four Deterministic Modes:**
  1. **Direct Input (Default):** Raw keystrokes stream to the focused cell.
  2. **Spatial / Tile (`META + h/j/k/l`):** Focus, split, move tiles, or pin to a tickless core (`META + p`).
  3. **Hint Targeting (`META + f`):** Overlays 1–2 home-row letters (`aa`, `as`, `ad`) onto every link, object action, or capability row; typing the label fires the action immediately.
  4. **Command Palette (`META + Space`):** Fuzzy search over commands, State Cells, object tags, and capabilities.
* **Handle-Based Selection:** Outputs receive local handles (`#1`, `#2`, `#3`) for keyboard piping/yanking—zero click-and-drag text selection.
* **Legacy Grid-Jump (`META + g`):** Optional 3×3 recursive keyboard grid strictly for legacy C graphical tools inside a Membrane.

### Abolishing Scrolling: Z-Axis Semantic Frames
**Strict Invariant:** *1 Frame = 1 Physical Screen.* Nothing ever overflows the bottom edge.
1. **Z-Axis Depth Traversal:** Source files, ASTs, logs, and tables render at **Depth 0 (Structural Map)** collapsed to fit 100% of the viewport. Typing a 2-letter hint dives inward (`Z:1`, `Z:2`) so the selected function or branch fills the screen; `Esc` climbs back out.
2. **Progressive Narrowing (Filter-to-Fit):** Flat datasets render aggregated distributions (histograms, min/max, buckets) plus a live predicate filter until the exact target subset fits inside one screen.
3. **Discrete Quantum Folios:** Linear prose (RFCs, papers, `[WEB]`) is typeset into exact screen-sized folios navigated via `n`/`p` (next/prev) and `t` (jump to Z:0 outline).

### Two-Tier `[WEB]` Strategy
* **Phase 1 (Native Barebones):** Port a lightweight C browser (**NetSurf** or **Dillo**) onto the Legacy C Membrane + framebuffer pixel-buffer protocol (~20 MB RAM, instant boot, ideal for docs, RFCs, Wikipedia, and repos) with native link-hinting exposed to `META + f`.
* **Phase 2 (Full Modern Web):** Either port **Ladybird** or run a disposable hardware-virtualized (VT-x) microVM appliance that streams only its pixel buffer and input events into a Black Box tile—keeping host B27 100% minimal and airgapped from browser exploits.

---

## 9. The Legacy C Membrane

To plug in existing C programs (`clang`, `sqlite3`, `lua`, `zstd`, NetSurf, GMP/MPFR, custom solvers) without contaminating B27 with POSIX semantics:

* **BASIC-Written Adapter:** The Membrane is a specialized Effect Cell written in Systems BASIC containing an ELF64 loader and a minimal `musl` libc syscall shim.
* **Object-to-File Projection:** Immutable OS objects are projected as synthetic read-only virtual files inside the Membrane's sealed view. Outputs written before exit are hashed into new immutable objects in the Object Store, and the Membrane is destroyed.
* **`posix_spawn()`-Only Policy:** Avoids native `fork()` to prevent copy-on-write kernel bloat and preserve explicit capability delegation.
* **Direct `EXTERN "C"` Bridge:** Systems BASIC routines can invoke C libraries directly via `EXTERN "C" FROM @obj:gmp` while keeping the C code memory-isolated inside a Membrane.

---

## 10. Repository Structure & Phased Build Roadmap

### `freecomputation/BASIS` Directory Layout

```text
BASIS/
├── Makefile                # Builds b27c0, compiles core, packs hybrid BIOS/UEFI ISO
├── boot/
│   └── limine.conf         # Unified Legacy BIOS + UEFI boot manifest
├── seed/                   # Stage 0 throwaway compiler (Fortran 2018, ~1,500 LOC)
│   ├── b27c0.f90           # CLI entry point & compiler driver
│   ├── mod_lexer.f90       # BASIC-0 tokenizer
│   ├── mod_parser.f90      # Flat-array AST builder
│   ├── mod_sema.f90        # BASIC-0 static invariants (no recursion, purity, alignment)
│   └── mod_emit_x64.f90    # x86_64 Intel-syntax NASM emitter (no red-zone)
├── core/                   # Plane 0 Sacred Core (BASIC-0, hardware write-protected)
│   ├── linker.ld           # Higher-half page-isolated ELF64 linker script
│   ├── x64_trampoline.asm  # Minimal CPU stub (Limine handoff, CR0.WP=1, GDT/IDT/SYSCALL)
│   ├── boot.b27            # Entry, serial init, framebuffer bar, B27 mark
│   ├── mmu.b27             # 4-level paging, PCID, 2 MB hugepages
│   ├── cspace.b27          # Static capability table & O(1) epoch revocation
│   ├── ring.b27            # 6-primitive Ring Portal dispatcher
│   └── watchdog.b27        # Liveness timer, panic chord, dual-slot rollback
├── fabric/                 # Plane 1 Mutable Fabric (BASIC-1, self-hosting)
│   ├── b27c/               # Native self-hosting Systems BASIC compiler
│   ├── store/              # Content-Addressed Object Store + Versioned State Cells
│   ├── blackbox/           # Pointerless framebuffer compositor & Z-axis frame engine
│   └── membrane/           # Legacy C ELF64 loader & virtual-file projector
└── spec/
    ├── ring_abi.md         # Frozen 64-byte RING_OP ABI
    └── basic0_grammar.md   # Formal BASIC-0 language grammar
```

### Engineering Milestones

| Milestone | Scope | Concrete Verification Deliverable |
| :--- | :--- | :--- |
| **M1: Boot & Seed** | `b27c0.f90`, `x64_trampoline.asm`, `boot.b27`, `linker.ld`, `Makefile` | Single `build/b27.iso` boots identically in QEMU Legacy BIOS and UEFI; pitch-black screen, 24px graphite bar, `B27` mark, `CR0.WP=1`, serial `B27 CORE ONLINE`. |
| **M2: Hardware Core** | GDT, IDT, PS/2 keyboard IRQ + panic chord, physical frame bitmap, 4-level MMU | `b27-core` manages physical RAM, maps `2 MB` hugepages, enables `PCID`, and traps `META + Shift + Backspace` unconditionally. |
| **M3: Capabilities & Ring** | `cspace.b27`, `ring.b27`, `watchdog.b27`, `SYSCALL`/`SYSRET` | First Ring 3 cell executes `RING_SUBMIT`, `CELL_SPAWN`, `CAP_OP`, `OBJ_MAP`, `CORE_CLAIM`, and `IRQ_BIND`; 3-second watchdog rollback verified. |
| **M4: Object Store & Black Box** | `fabric/store/`, `fabric/blackbox/`, VirtIO block driver | Content-addressed BLAKE3-256 object store persists State Cells; pointerless Black Box renders `F1`–`F6` deck, `META + f` hints, and `Z:0`/`Z:1` zero-scroll frames. |
| **M5: Self-Hosting (`b27c`)** | `fabric/b27c/` (Instant + Compute paths) | Stage 1 compiles Stage 2 inside B27 with `BLAKE3(Stage 1) == BLAKE3(Stage 2)`; live `[F6:MUTATE]` rebuilds Plane 1 in <200 ms; Fortran seed retired. |
| **M6: C Membrane & CS Workbench** | `fabric/membrane/`, `musl` shim, NetSurf, C tools | Unmodified ELF64 C binaries (`sqlite3`, `lua`, `clang`, NetSurf) run inside sealed Membranes; `EXTERN "C"` math libraries callable from `PURE` BASIC cells. |