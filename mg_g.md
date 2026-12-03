# mg_g speed tests on Aire and calder (CPU and GPU)

Speed of the `mg_g` code (`mg_glob`) on the Aire cluster, on its CPU nodes and its NVIDIA L40S
GPUs, measured 24–27 Nov 2026. The test is the one used for the speed slide in `amr.pdf`
(Sam's desktop: Ryzen 9 9950X CPU, RTX 5060 GPU), so the two can be compared.

From 2 Dec 2026 the same tests also run on **calder**, Leeds' new cluster (128-core AMD EPYC 9555 CPU
nodes, NVIDIA H200 GPUs): see [2.9 Calder](#29-calder-planar-sod-on-calder) and [A19](#a19-calder-planar-sod-maxq-7).
Sections 1 and 2.1–2.8 are Aire.

Speeds are in **cell updates per second**: cells × time steps ÷ wall-clock time.

2026-12-02: speed_tests reorganised into <machine>/setup/<build> and <machine>/output/<build>; scripts renamed aire_*.sbatch.

2026-12-02, 20:36: glob split into two self-contained trees, `glob/aire/` and `glob/calder/`. Aire's paths in
this file (`glob/...`, `speed_tests/aire/setup/<build>/aire_<name>`) are now `glob/aire/...` and
`glob/aire/speed_tests/setup/<build>/<name>`; each tree has its own `env.sh`.

## Contents

- [List of tables](#list-of-tables)
- [1. Method](#1-method)
  - [1.1 Test problem](#11-test-problem)
  - [1.2 Hardware](#12-hardware)
  - [1.3 Builds](#13-builds)
    - [1.3.1 Programs](#131-programs)
    - [1.3.2 Compilers, flags and libraries](#132-compilers-flags-and-libraries)
  - [1.4 How the GPU code works](#14-how-the-gpu-code-works)
  - [1.5 How the domain is split](#15-how-the-domain-is-split)
  - [1.6 Timing](#16-timing)
  - [1.7 Tests](#17-tests)
- [2. Results](#2-results)
  - [2.1 CPU: one job over more cores (double precision)](#21-cpu-one-job-over-more-cores-double-precision)
  - [2.2 CPU: many separate 1-core jobs at once ($100^3$, double)](#22-cpu-many-separate-1-core-jobs-at-once-1003-double)
  - [2.3 GPU: one L40S and one core](#23-gpu-one-l40s-and-one-core)
  - [2.4 GPU: several L40S on 2 nodes ($630^3$ = 2.5e8 cells, MAXQ 7, MPI over TCP)](#24-gpu-several-l40s-on-2-nodes-6303--25e8-cells-maxq-7-mpi-over-tcp)
  - [2.5 Sod with 50 scalars ($200^3$, MAXQ 64, 57 values per cell)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell)
  - [2.6 Planar Sod, 400 × 400 × 800 (1.28e8 cells, MAXQ 7)](#26-planar-sod-400--400--800-128e8-cells-maxq-7)
  - [2.7 Memory](#27-memory)
  - [2.8 CPU node vs GPU, and Aire vs the slide](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)
  - [2.9 Calder: planar Sod on calder](#29-calder-planar-sod-on-calder)
- [Appendix A. Inputs, builds and scripts of each case](#appendix-a-inputs-builds-and-scripts-of-each-case)
  - [A1. CPU, one MPI job, MAXQ 12](#a1-cpu-one-mpi-job-maxq-12)
  - [A2. CPU, one MPI job, MAXQ 7](#a2-cpu-one-mpi-job-maxq-7)
  - [A3. CPU, separate 1-core jobs, MAXQ 12](#a3-cpu-separate-1-core-jobs-maxq-12)
  - [A4. CPU, separate 1-core jobs, MAXQ 7](#a4-cpu-separate-1-core-jobs-maxq-7)
  - [A5. CPU, one core, $400^3$, MAXQ 12](#a5-cpu-one-core-4003-maxq-12)
  - [A6. One GPU, double, MAXQ 12, $100^3$ and $200^3$](#a6-one-gpu-double-maxq-12-1003-and-2003)
  - [A7. One GPU, single, MAXQ 12, $100^3$ and $200^3$](#a7-one-gpu-single-maxq-12-1003-and-2003)
  - [A8. One GPU, double, MAXQ 7, $100^3$ and $200^3$](#a8-one-gpu-double-maxq-7-1003-and-2003)
  - [A9. One GPU, single, MAXQ 7, $100^3$ and $200^3$](#a9-one-gpu-single-maxq-7-1003-and-2003)
  - [A10. One GPU, double, MAXQ 12, $400^3$](#a10-one-gpu-double-maxq-12-4003)
  - [A11. One GPU, single, MAXQ 12, $400^3$](#a11-one-gpu-single-maxq-12-4003)
  - [A12. 6 GPUs on 2 nodes, double, MAXQ 7, $630^3$](#a12-6-gpus-on-2-nodes-double-maxq-7-6303)
  - [A13. 6 GPUs on 2 nodes, single, MAXQ 7, $630^3$](#a13-6-gpus-on-2-nodes-single-maxq-7-6303)
  - [A14. 2 GPUs on 2 nodes, single, MAXQ 7, $630^3$](#a14-2-gpus-on-2-nodes-single-maxq-7-6303)
  - [A15. CPU, Sod + 50 scalars, MAXQ 64](#a15-cpu-sod--50-scalars-maxq-64)
  - [A16. One GPU, Sod + 50 scalars, MAXQ 64, single and double](#a16-one-gpu-sod--50-scalars-maxq-64-single-and-double)
  - [A17. CPU, planar Sod, MAXQ 7](#a17-cpu-planar-sod-maxq-7)
  - [A18. One GPU, planar Sod, single, MAXQ 7](#a18-one-gpu-planar-sod-single-maxq-7)
  - [A19. Calder, planar Sod, MAXQ 7](#a19-calder-planar-sod-maxq-7)

## List of tables

- [Table 1. Commands mg_g reads in each kind of run](#table-1) (section 1.1)
- [Table 2. Aire's CPU and GPU nodes](#table-2) (section 1.2)
- [Table 3. The nine programs, by MAXQ and precision](#table-3) (section 1.3.1)
- [Table 4. Compilers and MPI](#table-4) (section 1.3.2)
- [Table 5. Compiler and flags for each source file](#table-5) (section 1.3.2)
- [Table 6. Libraries linked into mg_g](#table-6) (section 1.3.2)
- [Table 7. All test cases](#table-7) (section 1.7)
- [Table 8. Input files](#table-8) (section 1.7)
- [Table 9. CPU, one MPI job over more cores: cell updates per second](#table-9) (section 2.1)
- [Table 10. CPU, many separate 1-core jobs at once ($100^3$): cell updates per second](#table-10) (section 2.2)
- [Table 11. One L40S and one core: cell updates per second](#table-11) (section 2.3)
- [Table 12. Several L40S on 2 nodes ($630^3$, MAXQ 7)](#table-12) (section 2.4)
- [Table 13. Sod with 50 scalars against plain Sod ($200^3$): cell updates per second](#table-13) (section 2.5)
- [Table 14. Planar Sod, 400 × 400 × 800: cell updates per second](#table-14) (section 2.6)
- [Table 15. Main memory per cell](#table-15) (section 2.7)
- [Table 16. Aire against the desktop on the slide: cell updates per second](#table-16) (section 2.8)
- [Table 17. Calder's CPU and GPU nodes](#table-17) (section 2.9)
- [Table 18. Planar Sod, 400 × 400 × 800, on calder and Aire: cell updates per second](#table-18) (section 2.9)

## 1. Method

### 1.1 Test problem

- 3D spherical Sod shock tube on a uniform grid (one level, no refinement: `refcrit -1`,
  `derefcrit 0`), no gravity, explicit second-order scheme.
- Grids of $100^3$, $200^3$, $400^3$ and $630^3$ cells (input files `sod3.dat`, `sod3b.dat`, and
  copies of them with more cells).

**Set-up** (`sod3.dat`, `CASE CIRCLE` in `usr.c`):

- Domain $0 \le x, y, z \le 2$, one octant of the sphere: `SYMMETRIC` boundaries at 0, `FREE`
  (outflow) at 2.
- Gas at rest, $\gamma = 1.4$. Inside the sphere $r \le 1$: density 1, pressure 1. Outside:
  density 0.125, pressure 0.1.
- Scheme: explicit, second order, Godunov solver (`god`), `nowellbal`, no scalars. Time step from the
  Courant number `cn 0.3` per direction (0.9 summed over the 3 directions), so it shrinks as the
  cells get smaller.

**How it is run.** mg_g reads commands from a small input file on standard input. `march n` takes
n time steps:

<a id="table-1"></a>**Table 1.** Commands mg_g reads in each kind of run

| Run | Commands | Steps |
|---|---|---|
| CPU scaling (one MPI job) | `$read sod3`, `norepart`, `march 3`, `march 20`, `q` | 3 to settle, then 20 timed |
| CPU independent jobs | `$read sod3`, `march 3`, `march 20`, `q` | 3 to settle, then 20 timed |
| GPU (1 or 6 cards) | `$read sod3…`, `gpu`, `march 3`, `march 10`, `march 110`, `q` | 3 to settle, then 10 and 110 timed |

- `norepart` keeps the first split of the grid between processes for the whole run (the slabs of
  planes are never rebalanced).
- `gpu` switches on the GPU code, so every `march` after it runs on the card(s).
- The runs are short (23 or 123 steps), so the blast has only just started to spread: simulated
  time t = 0.0857 after 123 steps on $400^3$, and 0.0540 on $630^3$. They measure speed, not the
  solution.

### 1.2 Hardware

**Machine:** Aire, its CPU and GPU nodes below. Calder's nodes are in [Table 17](#table-17) ([2.9](#29-calder-planar-sod-on-calder)).

<a id="table-2"></a>**Table 2.** Aire's CPU and GPU nodes

| | CPU node | GPU node |
|---|---|---|
| Processors | 2 × AMD EPYC 9634, 168 cores, max 3.7 GHz | 24 cores |
| Cards | – | 3 × NVIDIA L40S, 45 GB each |
| Main memory | 772 GB | 256 GB |

Inside a CPU node, 7 cores share one L3 cache (a "chiplet", 24 in all), and 21 cores (3 chiplets)
share one set of memory channels (a NUMA domain, 8 in all).

### 1.3 Builds

**Machine:** built on Aire's login node. The calder builds are in [A19](#a19-calder-planar-sod-maxq-7).

- One source, three programs: CPU (`makemg mpi`), GPU with double-precision arithmetic on the card
  (`makemg gpu`), GPU with single precision on the card (`makemg gpus`). The CPU side is always
  double precision; there was no single-precision CPU build.
- Each was built with MAXQ 12 (the number of values a cell can hold; our default, needed for the
  gravity wave runs), with MAXQ 7 (the smallest for 3D gas, as on the slide), and with MAXQ 64 (for
  runs with many scalars, e.g. Sod + 50 scalars needs 57).
- Built for the L40S (`sm_89`) with the Aire module `openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2`.

#### 1.3.1 Programs

MAXQ is fixed when mg_g is compiled (`#define MAXQ` in `mg_g/struct.h` sets the size of arrays in
every cell and face), so there is one program per MAXQ. The GPU code's limit on values per cell
follows it (`GQ = MAXQ` in `gpu.cu`). Each folder's `aire_build.sh` sets MAXQ for its own build only and
puts `struct.h` back to 12. Each build lives in `glob/speed_tests/aire/setup/<build>/`, with its
`aire_build.sh`, build logs and test scripts; paths below are relative to `glob/speed_tests/aire/setup/`:

<a id="table-3"></a>**Table 3.** The nine programs, by MAXQ and precision

| MAXQ | CPU (double) | GPU, double on the card | GPU, single on the card |
|---|---|---|---|
| 7 | `mg_cpu_double_q7/bin/mg_g` (built 30 Nov) | `mg_gpu_double_q7/bin/mg_g_gpu` (26 Nov) | `mg_gpu_single_q7/bin/mg_g_gpus` (30 Nov) |
| 12 | `mg_cpu_double/bin/mg_g` (30 Nov) | `mg_gpu_double/bin/mg_g_gpu` (29 Nov) | `mg_gpu_single/bin/mg_g_gpus` (30 Nov) |
| 64 | `mg_cpu_double_q64/bin/mg_g` (29 Nov) | `mg_gpu_double_q64/bin/mg_g_gpu` (29 Nov) | `mg_gpu_single_q64/bin/mg_g_gpus` (29 Nov) |

- The CPU side is double precision in all of them. Each CPU program also contains the GPU code as an
  emulation on the CPU (the `gpu` command), without a card.
- They are not all from the same code:
  - **MAXQ 7, GPU double (26 Nov):** has the several-card code, but on the card still the old fixed
    limit of 12 values per cell. It ran the $630^3$ double run.
  - **All the others (29–30 Nov):** the latest code, with the GPU limit following MAXQ. The 30 Nov
    builds also have the planar Sod case `SODLAST`.
  - The earlier results were run with older builds of the same folders (e.g. the MAXQ 7 CPU results
    with the 24 Nov build); the previous programs are kept as `*.pre_*`.
- For another MAXQ, copy a `_q64` folder and change the number in its `aire_build.sh`.

#### 1.3.2 Compilers, flags and libraries

All three programs are built by Sam's `makemg` from `src/Makefile`, after `module purge` and
`module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2`. Below, `$mg` is the `mg_glob` directory.

<a id="table-4"></a>**Table 4.** Compilers and MPI

| Tool | Version |
|---|---|
| C / C++ compilers (`gcc`, `g++`) | GCC 13.2.0 |
| MPI (`mpicc`, `mpic++` wrap GCC 13.2.0) | Open MPI 5.0.6 |
| CUDA (`nvcc`, `libcudart`) | CUDA 12.6 (V12.6.77), from `/opt/apps/pkg/compilers/cuda/12.6.2` |

<a id="table-5"></a>**Table 5.** Compiler and flags for each source file

| Source files | Compiler | Flags |
|---|---|---|
| main code (`main.c`, `start.c`, `march.c`, `mg.c`, `mug.c`, `grid.c`, `usr.c`, `mf.c`, `photo.c`, …) | `g++` | `-O3 --no-warnings -DDOUBLE -I$mg/lib` |
| `para.c` (processes and halo exchange; needs `mpi.h`) | `mpic++` | `-O3 --no-warnings -DDOUBLE -I$mg/lib` |
| KPP chemistry, Roe solver, remap (`kpp.c`, `ionosphere_*.c`, `roe.c`, `remap.c`) | `gcc` | `-O3 --no-warnings -DDOUBLE -I$mg/lib` |
| `gpu.cu`, CPU program (`makemg mpi`: host emulation) | `g++ -x c++` | `-O3 --no-warnings -DDOUBLE` |
| `gpu.cu`, GPU double (`makemg gpu`) | `nvcc -x cu` | `-O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE` |
| `gpu.cu`, GPU single (`makemg gpus`) | `nvcc -x cu` | as GPU double, plus `-DGPUSINGLE` |

- `-DDOUBLE`: every `float` in the code becomes `double` (8-byte numbers). `-DGPUSINGLE` only changes
  the arithmetic on the card to 4-byte numbers; the copy of the solution on the CPU side stays double.
- `-I$mg/lib` picks up the X11 and readline header files kept in `lib`, since Aire has none installed.
- `-fmad=false` stops `nvcc` merging multiplies and adds, so the card's arithmetic follows the CPU
  code's more closely.
- MAXQ (7 or 12) is set in `mg_g/struct.h` before the build, not by a flag.

**Linking**

Everything is linked with `mpic++ -Ikpp_obj`, against:

<a id="table-6"></a>**Table 6.** Libraries linked into mg_g

| Library | What it is | How it was built |
|---|---|---|
| `$mg/lib/dparcmpi.a` | Sam's parallel library (parc, MPI version) | `mpicc -O3 -w -Wno-write-strings -DDOUBLE -I$mg/lib -DPARC_MPI` (`Createlib`) |
| `$mg/lib/dmuvi.a` | Sam's plotting and command-line library (MUVI 2.20) | `gcc -O3 -w -Wno-write-strings -DDOUBLE -I$mg/lib` (`Createlib`) |
| `-lX11` | X11 (plots) | system `/usr/lib64/libX11.so.6` |
| `-lreadline -lncurses` | command line editing | system `libreadline.so.8`, `libncurses.so.6` |
| `-lpthread` | threads | system |
| `-lcudart` (GPU programs only) | CUDA runtime | `/opt/apps/pkg/compilers/cuda/12.6.2/lib64` |
| Open MPI 5.0.6 | MPI library (added by `mpic++`) | the Aire module |

- Sam's libraries are built in double precision (`dparcmpi.a`, `dmuvi.a`) to match mg_g. If they
  were single precision, they would pass 4-byte numbers to a program that expects 8-byte ones.
- Aire has the run-time X11, readline and ncurses libraries but not the `.so` links needed to link
  against them, so `Createlib` adds those links in `$mg/lib/syslibs`, which is linked with
  `-L$mg/lib/syslibs`.

### 1.4 How the GPU code works

The GPU path covers uniform Cartesian grids only. Typing `gpu` in mg_g switches it on, and each
`march` then runs on the card(s). The CPU side keeps the whole grid, in double precision, in its
usual cells.

**One `march n` on the GPU:**

1. **CPU → card, once.** The solution on the finest level is copied into flat arrays on the card,
   together with tables worked out on the CPU (boundary states; for the atmosphere cases the
   balanced background, sponge and wave forcing).
2. **On the card, every step.** The card does the whole time step itself:
   - the primitives and the largest wave speed, which sets the time step;
   - for each direction, the first-order face fluxes, added into the cells; then the half step;
   - the limited slopes and second-order fluxes; then the full update;
   - the sources.

   The new solution stays on the card for the next step.
3. **Card → CPU, once.** After the n steps, the solution is copied back into the CPU's cells. The
   CPU then fills in the coarser levels and does all output.

**What the CPU does during the steps.** It sets the time step from the card's largest wave speed and
keeps the clock and the time-dependent boundary values. With several cards, it also stages the edge
planes through main memory, swaps them over MPI, and agrees the time step with the other processes.
It does not see the solution: its cells keep the state from the start of the `march`, there is no
regridding, and there is no output until the `march` ends. If the job stops mid-`march`, those
steps are lost.

**Fixed cost per `march`.** The copy to the card and back takes about 30 s on one card at $400^3$, and
about 22 s on 6 cards at $630^3$. To get output during a long run, split it into several marches,
each followed by a `write`, and keep each `march` long enough for the copy to be small. For
example, 1000 steps at $400^3$ on one card take about 7 minutes in double, so the copy adds under 10%.

**Several cards.** One MPI process per card. Each process takes a slab of planes of the last
coordinate, and only the edge planes travel during the steps, three times a step: the primitives at
the start, the primitives after the half step, and the slopes. They go card → main memory → MPI
→ the neighbour's main memory → its card.

**Precision.** In the single-precision program, the working arrays and the arithmetic on the card
(primitives, slopes, fluxes, rates) are 4-byte numbers. The solution stored on the card stays
double, and so does the CPU side.

### 1.5 How the domain is split

mg_g splits a uniform grid into **slabs of planes of the last coordinate listed** in the `.dat` file,
one slab per MPI process. In every problem here Z is listed last, so each process gets a range of
z planes covering the whole x–y extent. Neighbouring slabs swap their edge planes (halo cells) every
step; on the GPU, three times a step. The drawings are side views (x across, z up), not to scale.

**Spherical Sod** ($100^3$–$630^3$ on $[0, 2]^3$; also with 50 scalars at $200^3$). One octant of the
sphere: the high-pressure gas (`*`, radius 1) sits in the corner at the origin, symmetric at 0, free at
2. Shown with 4 processes; with N processes each slab has $n_z / N$ planes (e.g. $400^3$ on 128 cores:
3.1 planes each).

```
   z = 2    +----------------------------+
            |         process 4          |
   z = 1.5  +----------------------------+  <- edge planes swapped between neighbours
            |         process 3          |
   z = 1    +*---------------------------+
            |*****    process 2          |
   z = 0.5  +********--------------------+
            |*********  process 1        |
   z = 0    +----------------------------+
          x = 0        x = 1          x = 2
   symmetric at 0 (x, y, z), free at 2;  * = sphere, r = 1
```

The waves spread out from the corner, so the lower slabs hold the shock first; the work per cell is
almost the same everywhere, so this hardly matters.

**Independent 1-core jobs** (`independent`, $100^3$). Not split: each job is a complete copy of the
whole $100^3$ problem on its own core (job j on core j).

```
   core 0: [ whole 100^3 grid ]   core 1: [ whole 100^3 grid ]   ...   core N-1: [ whole 100^3 grid ]
```

**One GPU** (1 card, 1 core). Not split: the whole grid goes to the one card at the start of each
`march` and comes back at the end; the CPU side keeps its own copy.

```
   CPU (1 core, main memory): whole grid  --copy-->  card: whole grid, n steps  --copy-->  CPU
```

**Several GPUs** ($630^3$, one process and one card per slab, 2 GPU nodes). Processes are placed in
order, so each node holds neighbouring slabs. Edge planes go card → main memory → MPI → the
neighbour's main memory → its card: inside a node through shared memory, between the nodes over TCP.

```
   6 cards (3 per node), 105 z planes each        2 cards (1 per node), 315 z planes each

   z = 2 +-----------------------+                 z = 2 +-----------------------+
         | process 5, card 3     |  node 2               |                       |
         +-----------------------+                       |  process 1, card 1    |  node 2
         | process 4, card 2     |  node 2               |                       |
         +-----------------------+                       |                       |
         | process 3, card 1     |  node 2         z = 1 +=======================+ <- over TCP
         +=======================+ <- over TCP           |                       |
         | process 2, card 3     |  node 1               |  process 0, card 1    |  node 1
         +-----------------------+                       |                       |
         | process 1, card 2     |  node 1               |                       |
         +-----------------------+                 z = 0 +-----------------------+
         | process 0, card 1     |  node 1
   z = 0 +-----------------------+
```

**Planar Sod** (400 × 400 × 800 cells: x, y from −25 to 25, z from 0 to 100). The interface is at
z = 50, so the shock runs up and the rarefaction runs down **across** the slab boundaries. Shown with
8 processes (100 z planes, 12.5 units of z each); with 128 processes each slab is 6.25 planes.

```
   z = 100 +--------------------------------+
           |           process 8            |   low pressure:
           +--------------------------------+   density 0.125, pressure 0.1
           |           process 7            |
           +--------------------------------+   ^ shock moves up (speed ~1.75)
           |           process 6            |   |
           +--------------------------------+   |
           |           process 5            |   |
   z = 50  +================================+  <- interface at the start
           |           process 4            |   |
           +--------------------------------+   | rarefaction moves down (head ~1.18)
           |           process 3            |   v
           +--------------------------------+
           |           process 2            |   high pressure:
           +--------------------------------+   density 1, pressure 1
           |           process 1            |
   z = 0   +--------------------------------+
         x = -25                         x = 25
   free (outflow) on every face; the GPU run holds the whole grid on one card
```

### 1.6 Timing

- **CPU:** `march 3` to settle, then `march 20` timed. The speed is mg_g's "wall clock speed" for
  the timed march.
- **GPU:** `march 3`, then two timed marches of 10 and 110 steps. Taking the difference removes the
  fixed copy cost: speed per step = 100 × cells ÷ (time of `march 110` − time of `march 10`).
- **Checks:** every run of the same grid reached the same simulated time, whatever the number of
  processes, cards, MAXQ or precision.

### 1.7 Tests

**Machine:** Aire for every test in this section. The calder tests are in [2.9](#29-calder-planar-sod-on-calder) and [A19](#a19-calder-planar-sod-maxq-7).

**Where they are.** All test scripts, inputs and results are in `glob/speed_tests/aire/` (moved to
`glob/speed_tests/` on 30 Nov, and split by machine on 2 Dec). `aire/setup/<build>/` holds the
scripts (`aire_*.sbatch`) and inputs (`.dat`); `aire/output/<build>/` holds each job's results and
Slurm log. `<build>` is named after the build the tests use, and since 2 Dec the build itself lives
there too (`aire_build.sh`, build logs and `bin/`), so `speed_tests/aire/setup/mg_gpu_single_q7/`
holds both `bin/mg_g_gpus` and the tests that run it.

**Running a test.** `cd glob/speed_tests/aire/setup/<folder>` and `sbatch aire_<script>.sbatch`. The
scripts take their paths from `calcs/env.sh`. Each job makes `run_<job number>/` in
`speed_tests/aire/output/<folder>/`, with the mg_g output, `machine.txt` (the node and its CPU or
card) and a summary `speeds.txt`. The Slurm log `<name>_<job number>.log` goes in the same folder.

**MPI settings on Aire.** Open MPI's default network library (Omni-Path, PSM2) crashed, both inside a
node and between nodes. Inside a node the runs use shared memory (`--mca pml ob1 --mca btl self,sm`),
and between nodes plain TCP (`--mca pml ob1 --mca btl self,sm,tcp`). Processes are bound to cores
(`--bind-to core`, filled in order), and the CPU runs use `norepart`.

<a id="table-7"></a>**Table 7.** All test cases (the inputs, build and script of each are in the [Appendix](#appendix-a-inputs-builds-and-scripts-of-each-case))

| Folder in `speed_tests/aire/setup/` | Script | Problem | How it runs | Jobs |
|---|---|---|---|---|
| `mg_cpu_double`, `mg_cpu_double_q7` | `aire_cpu_scaling.sbatch` | spherical Sod, $100^3$, $200^3$, $400^3$ | one MPI job on 1–168 cores of one node | 9624248 (MAXQ 12), 9624288 (MAXQ 7) |
| `mg_cpu_double`, `mg_cpu_double_q7` | `aire_independent.sbatch` | spherical Sod, $100^3$ | 1–168 separate 1-core jobs at once, job j on core j | 9624249, 9624289 |
| `mg_cpu_double` | `aire_one_core_400.sbatch` | spherical Sod, $400^3$ | 1 core | 9627465 |
| `mg_gpu_double`, `mg_gpu_single` and their `_q7` | `aire_gpu_speed.sbatch` | spherical Sod, $100^3$ and $200^3$ | 1 card, 4 cores | 9624225, 9624226, 9624290, 9624291 |
| `mg_gpu_double`, `mg_gpu_single` | `aire_gpu_400.sbatch` | spherical Sod, $400^3$ | 1 card, 1 core | 9627466, 9627467 |
| `mg_gpu_double_q7`, `mg_gpu_single_q7` | `aire_mgpu_630.sbatch` | spherical Sod, $630^3$ | 2 GPU nodes × 3 cards, 1 core per card | 9637624, 9637625 (first tries 9628966, 9628974 failed) |
| `mg_gpu_single_q7` | `aire_mgpu2_630.sbatch` | spherical Sod, $630^3$ | 2 GPU nodes × 1 card | 9657388 |
| `mg_gpu_double_q7` | `aire_mgpu2_630.sbatch` | spherical Sod, $630^3$, double | 2 GPU nodes × 1 card | not run (may not fit on the cards) |
| `mg_cpu_double_q64` | `aire_s50_200.sbatch` | spherical Sod + 50 scalars, $200^3$ | 8, 16, 32, 64 cores, one run after another, on a booked whole node | 9659058 |
| `mg_gpu_single_q64` | `aire_s50_200.sbatch` | spherical Sod + 50 scalars, $200^3$ | 1 card, 1 core; single then double | 9659059 |
| `mg_cpu_double_q7` | `aire_sodlast.sbatch` | planar Sod, 400 × 400 × 800 | 8, 16, 32, 64, 128 cores, one run after another, on a booked whole node | 9674624 |
| `mg_gpu_single_q7` | `aire_sodlast.sbatch` | planar Sod, 400 × 400 × 800 | 1 card, 1 core, single | 9674625 |

<a id="table-8"></a>**Table 8.** Input files

| File | Problem |
|---|---|
| `glob/mg_g/test_glob/sod3.dat`, `sod3b.dat` | spherical Sod (`CASE CIRCLE`, radius 1) on $[0,2]^3$, $100^3$ and $200^3$, symmetric at 0 and free at 2 |
| `speed_tests/aire/setup/mg_cpu_double/sod3c.dat` (also in `mg_cpu_double_q7/`) | the same, $400^3$ |
| `speed_tests/aire/setup/mg_gpu_single_q7/sod3f.dat` | the same, $630^3$ |
| `speed_tests/aire/setup/mg_cpu_double_q64/sod3s50.dat` | the same, $200^3$, carrying 50 advected scalars (`CASE SCALAR`, `SCALARS 50 ADVECT 50`; needs MAXQ 64) |
| `speed_tests/aire/setup/mg_cpu_double_q7/sodlast.dat` | planar Sod (`CASE SODLAST`): x and y from −25 to 25, z from 0 to 100, 400 × 400 × 800 cells of 0.125, interface at z = 50, outflow (`FREE`) on every face. z is listed last, so the processes get slabs of x–y planes and the waves cross them |

All use `god` (the Godunov solver), `nowellbal`, `cn 0.3` and one level (`refcrit -1`, `derefcrit 0`).

**The planar Sod case (`CASE SODLAST`, added to `mg_g/usr.c` on 30 Nov).** The same states as `SOD`
(density 1 and pressure 1 on one side, 0.125 and 0.1 on the other), but with the interface across the
**last** listed coordinate, at 50 (fixed in the code, whatever the domain), so the waves travel along
the direction the processes are split in. Shock speed about 1.75: it reaches z = 100 at about
t = 29. Rarefaction head about 1.18: it reaches z = 0 at about t = 42. The tests reach only about
t = 0.4 (CPU) and 2.3 (GPU).

**Notes**

- `.dat` lines must stay under about 100 characters (longer ones are ignored).
- `write` on more than one process fails if the data path (`$mg_g_data`) is very long: the extra
  processes' file names come out garbled (seen with a path of about 100 characters). Use a short path.
- `*.pre_halo` scripts are the versions from before the 26 Nov MPI fix, kept for reference.

## 2. Results

### 2.1 CPU: one job over more cores (double precision)

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores; [Table 2](#table-2)), booked whole. The 1-core $400^3$ run (marked *) was on another Aire CPU node.

<a id="table-9"></a>**Table 9.** CPU, one MPI job over more cores: cell updates per second

| Processes | $100^3$ MAXQ 12 | $100^3$ MAXQ 7 | $200^3$ MAXQ 12 | $200^3$ MAXQ 7 | $400^3$ MAXQ 12 | $400^3$ MAXQ 7 |
|---|---|---|---|---|---|---|
| 1 | [1.16e6](#a1-cpu-one-mpi-job-maxq-12) | [1.24e6](#a2-cpu-one-mpi-job-maxq-7) | [1.12e6](#a1-cpu-one-mpi-job-maxq-12) | [1.23e6](#a2-cpu-one-mpi-job-maxq-7) | [0.22e6](#a5-cpu-one-core-4003-maxq-12) * | |
| 2 | [1.99e6](#a1-cpu-one-mpi-job-maxq-12) | [2.03e6](#a2-cpu-one-mpi-job-maxq-7) | [1.96e6](#a1-cpu-one-mpi-job-maxq-12) | [2.01e6](#a2-cpu-one-mpi-job-maxq-7) | | |
| 4 | [2.91e6](#a1-cpu-one-mpi-job-maxq-12) | [3.12e6](#a2-cpu-one-mpi-job-maxq-7) | [2.88e6](#a1-cpu-one-mpi-job-maxq-12) | [2.82e6](#a2-cpu-one-mpi-job-maxq-7) | | |
| 8 | [3.25e6](#a1-cpu-one-mpi-job-maxq-12) | [3.01e6](#a2-cpu-one-mpi-job-maxq-7) | [3.31e6](#a1-cpu-one-mpi-job-maxq-12) | [3.25e6](#a2-cpu-one-mpi-job-maxq-7) | | |
| 16 | [4.91e6](#a1-cpu-one-mpi-job-maxq-12) | [4.67e6](#a2-cpu-one-mpi-job-maxq-7) | [5.07e6](#a1-cpu-one-mpi-job-maxq-12) | [4.82e6](#a2-cpu-one-mpi-job-maxq-7) | | |
| 32 | [7.21e6](#a1-cpu-one-mpi-job-maxq-12) | [6.86e6](#a2-cpu-one-mpi-job-maxq-7) | [7.91e6](#a1-cpu-one-mpi-job-maxq-12) | [7.57e6](#a2-cpu-one-mpi-job-maxq-7) | [8.77e6](#a1-cpu-one-mpi-job-maxq-12) | [8.10e6](#a2-cpu-one-mpi-job-maxq-7) |
| 64 | | | [12.9e6](#a1-cpu-one-mpi-job-maxq-12) | [12.4e6](#a2-cpu-one-mpi-job-maxq-7) | [15.0e6](#a1-cpu-one-mpi-job-maxq-12) | [13.7e6](#a2-cpu-one-mpi-job-maxq-7) |
| 128 | | | | | [24.0e6](#a1-cpu-one-mpi-job-maxq-12) | [23.3e6](#a2-cpu-one-mpi-job-maxq-7) |
| 168 (whole node) | | | | | **[27.8e6](#a1-cpu-one-mpi-job-maxq-12)** | **[26.4e6](#a2-cpu-one-mpi-job-maxq-7)** |

\* A separate run, on another CPU node. One core on $400^3$ is 5 times slower per cell than on $100^3$
or $200^3$; not yet understood.

- More cores help, but far from in proportion. Each doubling gives about 1.6 times the speed from 8
  to 128 processes, and the whole node gives 24 times one core.
- 4 to 8 processes gain almost nothing, because they all sit in one chiplet and share its memory
  bandwidth.
- Bigger grids scale a little better (more work per process for the same communication).
- MAXQ 7 and 12 are within about 10%, with no consistent difference.

### 2.2 CPU: many separate 1-core jobs at once ($100^3$, double)

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores; [Table 2](#table-2)), booked whole.

<a id="table-10"></a>**Table 10.** CPU, many separate 1-core jobs at once ($100^3$): cell updates per second

| Jobs at once | Each job, MAXQ 12 | All together, MAXQ 12 | Each job, MAXQ 7 | All together, MAXQ 7 |
|---|---|---|---|---|
| 1 | [1.16e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [1.2e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [1.24e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [1.2e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 2 | [1.08e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [2.2e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [1.16e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [2.3e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 4 | [0.80e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [3.2e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [0.80e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [3.2e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 8 | [0.53e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [4.2e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [0.50e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [4.0e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 16 | [0.38e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [6.1e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [0.36e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [5.7e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 32 | [0.38e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [12.2e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [0.35e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [11.1e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 64 | [0.34e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [21.9e6](#a3-cpu-separate-1-core-jobs-maxq-12) | [0.31e6](#a4-cpu-separate-1-core-jobs-maxq-7) | [20.1e6](#a4-cpu-separate-1-core-jobs-maxq-7) |
| 168 | [0.33e6](#a3-cpu-separate-1-core-jobs-maxq-12) | **[55.2e6](#a3-cpu-separate-1-core-jobs-maxq-12)** | [0.31e6](#a4-cpu-separate-1-core-jobs-maxq-7) | **[51.2e6](#a4-cpu-separate-1-core-jobs-maxq-7)** |

- **Memory bandwidth is the limit, per group of cores.** One chiplet tops out at about 3.2e6 and one
  NUMA domain at about 6.9e6 together. A job alone in a new chiplet or domain runs at nearly full
  speed (0.94–1.17e6).
- **The whole node does 5.5e7, 48 times one job.** That's twice one MPI job on all 168 cores (2.8e7),
  which spends much of its time exchanging boundaries: each slab is only about 2.4 planes thick.
- Spreading MPI processes over chiplets (`--map-by l3cache` or `--map-by numa`) should help at low
  core counts; not tested.

### 2.3 GPU: one L40S and one core

**Machine:** Aire, one GPU node, using one of its 3 NVIDIA L40S cards ([Table 2](#table-2)). The RTX 5060 row is Sam's desktop, taken from the slide.

<a id="table-11"></a>**Table 11.** One L40S and one core: cell updates per second

| Precision (on the card) | MAXQ | $100^3$ | $200^3$ | $400^3$ |
|---|---|---|---|---|
| double | 12 | [1.5e8](#a6-one-gpu-double-maxq-12-1003-and-2003) | [1.4e8](#a6-one-gpu-double-maxq-12-1003-and-2003) | [1.47e8](#a10-one-gpu-double-maxq-12-4003) |
| double | 7 | [1.5e8](#a8-one-gpu-double-maxq-7-1003-and-2003) | [1.4e8](#a8-one-gpu-double-maxq-7-1003-and-2003) | |
| single | 12 | [3.6e8](#a7-one-gpu-single-maxq-12-1003-and-2003) | [2.8e8](#a7-one-gpu-single-maxq-12-1003-and-2003) | [3.30e8](#a11-one-gpu-single-maxq-12-4003) |
| single | 7 | [4.3e8](#a9-one-gpu-single-maxq-7-1003-and-2003) † | [2.9e8](#a9-one-gpu-single-maxq-7-1003-and-2003) | |
| RTX 5060 on the slide, double / single | 7 | 5.4e7 / 1.8e8 | 5.8e7 / 1.9e8 | |

† Rests on only 0.23–0.28 s of timing, so probably noise.

- **Single is 2–2.5 times double.** The card is much faster than that at single-precision arithmetic,
  so the code is probably limited by moving data.
- **MAXQ makes no difference on the card,** because the card stores only the values in use (7 here).
- **Speed per cell hardly depends on grid size.** The copy to the card and back costs about 30 s per
  `march` at $400^3$.

### 2.4 GPU: several L40S on 2 nodes ($630^3$ = 2.5e8 cells, MAXQ 7, MPI over TCP)

**Machine:** Aire, two GPU nodes (3 NVIDIA L40S each; [Table 2](#table-2)), joined over TCP.

One process and one core per card. $630^3$ needs 2 GPU nodes for its main memory (about 206 GB per node).

<a id="table-12"></a>**Table 12.** Several L40S on 2 nodes ($630^3$, MAXQ 7)

| Cards | Precision (on the cards) | Time per step | Speed | Per card |
|---|---|---|---|---|
| 6 (3 per node) | single | [0.22 s](#a13-6-gpus-on-2-nodes-single-maxq-7-6303) | **[1.13e9](#a13-6-gpus-on-2-nodes-single-maxq-7-6303)** | [1.89e8](#a13-6-gpus-on-2-nodes-single-maxq-7-6303) |
| 6 (3 per node) | double | [0.52 s](#a12-6-gpus-on-2-nodes-double-maxq-7-6303) | **[4.84e8](#a12-6-gpus-on-2-nodes-double-maxq-7-6303)** | [0.81e8](#a12-6-gpus-on-2-nodes-double-maxq-7-6303) |
| 2 (1 per node) | single | [0.66 s](#a14-2-gpus-on-2-nodes-single-maxq-7-6303) | **[3.78e8](#a14-2-gpus-on-2-nodes-single-maxq-7-6303)** | [1.89e8](#a14-2-gpus-on-2-nodes-single-maxq-7-6303) |

- **Each card runs at 55–57% of its speed alone,** with 2 cards as with 6. So 6 cards are about 3.3–3.4
  times one card, and 2 cards 1.14 times. The likely cost is the edge-plane swaps (three a step,
  through main memory and over TCP between the nodes); not measured separately.
- The copy cost per `march` is about 22 s with 6 cards and about 110 s with 2, because it scales with
  the size of each card's slab.

### 2.5 Sod with 50 scalars ($200^3$, MAXQ 64, 57 values per cell)

**Machine:** Aire. CPU rows: one CPU node (2 × AMD EPYC 9634, 168 cores). L40S rows: one L40S on a GPU node. The plain Sod column comes from the Aire runs of [2.1](#21-cpu-one-job-over-more-cores-double-precision) and [2.3](#23-gpu-one-l40s-and-one-core).

The $200^3$ Sod carrying 50 advected scalars (`CASE SCALAR`, `SCALARS 50 ADVECT 50`), with the MAXQ 64
programs, compared with the plain $200^3$ Sod (7 values per cell). CPU: one MPI job on 8–64 cores of
a booked whole node, double. GPU: one card and one core.

<a id="table-13"></a>**Table 13.** Sod with 50 scalars against plain Sod ($200^3$): cell updates per second

| Run | 50 scalars | Plain Sod | Slowdown |
|---|---|---|---|
| CPU, 8 cores | [0.99e6](#a15-cpu-sod--50-scalars-maxq-64) | [3.31e6](#a1-cpu-one-mpi-job-maxq-12) | 3.3 |
| CPU, 16 cores | [1.55e6](#a15-cpu-sod--50-scalars-maxq-64) | [5.07e6](#a1-cpu-one-mpi-job-maxq-12) | 3.3 |
| CPU, 32 cores | [2.26e6](#a15-cpu-sod--50-scalars-maxq-64) | [7.91e6](#a1-cpu-one-mpi-job-maxq-12) | 3.5 |
| CPU, 64 cores | [3.48e6](#a15-cpu-sod--50-scalars-maxq-64) | [12.9e6](#a1-cpu-one-mpi-job-maxq-12) | 3.7 |
| 1 L40S, single | [1.72e7](#a16-one-gpu-sod--50-scalars-maxq-64-single-and-double) | [2.8e8](#a7-one-gpu-single-maxq-12-1003-and-2003) | 16 |
| 1 L40S, double | [8.4e6](#a16-one-gpu-sod--50-scalars-maxq-64-single-and-double) | [1.4e8](#a6-one-gpu-double-maxq-12-1003-and-2003) | 17 |

- **The card slows down far more than the data per cell grows** (about 7.8 times). The likely reason,
  not measured: with up to 64 values per cell, each thread's working arrays no longer fit in the
  card's fastest memory (registers), and fewer threads run at once.
- **The CPU slows down much less**, because much of its work per cell does not depend on the scalars
  (the gas, the Riemann solves, walking the cell lists).
- **So with many species, the card's lead shrinks a lot:** one card in double is 2.4 times 64 cores (4.9
  times in single), against about 11 times for the plain Sod.
- Main memory: 4.6 kB per cell on the GPU node (36.5 GB at $200^3$).

### 2.6 Planar Sod, 400 × 400 × 800 (1.28e8 cells, MAXQ 7)

**Machine:** Aire. CPU rows: one CPU node (2 × AMD EPYC 9634, 168 cores). L40S row: one L40S on a GPU node. The same test on calder is in [2.9](#29-calder-planar-sod-on-calder).

Planar Sod (`CASE SODLAST`) on x, y from −25 to 25 and z from 0 to 100, cells of 0.125, interface at
z = 50. The processes get slabs of x–y planes, so the waves cross them. CPU: one MPI job on 8–128
cores of a booked whole node, double. GPU: one card and one core, single.

<a id="table-14"></a>**Table 14.** Planar Sod, 400 × 400 × 800: cell updates per second

| Run | Speed | Times 8 cores |
|---|---|---|
| CPU, 8 cores | [3.21e6](#a17-cpu-planar-sod-maxq-7) | 1.00 |
| CPU, 16 cores | [5.40e6](#a17-cpu-planar-sod-maxq-7) | 1.68 |
| CPU, 32 cores | [7.91e6](#a17-cpu-planar-sod-maxq-7) | 2.47 |
| CPU, 64 cores | [16.2e6](#a17-cpu-planar-sod-maxq-7) | 5.06 |
| CPU, 128 cores | **[27.7e6](#a17-cpu-planar-sod-maxq-7)** | 8.64 |
| 1 L40S, single | **[2.82e8](#a18-one-gpu-planar-sod-single-maxq-7)** | 88 |

- **CPU:** each doubling of cores gives 1.5–2 times the speed; 128 cores are 8.6 times 8 cores. About
  the same as the spherical Sod at $400^3$ (13.7e6 and 23.3e6 on 64 and 128 cores), with twice the
  cells; the waves crossing between the slabs make no visible difference.
- **One card (single) is 10 times 128 cores (double).**
- **One card with the newest program does 2.82e8,** close to one card's 3.30e8 on the spherical $400^3$
  with the older program. So each card's lower speed in the several-card runs (1.89e8) comes mostly
  from using several cards, not from the newer code.
- The fixed cost per `march` is about 64 s here (1.28e8 cells handled by one core).

### 2.7 Memory

**Machine:** Aire, the CPU and GPU node runs above. Calder's figures are in [2.9](#29-calder-planar-sod-on-calder).

<a id="table-15"></a>**Table 15.** Main memory per cell

| Run | Main memory per cell | Case |
|---|---|---|
| MAXQ 12, CPU or GPU run | 1.7–1.9 kB | |
| MAXQ 7, GPU run | 1.65–1.7 kB | |
| MAXQ 64 + 50 scalars, GPU run | 4.6 kB | [A16](#a16-one-gpu-sod--50-scalars-maxq-64-single-and-double) |
| MAXQ 7, planar Sod 400 × 400 × 800: GPU run / CPU on up to 128 cores | 1.65 kB / 1.75 kB | [A18](#a18-one-gpu-planar-sod-single-maxq-7), [A17](#a17-cpu-planar-sod-maxq-7) |
| On the card | about 340 bytes in double (Sam's figure, not measured); about half in single | |

- **Main memory, not the cards, limits the problem size.** The CPU side keeps the whole grid.
- The largest grid on one GPU node (240 GB usable) is about $500^3$ (MAXQ 12) or $520^3$ (MAXQ 7).
  $630^3$ needs 2 GPU nodes, and $800^3$ needs 4–5.

### 2.8 CPU node vs GPU, and Aire vs the slide

**Machine:** the Aire column is Aire's CPU nodes (2 × AMD EPYC 9634, 168 cores) and L40S GPU nodes ([Table 2](#table-2)). The Slide column is Sam's desktop (Ryzen 9 9950X, RTX 5060), taken from the slide, not run by us.

<a id="table-16"></a>**Table 16.** Aire against the desktop on the slide: cell updates per second

| Cells | Run | Precision | Aire | Slide (Ryzen 9 9950X / RTX 5060) | Case |
|---|---|---|---|---|---|
| $100^3$, $200^3$ | 1 CPU core ($100^3$, $200^3$) | double | 1.1–1.2e6 | 1.8e6 | [A1](#a1-cpu-one-mpi-job-maxq-12), [A2](#a2-cpu-one-mpi-job-maxq-7) |
| $100^3$ | 16 cores, one MPI job ($100^3$) | double | 4.7e6 | 4.3e6 | [A2](#a2-cpu-one-mpi-job-maxq-7) |
| $400^3$ | Whole CPU node, one MPI job (168 cores, $400^3$) | double | 2.6–2.8e7 | – | [A1](#a1-cpu-one-mpi-job-maxq-12), [A2](#a2-cpu-one-mpi-job-maxq-7) |
| $100^3$ each | Whole CPU node, 168 separate jobs ($100^3$ each) | double | 5.5e7 | – | [A3](#a3-cpu-separate-1-core-jobs-maxq-12) |
| $100^3$–$400^3$ | One GPU ($100^3$–$400^3$) | double | 1.4–1.5e8 | 5.4e7 | [A6](#a6-one-gpu-double-maxq-12-1003-and-2003), [A8](#a8-one-gpu-double-maxq-7-1003-and-2003), [A10](#a10-one-gpu-double-maxq-12-4003) |
| $100^3$–$400^3$ | One GPU ($100^3$–$400^3$) | single | 2.9–3.6e8 | 1.8–1.9e8 | [A7](#a7-one-gpu-single-maxq-12-1003-and-2003), [A9](#a9-one-gpu-single-maxq-7-1003-and-2003), [A11](#a11-one-gpu-single-maxq-12-4003) |
| $630^3$ | 6 GPUs, 2 nodes ($630^3$) | double / single | 4.8e8 / 1.1e9 | – | [A12](#a12-6-gpus-on-2-nodes-double-maxq-7-6303), [A13](#a13-6-gpus-on-2-nodes-single-maxq-7-6303) |
| $630^3$ | 2 GPUs, 2 nodes ($630^3$) | single | 3.8e8 | – | [A14](#a14-2-gpus-on-2-nodes-single-maxq-7-6303) |
| $200^3$ | One GPU, 50 scalars ($200^3$) | double / single | 8.4e6 / 1.7e7 | – | [A16](#a16-one-gpu-sod--50-scalars-maxq-64-single-and-double) |
| $400^2 \times 800$ | 128 CPU cores, planar Sod (400 × 400 × 800) | double | 2.8e7 | – | [A17](#a17-cpu-planar-sod-maxq-7) |
| $400^2 \times 800$ | One GPU, planar Sod (400 × 400 × 800) | single | 2.8e8 | – | [A18](#a18-one-gpu-planar-sod-single-maxq-7) |

- **One L40S in double is about 5 whole CPU nodes** running one MPI job, or about 120 single cores. In
  single precision it is about 10 CPU nodes.
- **Core for core, Aire is slower than the desktop** (3.7 vs 5.7 GHz), but a whole node is about 6 times
  the desktop. The L40S is 1.5–3 times the RTX 5060.
- **The GPU code covers uniform grids only.** For a problem that needs fine cells only in a small region,
  the CPU code with adaptive refinement can still win.
- **With many species the card's lead shrinks:** with 50 scalars ($200^3$), one card in double is only 2.4
  times 64 CPU cores (see "Sod with 50 scalars" above).

### 2.9 Calder: planar Sod on calder

**Machine:** calder ([Table 17](#table-17)). CPU rows: one CPU node, `calder-cpu077` (`calder-cpu-turin`, 2 × AMD EPYC 9555, 128 cores). One-GPU rows (single and double): one NVIDIA H200 NVL on `calder-h200-07` (`calder-gpu-hopper`). 2-GPU rows (double and single): two H200 NVL on one node, `calder-h200-01`. The Aire column is the Aire runs of [2.6](#26-planar-sod-400--400--800-128e8-cells-maxq-7) (one Aire CPU node; one L40S).

Calder is Leeds' new cluster; its own copy of the code is `glob/calder/` (see [A19](#a19-calder-planar-sod-maxq-7)).
The test is the planar Sod of [2.6](#26-planar-sod-400--400--800-128e8-cells-maxq-7) (400 × 400 × 800 = 1.28e8
cells, MAXQ 7), with the same scripts and steps as on Aire.

<a id="table-17"></a>**Table 17.** Calder's CPU and GPU nodes

| | CPU node (`calder-cpu-turin`) | GPU node (`calder-gpu-hopper`) |
|---|---|---|
| Processors | 2 × AMD EPYC 9555 (Turin), 128 cores | 2 × AMD EPYC 9555, 128 cores |
| Cards | – | 8 × NVIDIA H200 NVL, 143 GB each |
| Main memory (usable) | about 717 GB | about 1.4 TB |

<a id="table-18"></a>**Table 18.** Planar Sod, 400 × 400 × 800, on calder and Aire: cell updates per second

| Cells | Run | Precision | Calder | Aire | Calder / Aire |
|---|---|---|---|---|---|
| $400^2 \times 800$ | 8 CPU cores (400 × 400 × 800) | double | 7.92e6 | 3.21e6 | 2.5 |
| $400^2 \times 800$ | 16 CPU cores (400 × 400 × 800) | double | 12.4e6 | 5.40e6 | 2.3 |
| $400^2 \times 800$ | 32 CPU cores (400 × 400 × 800) | double | 19.8e6 | 7.91e6 | 2.5 |
| $400^2 \times 800$ | 64 CPU cores (400 × 400 × 800) | double | 27.2e6 | 16.2e6 | 1.7 |
| $400^2 \times 800$ | 128 CPU cores (400 × 400 × 800) | double | **53.6e6** | 27.7e6 | 1.9 |
| $400^2 \times 800$ | One GPU (400 × 400 × 800) | single | **8.46e8** (H200) | 2.82e8 (L40S) | 3.0 |
| $400^2 \times 800$ | 2 GPUs, one node (400 × 400 × 800) | single | **1.65e9** (2 × H200) | – | |
| $400^2 \times 800$ | One GPU (400 × 400 × 800) | double | **5.36e8** (H200) | – | |
| $400^2 \times 800$ | 2 GPUs, one node (400 × 400 × 800) | double | **1.03e9** (2 × H200) | – | |

- **One H200 is 3.0 times one L40S** in single precision: 100 steps of 1.28e8 cells in 15.1 s
  (march 110 took 37.05 s, march 10 took 21.92 s). The fixed cost per `march` is about 20 s, against 64 s on Aire.
- **CPU: a calder node is 1.7–2.5 times Aire at the same core count.** 128 calder cores do 5.36e7, 6.8 times
  8 cores (Aire: 8.6 times). Each doubling gives 1.4–2.0 times the speed; 32 to 64 cores gains least (1.37).
  Calder has 128 cores per node against Aire's 168, so the CPU test stops at 128.
- **One H200 (single) is 16 times a whole calder CPU node (double)**; on Aire one L40S was 10 times 128 cores.
- **One H200 in double: 5.36e8**, 100 steps in 23.9 s (march 110 took 46.71 s, march 10 took 22.82 s).
  Single is only 1.6 times double on the H200 (2–2.5 times on the L40S, Table 11). In double one H200 is
  10 times a whole calder CPU node, and about 3.6 times one L40S in double on cubes (1.4–1.5e8, Table 11;
  Aire has no planar Sod run in double on a card).
- Main memory: 206 GB on the GPU single run and 210 GB on the GPU double run (1.61–1.64 kB per cell;
  1.65 kB on Aire), 224 GB on the CPU runs (1.75 kB, as on Aire).
- CPU job 948205: 20:31–20:47 on 2 Dec 2026, 16 min for all five runs (on Aire about an hour), no errors.
  GPU double job 948647: 12:28–12:31 on 3 Dec 2026, no errors (first queued as 948229 under `default`;
  resubmitted under `earfw_project`, whose fair share is much higher).
- **2 H200s on one node (double): 1.03e9, 1.93 times one card** (each card at 97% of its speed alone).
  100 steps in 12.4 s (march 110 took 24.59 s, march 10 took 12.22 s); the fixed cost per `march` halves
  too (about 11 s). On Aire 2 L40S on 2 nodes, over TCP, gave only 1.14 times one card
  ([Table 12](#table-12)): inside one node the edge-plane swaps cost almost nothing. Main memory 210 GB,
  as on one card. Job 955537, 19:44–19:46 on 3 Dec 2026, `calder-h200-01`, no errors.
- **2 H200s on one node (single): 1.65e9, 1.95 times one card** (98% each). 100 steps in 7.8 s (march 110 took
  19.11 s, march 10 took 11.36 s); fixed cost per `march` about 11 s. Single is 1.6 times double on 2 cards, as on
  one. Main memory 207 GB. Job 958888 (`mg_gpu_single_q7/mgpu2_sodlast.sbatch`), 21:57–21:58 on 3 Dec 2026,
  `calder-h200-01`, no errors.

## Appendix A. Inputs, builds and scripts of each case

Every case reported above, with its input file(s), how its program was built, and the exact Slurm
script it was run with, copied from `glob/` on 2 Dec 2026. The flags were the same in every build
of a folder; only the mg_g source changed between builds (see "Programs").

### A1. CPU, one MPI job, MAXQ 12

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9624248. Script `speed_tests/aire/setup/mg_cpu_double/aire_cpu_scaling.sbatch`.

**Results:** [Table 9 (2.1)](#21-cpu-one-job-over-more-cores-double-precision) (MAXQ 12 columns); [Table 13 (2.5)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell) (plain Sod column, CPU rows); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`speed_tests/aire/setup/mg_cpu_double/sod3c.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 400^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 400 0.0 2.0 SYMMETRIC-FREE
      Y 400 0.0 2.0 SYMMETRIC-FREE
      Z 400 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double/bin/mg_g`** (MAXQ 12, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision -> speed_tests/aire/setup/mg_cpu_double/bin/mg_g
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
ls -l $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_scaling       # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # allow up to 168 MPI processes on it
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory
#SBATCH --time=02:00:00             # time limit
#SBATCH --output=../../output/mg_cpu_double/scaling_%j.log     # log file; %j is replaced by the job number

# CPU scaling test: 3D Sod on uniform 100^3, 200^3 and 400^3 grids (amr.pdf speed slide).
# Run from glob/speed_tests/aire/setup/mg_cpu_double:  sbatch aire_cpu_scaling.sbatch

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the mg_g binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the three Sod input files: 100^3, 200^3 (from mg_g/test_glob) and 400^3 (from this folder)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat "$SLURM_SUBMIT_DIR"/sod3c.dat .

# record which node the job ran on and its CPU
hostname > machine.txt
lscpu >> machine.txt

# mg_g splits the grid into slabs of Z planes, one slab per process,
# so np is capped to keep at least ~3 planes per process.
# Each run: 3 settling steps, then 20 timed steps.
#
# "--mca pml ob1 --mca btl self,sm" makes Open MPI pass messages through shared memory on this node.
# Without it Open MPI uses the Omni-Path network library, which crashed with 2 or more processes
# in a test on the login node (24 Nov).

# 100^3 (100 planes): np up to 32
for np in 1 2 4 8 16 32
do
  # say in the log what is running
  echo "100^3 np $np"
  # write the commands mg_g reads: load the case, no repartitioning, march 3, march 20, quit
  printf '$read sod3\nnorepart\nmarch 3\nmarch 20\nq\n' > s100.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s100.in > s100_np$np.out
done

# 200^3 (200 planes): np up to 64
for np in 1 2 4 8 16 32 64
do
  # say in the log what is running
  echo "200^3 np $np"
  # write the commands mg_g reads (as above, for sod3b)
  printf '$read sod3b\nnorepart\nmarch 3\nmarch 20\nq\n' > s200.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s200.in > s200_np$np.out
done

# 400^3 (400 planes): the high core counts (168 gives ~2.4 planes each)
for np in 32 64 128 168
do
  # say in the log what is running
  echo "400^3 np $np"
  # write the commands mg_g reads (as above, for sod3c)
  printf '$read sod3c\nnorepart\nmarch 3\nmarch 20\nq\n' > s400.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s400.in > s400_np$np.out
done

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for f in s*_np*.out
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)"
done > speeds.txt
cat speeds.txt
```

### A2. CPU, one MPI job, MAXQ 7

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9624288. Script `speed_tests/aire/setup/mg_cpu_double_q7/aire_cpu_scaling.sbatch`.

**Results:** [Table 9 (2.1)](#21-cpu-one-job-over-more-cores-double-precision) (MAXQ 7 columns); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`speed_tests/aire/setup/mg_cpu_double/sod3c.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 400^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 400 0.0 2.0 SYMMETRIC-FREE
      Y 400 0.0 2.0 SYMMETRIC-FREE
      Z 400 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g`** (MAXQ 7, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision, with MAXQ 7 -> speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_cpu_double_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $HERE/bin/mg_g

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_scaling       # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # allow up to 168 MPI processes on it
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory
#SBATCH --time=02:00:00             # time limit
#SBATCH --output=../../output/mg_cpu_double_q7/scaling_%j.log     # log file; %j is replaced by the job number

# CPU scaling test: 3D Sod on uniform 100^3, 200^3 and 400^3 grids (amr.pdf speed slide).
# Run from glob/speed_tests/aire/setup/mg_cpu_double_q7:  sbatch aire_cpu_scaling.sbatch

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the mg_g binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the three Sod input files: 100^3, 200^3 (from mg_g/test_glob) and 400^3 (from this folder)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat "$SLURM_SUBMIT_DIR"/sod3c.dat .

# record which node the job ran on and its CPU
hostname > machine.txt
lscpu >> machine.txt

# mg_g splits the grid into slabs of Z planes, one slab per process,
# so np is capped to keep at least ~3 planes per process.
# Each run: 3 settling steps, then 20 timed steps.
#
# "--mca pml ob1 --mca btl self,sm" makes Open MPI pass messages through shared memory on this node.
# Without it Open MPI uses the Omni-Path network library, which crashed with 2 or more processes
# in a test on the login node (24 Nov).

# 100^3 (100 planes): np up to 32
for np in 1 2 4 8 16 32
do
  # say in the log what is running
  echo "100^3 np $np"
  # write the commands mg_g reads: load the case, no repartitioning, march 3, march 20, quit
  printf '$read sod3\nnorepart\nmarch 3\nmarch 20\nq\n' > s100.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s100.in > s100_np$np.out
done

# 200^3 (200 planes): np up to 64
for np in 1 2 4 8 16 32 64
do
  # say in the log what is running
  echo "200^3 np $np"
  # write the commands mg_g reads (as above, for sod3b)
  printf '$read sod3b\nnorepart\nmarch 3\nmarch 20\nq\n' > s200.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s200.in > s200_np$np.out
done

# 400^3 (400 planes): the high core counts (168 gives ~2.4 planes each)
for np in 32 64 128 168
do
  # say in the log what is running
  echo "400^3 np $np"
  # write the commands mg_g reads (as above, for sod3c)
  printf '$read sod3c\nnorepart\nmarch 3\nmarch 20\nq\n' > s400.in
  # run on np processes, each fixed to its own core
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s400.in > s400_np$np.out
done

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for f in s*_np*.out
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)"
done > speeds.txt
cat speeds.txt
```

### A3. CPU, separate 1-core jobs, MAXQ 12

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9624249. Script `speed_tests/aire/setup/mg_cpu_double/aire_independent.sbatch`.

**Results:** [Table 10 (2.2)](#22-cpu-many-separate-1-core-jobs-at-once-1003-double) (MAXQ 12 columns); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double/bin/mg_g`** (MAXQ 12, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision -> speed_tests/aire/setup/mg_cpu_double/bin/mg_g
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
ls -l $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_indep         # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # allow up to 168 processes on it
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_cpu_double/indep_%j.log       # log file; %j is replaced by the job number

# Memory bandwidth test: N separate 1-core runs of the 100^3 Sod case at the same time.
# If each run gets slower as N grows, they are sharing the memory bandwidth.
# Run from glob/speed_tests/aire/setup/mg_cpu_double:  sbatch aire_independent.sbatch

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the mg_g binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_${SLURM_JOB_ID}_ind
mkdir $RUN
cd $RUN

# copy in the 100^3 Sod input file
cp "$PATH_TO_INPUT_DATA"/sod3.dat .

# write the commands mg_g reads: load the case, march 3 (settle), march 20 (timed), quit
printf '$read sod3\nmarch 3\nmarch 20\nq\n' > s100.in

# loop over the number of jobs to run at once
for N in 1 2 4 8 16 32 64 168
do
  # say in the log what is running
  echo "$N jobs at once"

  # start N jobs in the background (&), job j fixed to core j by taskset;
  # --bind-to none stops Open MPI putting them all on core 0;
  # "--mca pml ob1 --mca btl self,sm" keeps Open MPI off the Omni-Path network library,
  # which crashed in a test (24 Nov) and has only a few slots per node for separate jobs
  for ((j = 0; j < N; j++))
  do
    mpirun --mca pml ob1 --mca btl self,sm --bind-to none -np 1 taskset -c $j $BIN < s100.in > ind${N}_$j.out &
  done

  # wait until all N jobs have finished before starting the next N
  wait
done

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for f in ind*.out
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)"
done > speeds.txt
cat speeds.txt
```

### A4. CPU, separate 1-core jobs, MAXQ 7

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9624289. Script `speed_tests/aire/setup/mg_cpu_double_q7/aire_independent.sbatch`.

**Results:** [Table 10 (2.2)](#22-cpu-many-separate-1-core-jobs-at-once-1003-double) (MAXQ 7 columns)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g`** (MAXQ 7, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision, with MAXQ 7 -> speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_cpu_double_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $HERE/bin/mg_g

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_indep         # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # allow up to 168 processes on it
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_cpu_double_q7/indep_%j.log       # log file; %j is replaced by the job number

# Memory bandwidth test: N separate 1-core runs of the 100^3 Sod case at the same time.
# If each run gets slower as N grows, they are sharing the memory bandwidth.
# Run from glob/speed_tests/aire/setup/mg_cpu_double_q7:  sbatch aire_independent.sbatch

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the mg_g binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_${SLURM_JOB_ID}_ind
mkdir $RUN
cd $RUN

# copy in the 100^3 Sod input file
cp "$PATH_TO_INPUT_DATA"/sod3.dat .

# write the commands mg_g reads: load the case, march 3 (settle), march 20 (timed), quit
printf '$read sod3\nmarch 3\nmarch 20\nq\n' > s100.in

# loop over the number of jobs to run at once
for N in 1 2 4 8 16 32 64 168
do
  # say in the log what is running
  echo "$N jobs at once"

  # start N jobs in the background (&), job j fixed to core j by taskset;
  # --bind-to none stops Open MPI putting them all on core 0;
  # "--mca pml ob1 --mca btl self,sm" keeps Open MPI off the Omni-Path network library,
  # which crashed in a test (24 Nov) and has only a few slots per node for separate jobs
  for ((j = 0; j < N; j++))
  do
    mpirun --mca pml ob1 --mca btl self,sm --bind-to none -np 1 taskset -c $j $BIN < s100.in > ind${N}_$j.out &
  done

  # wait until all N jobs have finished before starting the next N
  wait
done

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for f in ind*.out
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)"
done > speeds.txt
cat speeds.txt
```

### A5. CPU, one core, $400^3$, MAXQ 12

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole; 1 core used. A different node from A1.

Job(s) 9627465. Script `speed_tests/aire/setup/mg_cpu_double/aire_one_core_400.sbatch`.

**Results:** [Table 9 (2.1)](#21-cpu-one-job-over-more-cores-double-precision) ($400^3$ MAXQ 12, 1 process, marked *)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double/sod3c.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 400^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 400 0.0 2.0 SYMMETRIC-FREE
      Y 400 0.0 2.0 SYMMETRIC-FREE
      Z 400 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double/bin/mg_g`** (MAXQ 12, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision -> speed_tests/aire/setup/mg_cpu_double/bin/mg_g
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
ls -l $G/speed_tests/aire/setup/mg_cpu_double/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_1core400      # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process
#SBATCH --exclusive                 # no other jobs on the node, so the one core has the memory to itself
#SBATCH --mem=0                     # all of the node's memory (400^3 needs about 110 GB on one process)
#SBATCH --time=02:00:00             # time limit (expected about 25 min)
#SBATCH --output=../../output/mg_cpu_double/one_core_400_%j.log  # log file; %j is replaced by the job number

# CPU test, DOUBLE precision: 3D Sod on a uniform 400^3 grid on ONE core.
# Run from glob/speed_tests/aire/setup/mg_cpu_double:  sbatch aire_one_core_400.sbatch
# Same steps as aire_cpu_scaling.sbatch: march 3 (settle), march 20 (timed);
# the speed is the last "wall clock speed" line (cell updates per second).

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the mg_g binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 400^3 Sod input file (kept in this folder)
cp "$SLURM_SUBMIT_DIR"/sod3c.dat .

# record which node the job ran on and its CPU
hostname > machine.txt
lscpu >> machine.txt

# write the commands mg_g reads: load the case, no repartitioning, march 3, march 20, quit
printf '$read sod3c\nnorepart\nmarch 3\nmarch 20\nq\n' > s400.in

# run on one process, fixed to one core
# (shared-memory MPI settings as in aire_cpu_scaling.sbatch)
mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np 1 $BIN < s400.in > s400_np1.out

# put the speed of the timed march into speeds.txt and show it in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
echo "s400_np1.out  $(grep -a 'wall clock speed' s400_np1.out | tail -1)" > speeds.txt
cat speeds.txt
```

### A6. One GPU, double, MAXQ 12, $100^3$ and $200^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9624225. Script `speed_tests/aire/setup/mg_gpu_double/aire_gpu_speed.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (double, MAXQ 12, $100^3$ and $200^3$); [Table 13 (2.5)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell) (plain Sod column, double); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu`** (MAXQ 12, `makemg gpu`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'
# makemg runs "make gpu" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, double precision on the card -> speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers, MPI and CUDA (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "gpu" = GPU version in double, which it puts in mg_g/bin/mg_g_gpu
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpu $G/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
ls -l $G/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_d         # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=4           # a few CPU cores for the host side
#SBATCH --mem=128G                  # host memory: the host holds a copy of the whole grid
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_double/gpu_%j.log         # log file; %j is replaced by the job number

# GPU speed test, DOUBLE precision on the card: 3D Sod on a uniform 100^3 and 200^3 grid, one L40S.
# Run from glob/speed_tests/aire/setup/mg_gpu_double:  sbatch aire_gpu_speed.sbatch
#
# Each march copies the grid to the card and back, which is a fixed cost, so two marches
# are timed and subtracted (global.tex, "Timing"):
#   per step speed = 100 x cells / (time of march 110 - time of march 10)
# with cells = 1e6 for 100^3 and 8e6 for 200^3.  The times are the "that took" lines.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the two Sod input files (100^3 and 200^3)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# loop over the two grid sizes: sod3 (100^3) and sod3b (200^3)
for dat in sod3 sod3b
do
  # say in the log what is running
  echo "$dat"

  # write the commands mg_g reads: load the case, switch on the GPU,
  # march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
  printf '$read %s\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' $dat > $dat.in

  # run one process; --bind-to none lets it use the cores Slurm gave the job
  mpirun --bind-to none -np 1 $BIN < $dat.in > $dat.out
done

# collect the speed and time lines of every run into speeds.txt and show them in the log
for f in sod3.out sod3b.out
do
  # a header line with the file name
  echo "== $f"
  # the speed and elapsed time of each of the three marches (3, 10, 110 steps)
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  grep -a -E 'wall clock speed|that took' $f
done > speeds.txt
cat speeds.txt
```

### A7. One GPU, single, MAXQ 12, $100^3$ and $200^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9624226. Script `speed_tests/aire/setup/mg_gpu_single/aire_gpu_speed.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (single, MAXQ 12, $100^3$ and $200^3$); [Table 13 (2.5)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell) (plain Sod column, single); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus`** (MAXQ 12, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card -> speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
# (only the card works in single; the rest of the program is still double)
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers, MPI and CUDA (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $G/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
ls -l $G/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_s         # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=4           # a few CPU cores for the host side
#SBATCH --mem=128G                  # host memory: the host holds a copy of the whole grid
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single/gpu_%j.log         # log file; %j is replaced by the job number

# GPU speed test, SINGLE precision on the card: 3D Sod on a uniform 100^3 and 200^3 grid, one L40S.
# Run from glob/speed_tests/aire/setup/mg_gpu_single:  sbatch aire_gpu_speed.sbatch
#
# Each march copies the grid to the card and back, which is a fixed cost, so two marches
# are timed and subtracted (global.tex, "Timing"):
#   per step speed = 100 x cells / (time of march 110 - time of march 10)
# with cells = 1e6 for 100^3 and 8e6 for 200^3.  The times are the "that took" lines.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the two Sod input files (100^3 and 200^3)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# loop over the two grid sizes: sod3 (100^3) and sod3b (200^3)
for dat in sod3 sod3b
do
  # say in the log what is running
  echo "$dat"

  # write the commands mg_g reads: load the case, switch on the GPU,
  # march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
  printf '$read %s\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' $dat > $dat.in

  # run one process; --bind-to none lets it use the cores Slurm gave the job
  mpirun --bind-to none -np 1 $BIN < $dat.in > $dat.out
done

# collect the speed and time lines of every run into speeds.txt and show them in the log
for f in sod3.out sod3b.out
do
  # a header line with the file name
  echo "== $f"
  # the speed and elapsed time of each of the three marches (3, 10, 110 steps)
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  grep -a -E 'wall clock speed|that took' $f
done > speeds.txt
cat speeds.txt
```

### A8. One GPU, double, MAXQ 7, $100^3$ and $200^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9624290. Script `speed_tests/aire/setup/mg_gpu_double_q7/aire_gpu_speed.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (double, MAXQ 7); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu`** (MAXQ 7, `makemg gpu`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'
# makemg runs "make gpu" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, double precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_double_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpu" = GPU version in double, which it puts in mg_g/bin/mg_g_gpu
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpu $HERE/bin/mg_g_gpu

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpu
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_d         # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=4           # a few CPU cores for the host side
#SBATCH --mem=128G                  # host memory: the host holds a copy of the whole grid
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_double_q7/gpu_%j.log         # log file; %j is replaced by the job number

# GPU speed test, DOUBLE precision on the card: 3D Sod on a uniform 100^3 and 200^3 grid, one L40S.
# Run from glob/speed_tests/aire/setup/mg_gpu_double_q7:  sbatch aire_gpu_speed.sbatch
#
# Each march copies the grid to the card and back, which is a fixed cost, so two marches
# are timed and subtracted (global.tex, "Timing"):
#   per step speed = 100 x cells / (time of march 110 - time of march 10)
# with cells = 1e6 for 100^3 and 8e6 for 200^3.  The times are the "that took" lines.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the two Sod input files (100^3 and 200^3)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# loop over the two grid sizes: sod3 (100^3) and sod3b (200^3)
for dat in sod3 sod3b
do
  # say in the log what is running
  echo "$dat"

  # write the commands mg_g reads: load the case, switch on the GPU,
  # march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
  printf '$read %s\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' $dat > $dat.in

  # run one process; --bind-to none lets it use the cores Slurm gave the job
  mpirun --bind-to none -np 1 $BIN < $dat.in > $dat.out
done

# collect the speed and time lines of every run into speeds.txt and show them in the log
for f in sod3.out sod3b.out
do
  # a header line with the file name
  echo "== $f"
  # the speed and elapsed time of each of the three marches (3, 10, 110 steps)
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  grep -a -E 'wall clock speed|that took' $f
done > speeds.txt
cat speeds.txt
```

### A9. One GPU, single, MAXQ 7, $100^3$ and $200^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9624291. Script `speed_tests/aire/setup/mg_gpu_single_q7/aire_gpu_speed.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (single, MAXQ 7); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`mg_g/test_glob/sod3.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (100^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 100 0.0 2.0 SYMMETRIC-FREE
      Y 100 0.0 2.0 SYMMETRIC-FREE
      Z 100 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

`mg_g/test_glob/sod3b.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (22 Nov): 3D spherical Sod problem as mg_gas circlexyz.dat (200^3, one level),
! no gravity, not well balanced; MAXQ 7 (mg_glob nq = 5 + iqte + iqs)
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus`** (MAXQ 7, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_single_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $HERE/bin/mg_g_gpus

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_s         # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=4           # a few CPU cores for the host side
#SBATCH --mem=128G                  # host memory: the host holds a copy of the whole grid
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single_q7/gpu_%j.log         # log file; %j is replaced by the job number

# GPU speed test, SINGLE precision on the card: 3D Sod on a uniform 100^3 and 200^3 grid, one L40S.
# Run from glob/speed_tests/aire/setup/mg_gpu_single_q7:  sbatch aire_gpu_speed.sbatch
#
# Each march copies the grid to the card and back, which is a fixed cost, so two marches
# are timed and subtracted (global.tex, "Timing"):
#   per step speed = 100 x cells / (time of march 110 - time of march 10)
# with cells = 1e6 for 100^3 and 8e6 for 200^3.  The times are the "that took" lines.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the two Sod input files (100^3 and 200^3)
cp "$PATH_TO_INPUT_DATA"/sod3.dat "$PATH_TO_INPUT_DATA"/sod3b.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# loop over the two grid sizes: sod3 (100^3) and sod3b (200^3)
for dat in sod3 sod3b
do
  # say in the log what is running
  echo "$dat"

  # write the commands mg_g reads: load the case, switch on the GPU,
  # march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
  printf '$read %s\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' $dat > $dat.in

  # run one process; --bind-to none lets it use the cores Slurm gave the job
  mpirun --bind-to none -np 1 $BIN < $dat.in > $dat.out
done

# collect the speed and time lines of every run into speeds.txt and show them in the log
for f in sod3.out sod3b.out
do
  # a header line with the file name
  echo "== $f"
  # the speed and elapsed time of each of the three marches (3, 10, 110 steps)
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  grep -a -E 'wall clock speed|that took' $f
done > speeds.txt
cat speeds.txt
```

### A10. One GPU, double, MAXQ 12, $400^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9627466. Script `speed_tests/aire/setup/mg_gpu_double/aire_gpu_400.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (double, MAXQ 12, $400^3$); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double/sod3c.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 400^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 400 0.0 2.0 SYMMETRIC-FREE
      Y 400 0.0 2.0 SYMMETRIC-FREE
      Z 400 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu`** (MAXQ 12, `makemg gpu`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'
# makemg runs "make gpu" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, double precision on the card -> speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers, MPI and CUDA (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "gpu" = GPU version in double, which it puts in mg_g/bin/mg_g_gpu
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpu $G/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
ls -l $G/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_d400      # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=1           # one CPU core for the host side
#SBATCH --mem=200G                  # host memory: the host holds the whole 400^3 grid (about 110 GB)
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_double/gpu_400_%j.log     # log file; %j is replaced by the job number

# GPU speed test, DOUBLE precision on the card: 3D Sod on a uniform 400^3 grid, one L40S, one core.
# Run from glob/speed_tests/aire/setup/mg_gpu_double:  sbatch aire_gpu_400.sbatch
#
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 6.4e7.
# On the card 400^3 needs about 340 bytes x 6.4e7 = 22 GB, so it fits in the L40S's 45 GB.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_double/bin/mg_g_gpu"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 400^3 Sod input file (kept in the CPU folder)
cp "$SLURM_SUBMIT_DIR"/../mg_cpu_double/sod3c.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3c\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sod3c.in

# run one process, fixed to the one core Slurm gave the job
mpirun --bind-to core -np 1 $BIN < sod3c.in > sod3c.out

# collect the speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|wall clock speed|that took' sod3c.out > speeds.txt
cat speeds.txt
```

### A11. One GPU, single, MAXQ 12, $400^3$

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9627467. Script `speed_tests/aire/setup/mg_gpu_single/aire_gpu_400.sbatch`.

**Results:** [Table 11 (2.3)](#23-gpu-one-l40s-and-one-core) (single, MAXQ 12, $400^3$); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double/sod3c.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 400^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 400 0.0 2.0 SYMMETRIC-FREE
      Y 400 0.0 2.0 SYMMETRIC-FREE
      Z 400 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus`** (MAXQ 12, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 12 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card -> speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
# (only the card works in single; the rest of the program is still double)
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# stop at the first error
set -e

# the glob directory
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"

# load the compilers, MPI and CUDA (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $G/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
ls -l $G/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_gpu_s400      # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # ask for one of the node's GPUs
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process (the GPU code runs as one process)
#SBATCH --cpus-per-task=1           # one CPU core for the host side
#SBATCH --mem=200G                  # host memory: the host holds the whole 400^3 grid (about 110 GB)
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single/gpu_400_%j.log     # log file; %j is replaced by the job number

# GPU speed test, SINGLE precision on the card: 3D Sod on a uniform 400^3 grid, one L40S, one core.
# Run from glob/speed_tests/aire/setup/mg_gpu_single:  sbatch aire_gpu_400.sbatch
#
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 6.4e7.
# On the card 400^3 needs about 340 bytes x 6.4e7 = 22 GB, so it fits in the L40S's 45 GB.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 400^3 Sod input file (kept in the CPU folder)
cp "$SLURM_SUBMIT_DIR"/../mg_cpu_double/sod3c.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3c\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sod3c.in

# run one process, fixed to the one core Slurm gave the job
mpirun --bind-to core -np 1 $BIN < sod3c.in > sod3c.out

# collect the speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|wall clock speed|that took' sod3c.out > speeds.txt
cat speeds.txt
```

### A12. 6 GPUs on 2 nodes, double, MAXQ 7, $630^3$

**Machine:** Aire, two GPU nodes, all 3 NVIDIA L40S cards on each (6 cards), over TCP.

Job(s) 9637625. Script `speed_tests/aire/setup/mg_gpu_double_q7/aire_mgpu_630.sbatch`.

**Results:** [Table 12 (2.4)](#24-gpu-several-l40s-on-2-nodes-6303--25e8-cells-maxq-7-mpi-over-tcp) (6 cards, double); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_gpu_single_q7/sod3f.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 630^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 630 0.0 2.0 SYMMETRIC-FREE
      Y 630 0.0 2.0 SYMMETRIC-FREE
      Z 630 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu`** (MAXQ 7, `makemg gpu`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'
# makemg runs "make gpu" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, double precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_double_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpu" = GPU version in double, which it puts in mg_g/bin/mg_g_gpu
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpu $HERE/bin/mg_g_gpu

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpu
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_d7_630        # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --nodes=2                   # two GPU nodes
#SBATCH --ntasks-per-node=3         # one MPI process per card
#SBATCH --cpus-per-task=1           # one CPU core per process (the work is on the cards)
#SBATCH --gres=gpu:3                # all three cards on each node
#SBATCH --mem=240G                  # main memory per node: 630^3 at MAXQ 7 needs about 206 GB per node
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_double_q7/mgpu_630_%j.log    # log file; %j is replaced by the job number

# GPU speed test, DOUBLE precision on the cards, MAXQ 7: 3D Sod on a uniform 630^3 grid
# (2.5e8 cells), on 6 cards (2 nodes x 3 L40S), one process and one core per card.
# Run from glob/speed_tests/aire/setup/mg_gpu_double_q7:  sbatch aire_mgpu_630.sbatch
#
# Each process takes a slab of the Z planes (630/6 = 105 each) on its own card.
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 2.5e8.
#
# MPI: plain TCP between the nodes and shared memory inside a node (--mca pml ob1, btl self,sm,tcp).
# Open MPI's default (the Omni-Path library, PSM2) crashed in set-up on 26 Nov (jobs 9628966/74).

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_double_q7/bin/mg_g_gpu"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 630^3 Sod input file (kept in mg_gpu_single_q7)
cp "$SLURM_SUBMIT_DIR"/../mg_gpu_single_q7/sod3f.dat .

# record which nodes and cards the job ran on
echo "nodes: $SLURM_JOB_NODELIST" > machine.txt
srun --ntasks=$SLURM_NNODES --ntasks-per-node=1 bash -c 'hostname; nvidia-smi -L' >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3f\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sod3f.in

# run one process per card, each fixed to its own core
mpirun --mca pml ob1 --mca btl self,sm,tcp --bind-to core -np $SLURM_NTASKS $BIN < sod3f.in > sod3f.out 2>&1

# collect the GPU, speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|processes|wall clock speed|that took|Error' sod3f.out > speeds.txt
cat speeds.txt
```

### A13. 6 GPUs on 2 nodes, single, MAXQ 7, $630^3$

**Machine:** Aire, two GPU nodes, all 3 NVIDIA L40S cards on each (6 cards), over TCP.

Job(s) 9637624. Script `speed_tests/aire/setup/mg_gpu_single_q7/aire_mgpu_630.sbatch`.

**Results:** [Table 12 (2.4)](#24-gpu-several-l40s-on-2-nodes-6303--25e8-cells-maxq-7-mpi-over-tcp) (6 cards, single); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_gpu_single_q7/sod3f.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 630^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 630 0.0 2.0 SYMMETRIC-FREE
      Y 630 0.0 2.0 SYMMETRIC-FREE
      Z 630 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus`** (MAXQ 7, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_single_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $HERE/bin/mg_g_gpus

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_s7_630        # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --nodes=2                   # two GPU nodes
#SBATCH --ntasks-per-node=3         # one MPI process per card
#SBATCH --cpus-per-task=1           # one CPU core per process (the work is on the cards)
#SBATCH --gres=gpu:3                # all three cards on each node
#SBATCH --mem=240G                  # main memory per node: 630^3 at MAXQ 7 needs about 206 GB per node
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single_q7/mgpu_630_%j.log    # log file; %j is replaced by the job number

# GPU speed test, SINGLE precision on the cards, MAXQ 7: 3D Sod on a uniform 630^3 grid
# (2.5e8 cells), on 6 cards (2 nodes x 3 L40S), one process and one core per card.
# Run from glob/speed_tests/aire/setup/mg_gpu_single_q7:  sbatch aire_mgpu_630.sbatch
#
# Each process takes a slab of the Z planes (630/6 = 105 each) on its own card.
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 2.5e8.
#
# MPI: plain TCP between the nodes and shared memory inside a node (--mca pml ob1, btl self,sm,tcp).
# Open MPI's default (the Omni-Path library, PSM2) crashed in set-up on 26 Nov (jobs 9628966/74).

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 630^3 Sod input file (kept in mg_gpu_single_q7)
cp "$SLURM_SUBMIT_DIR"/../mg_gpu_single_q7/sod3f.dat .

# record which nodes and cards the job ran on
echo "nodes: $SLURM_JOB_NODELIST" > machine.txt
srun --ntasks=$SLURM_NNODES --ntasks-per-node=1 bash -c 'hostname; nvidia-smi -L' >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3f\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sod3f.in

# run one process per card, each fixed to its own core
mpirun --mca pml ob1 --mca btl self,sm,tcp --bind-to core -np $SLURM_NTASKS $BIN < sod3f.in > sod3f.out 2>&1

# collect the GPU, speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|processes|wall clock speed|that took|Error' sod3f.out > speeds.txt
cat speeds.txt
```

### A14. 2 GPUs on 2 nodes, single, MAXQ 7, $630^3$

**Machine:** Aire, two GPU nodes, one NVIDIA L40S on each (2 cards), over TCP.

Job(s) 9657388. Script `speed_tests/aire/setup/mg_gpu_single_q7/aire_mgpu2_630.sbatch`.

**Results:** [Table 12 (2.4)](#24-gpu-several-l40s-on-2-nodes-6303--25e8-cells-maxq-7-mpi-over-tcp) (2 cards, single); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_gpu_single_q7/sod3f.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test: 3D spherical Sod problem as sod3b.dat but 630^3, one level,
! no gravity, not well balanced
START " "
   LEVELS 1
   XYZ 3
      X 630 0.0 2.0 SYMMETRIC-FREE
      Y 630 0.0 2.0 SYMMETRIC-FREE
      Z 630 0.0 2.0 SYMMETRIC-FREE
      SCALARS 0
   CASE CIRCLE
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus`** (MAXQ 7, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_single_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $HERE/bin/mg_g_gpus

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_s7_630c2       # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --nodes=2                   # two GPU nodes
#SBATCH --ntasks-per-node=1         # one MPI process per node (one card each)
#SBATCH --cpus-per-task=1           # one CPU core per process (the work is on the cards)
#SBATCH --gres=gpu:1                # one card on each node
#SBATCH --mem=240G                  # main memory per node: 630^3 at MAXQ 7 needs about 206 GB per node
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single_q7/mgpu2_630_%j.log   # log file; %j is replaced by the job number

# GPU speed test, SINGLE precision on the cards, MAXQ 7: 3D Sod on a uniform 630^3 grid
# (2.5e8 cells), on 2 cards (2 nodes x 1 L40S), one process and one core per card.
# Run from glob/speed_tests/aire/setup/mg_gpu_single_q7:  sbatch aire_mgpu2_630.sbatch
#
# Each process takes a slab of the Z planes (630/2 = 315 each) on its own card.
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 2.5e8.
#
# MPI: plain TCP between the nodes and shared memory inside a node (--mca pml ob1, btl self,sm,tcp).
# Open MPI's default (the Omni-Path library, PSM2) crashed in set-up on 26 Nov (jobs 9628966/74).

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the binary (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the 630^3 Sod input file (kept in mg_gpu_single_q7)
cp "$SLURM_SUBMIT_DIR"/../mg_gpu_single_q7/sod3f.dat .

# record which nodes and cards the job ran on
echo "nodes: $SLURM_JOB_NODELIST" > machine.txt
srun --ntasks=$SLURM_NNODES --ntasks-per-node=1 bash -c 'hostname; nvidia-smi -L' >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3f\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sod3f.in

# run one process per card, each fixed to its own core
mpirun --mca pml ob1 --mca btl self,sm,tcp --bind-to core -np $SLURM_NTASKS $BIN < sod3f.in > sod3f.out 2>&1

# collect the GPU, speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|processes|wall clock speed|that took|Error' sod3f.out > speeds.txt
cat speeds.txt
```

### A15. CPU, Sod + 50 scalars, MAXQ 64

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9659058. Script `speed_tests/aire/setup/mg_cpu_double_q64/aire_s50_200.sbatch`.

**Results:** [Table 13 (2.5)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell) (CPU rows, 50 scalars column)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double_q64/sod3s50.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (29 Nov): 3D spherical Sod (as sod3.dat), 200^3, one level,
! carrying 50 advected scalars (CASE SCALAR)
! no gravity, not well balanced; nq = 57, needs MAXQ 64
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 50 ADVECT 50
   CASE SCALAR
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double_q64/bin/mg_g`** (MAXQ 64, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 64 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision, with MAXQ 64 -> speed_tests/aire/setup/mg_cpu_double_q64/bin/mg_g
# MAXQ (in mg_g/struct.h) is how many values each cell can hold (on the GPU too: GQ = MAXQ). 64 is
# for runs with many scalars (e.g. Sod + 50 scalars needs 57); the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_cpu_double_q64

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 64 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 64/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $HERE/bin/mg_g

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_c64_s50       # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # the whole node is booked; each run below uses only some cores
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory (about 40 GB needed per run)
#SBATCH --time=02:00:00             # time limit (expected well under 1 hour in all)
#SBATCH --output=../../output/mg_cpu_double_q64/s50_200_%j.log     # log file; %j is replaced by the job number

# CPU test, DOUBLE precision, MAXQ 64: 3D Sod on a uniform 200^3 grid carrying 50 advected
# scalars (nq = 57). The whole node is booked, and mg_g is run on 8, 16, 32 and 64 cores, one
# run after another, each run using only that many cores.
# (There is no single precision CPU program: it does not compile, see the 24 Nov diary entry.)
# Run from glob/speed_tests/aire/setup/mg_cpu_double_q64:  sbatch aire_s50_200.sbatch
#
# Each run: march 3 (settle), then march 20 (timed); the speed is the last "wall clock speed" line.
# mg_g splits the grid into slabs of Z planes: 200/64 = 3.1 planes per process at most.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the MAXQ 64 mg_g (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double_q64/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the input file (200^3 Sod with 50 scalars, kept in this folder)
cp "$SLURM_SUBMIT_DIR"/sod3s50.dat .

# record which node the job ran on and its CPU
hostname > machine.txt
lscpu >> machine.txt

# write the commands mg_g reads: load the case, no repartitioning, march 3, march 20, quit
printf '$read sod3s50\nnorepart\nmarch 3\nmarch 20\nq\n' > s50.in

# one run for each number of cores, one after another
# ("--mca pml ob1 --mca btl self,sm": shared-memory MPI, as in aire_cpu_scaling.sbatch;
#  --bind-to core: each process fixed to its own core)
for np in 8 16 32 64
do
  # say in the log what is running, and when
  echo "$(date '+%H:%M:%S')  200^3 + 50 scalars, np $np"
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < s50.in > s50_np$np.out 2>&1
done
echo "$(date '+%H:%M:%S')  done"

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for np in 8 16 32 64
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  f=s50_np$np.out
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)  errors: $(grep -a -c Error $f)"
done > speeds.txt
cat speeds.txt
```

### A16. One GPU, Sod + 50 scalars, MAXQ 64, single and double

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9659059. Script `speed_tests/aire/setup/mg_gpu_single_q64/aire_s50_200.sbatch`.

**Results:** [Table 13 (2.5)](#25-sod-with-50-scalars-2003-maxq-64-57-values-per-cell) (L40S rows, 50 scalars column); [Table 15 (2.7)](#27-memory); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double_q64/sod3s50.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (29 Nov): 3D spherical Sod (as sod3.dat), 200^3, one level,
! carrying 50 advected scalars (CASE SCALAR)
! no gravity, not well balanced; nq = 57, needs MAXQ 64
START " "
   LEVELS 1
   XYZ 3
      X 200 0.0 2.0 SYMMETRIC-FREE
      Y 200 0.0 2.0 SYMMETRIC-FREE
      Z 200 0.0 2.0 SYMMETRIC-FREE
      SCALARS 50 ADVECT 50
   CASE SCALAR
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single_q64/bin/mg_g_gpus`** (MAXQ 64, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 64 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card, with MAXQ 64 -> speed_tests/aire/setup/mg_gpu_single_q64/bin/mg_g_gpus
# MAXQ (in mg_g/struct.h) is how many values each cell can hold (on the GPU too: GQ = MAXQ). 64 is
# for runs with many scalars (e.g. Sod + 50 scalars needs 57); the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_single_q64

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 64 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 64/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $HERE/bin/mg_g_gpus

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpus
```

</details>

**Build: `speed_tests/aire/setup/mg_gpu_double_q64/bin/mg_g_gpu`** (MAXQ 64, `makemg gpu`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 64 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'
# makemg runs "make gpu" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, double precision on the card, with MAXQ 64 -> speed_tests/aire/setup/mg_gpu_double_q64/bin/mg_g_gpu
# MAXQ (in mg_g/struct.h) is how many values each cell can hold (on the GPU too: GQ = MAXQ). 64 is
# for runs with many scalars (e.g. Sod + 50 scalars needs 57); the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_double_q64

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 64 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 64/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpu" = GPU version in double, which it puts in mg_g/bin/mg_g_gpu
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpu'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpu $HERE/bin/mg_g_gpu

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpu
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_g64_s50       # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # one card
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process
#SBATCH --cpus-per-task=1           # one CPU core for the host side
#SBATCH --mem=80G                   # main memory: about 34 GB needed for 200^3 at MAXQ 64
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single_q64/s50_200_%j.log     # log file; %j is replaced by the job number

# GPU test, MAXQ 64: 3D Sod on a uniform 200^3 grid carrying 50 advected scalars (nq = 57),
# on one L40S and one core: first SINGLE precision on the card, then DOUBLE.
# On the card: about 11 GB (single), 18 GB (double) of 45 GB.
# Run from glob/speed_tests/aire/setup/mg_gpu_single_q64:  sbatch aire_s50_200.sbatch
#
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 8e6.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# the two MAXQ 64 GPU programs (made by aire_build.sh in each folder)
G="$PATH_TO_REPO/glob"
BIN_S=$G/speed_tests/aire/setup/mg_gpu_single_q64/bin/mg_g_gpus
BIN_D=$G/speed_tests/aire/setup/mg_gpu_double_q64/bin/mg_g_gpu

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the input file (200^3 Sod with 50 scalars, kept in mg_cpu_double_q64)
cp $G/speed_tests/aire/setup/mg_cpu_double_q64/sod3s50.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sod3s50\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > s50.in

# single precision on the card first, then double; one process, fixed to the job's core
echo "$(date '+%H:%M:%S')  single"
mpirun --bind-to core -np 1 $BIN_S < s50.in > s50_single.out 2>&1
echo "$(date '+%H:%M:%S')  double"
mpirun --bind-to core -np 1 $BIN_D < s50.in > s50_double.out 2>&1
echo "$(date '+%H:%M:%S')  done"

# collect the GPU, speed and time lines of both runs into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
for f in s50_single.out s50_double.out
do
  echo "== $f"
  grep -a -E 'GPU on|nq|wall clock speed|that took|Error' $f
done > speeds.txt
cat speeds.txt
```

### A17. CPU, planar Sod, MAXQ 7

**Machine:** Aire, one CPU node (2 × AMD EPYC 9634, 168 cores), booked whole.

Job(s) 9674624. Script `speed_tests/aire/setup/mg_cpu_double_q7/aire_sodlast.sbatch`.

**Results:** [Table 14 (2.6)](#26-planar-sod-400--400--800-128e8-cells-maxq-7) (CPU rows); [Table 15 (2.7)](#27-memory); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double_q7/sodlast.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (30 Nov): planar Sod, interface at z = 50, waves along z;
! z is listed last, so the processes get slabs of x-y planes and the
! waves cross them. 400 x 400 x 800 cells of 0.125
START " "
   LEVELS 1
   XYZ 3
      X 400 -25.0 25.0 FREE
      Y 400 -25.0 25.0 FREE
      Z 800 0.0 100.0 FREE
      SCALARS 0
   CASE SODLAST
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g`** (MAXQ 7, `makemg mpi`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'
# makemg runs "make mpi" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
g++ -x c++ -O3 --no-warnings -DDOUBLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the CPU, double precision, with MAXQ 7 -> speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; takes about a minute)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_cpu_double_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "mpi" = CPU version, which it puts in mg_g/bin/mg_g
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg mpi'

# copy the program into this folder
cp $G/mg_g/bin/mg_g $HERE/bin/mg_g

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_sodlast       # name shown in squeue
#SBATCH --partition=nodes           # the standard CPU nodes (168 cores each)
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks-per-node=168       # the whole node is booked; each run below uses only some cores
#SBATCH --exclusive                 # no other jobs on the node, so timings are clean
#SBATCH --mem=0                     # all of the node's memory (about 210-340 GB needed)
#SBATCH --time=06:00:00             # time limit (expected about 1 hour in all)
#SBATCH --output=../../output/mg_cpu_double_q7/sodlast_%j.log     # log file; %j is replaced by the job number

# CPU scaling test, DOUBLE precision, MAXQ 7: planar Sod (CASE SODLAST) on 400 x 400 x 800 cells
# (x, y from -25 to 25, z from 0 to 100, cells of 0.125). The interface is at z = 50, so the waves
# travel along z. z is listed last, so the processes get slabs of x-y planes and the waves cross
# them. The whole node is booked, and mg_g is run on 8, 16, 32, 64 and 128 cores, one run after
# another, each using only that many cores (128 cores: 6.25 z planes each).
# (There is no single precision CPU program: it does not compile, see the 24 Nov diary entry.)
# Run from glob/speed_tests/aire/setup/mg_cpu_double_q7:  sbatch aire_sodlast.sbatch
#
# Each run: march 3 (settle), then march 20 (timed); the speed is the last "wall clock speed" line.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load the MPI that mg_g was built with
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# full path of the MAXQ 7 mg_g (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_cpu_double_q7/bin/mg_g"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the input file (kept in this folder)
cp "$SLURM_SUBMIT_DIR"/sodlast.dat .

# record which node the job ran on and its CPU
hostname > machine.txt
lscpu >> machine.txt

# write the commands mg_g reads: load the case, no repartitioning, march 3, march 20, quit
printf '$read sodlast\nnorepart\nmarch 3\nmarch 20\nq\n' > sodlast.in

# one run for each number of cores, one after another
# ("--mca pml ob1 --mca btl self,sm": shared-memory MPI, as in aire_cpu_scaling.sbatch;
#  --bind-to core: each process fixed to its own core)
for np in 8 16 32 64 128
do
  # say in the log what is running, and when
  echo "$(date '+%H:%M:%S')  planar Sod 400 x 400 x 800, np $np"
  mpirun --mca pml ob1 --mca btl self,sm --bind-to core -np $np $BIN < sodlast.in > sodlast_np$np.out 2>&1
done
echo "$(date '+%H:%M:%S')  done"

# collect the results into speeds.txt and show them in the log:
# the last "wall clock speed" in each file is the timed march (cell updates per second)
for np in 8 16 32 64 128
do
  # (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
  f=sodlast_np$np.out
  echo "$f  $(grep -a 'wall clock speed' $f | tail -1)  errors: $(grep -a -c Error $f)"
done > speeds.txt
cat speeds.txt
```

### A18. One GPU, planar Sod, single, MAXQ 7

**Machine:** Aire, one GPU node, one of its 3 NVIDIA L40S cards.

Job(s) 9674625. Script `speed_tests/aire/setup/mg_gpu_single_q7/aire_sodlast.sbatch`.

**Results:** [Table 14 (2.6)](#26-planar-sod-400--400--800-128e8-cells-maxq-7) (L40S row); [Table 15 (2.7)](#27-memory); [Table 16 (2.8)](#28-cpu-node-vs-gpu-and-aire-vs-the-slide)

**Input file(s)**

`speed_tests/aire/setup/mg_cpu_double_q7/sodlast.dat`:

```
rtol 0.01
derefcrit 0
refcrit -1
diffbad 10
nomks
gamma 1.4
! speed test (30 Nov): planar Sod, interface at z = 50, waves along z;
! z is listed last, so the processes get slabs of x-y planes and the
! waves cross them. 400 x 400 x 800 cells of 0.125
START " "
   LEVELS 1
   XYZ 3
      X 400 -25.0 25.0 FREE
      Y 400 -25.0 25.0 FREE
      Z 800 0.0 100.0 FREE
      SCALARS 0
   CASE SODLAST
END
god
nowellbal
cn 0.3		! 3D: summed Courant 0.9
users
```

**Build: `speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus`** (MAXQ 7, `makemg gpus`)

Modules and environment variables (set by `module load` and `source _cshrc` before `makemg`):

```tcsh
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2        # also loads gcc/13.2.0 and cuda/12.6.2
if ($?PATH_TO_REPO) then
    setenv mg "$PATH_TO_REPO/glob"
else
    echo "_cshrc: source calcs/env.sh first" > /dev/stderr
endif
setenv mg_g_data  $mg/mg_g/data
setenv smp $mg/lib/smp
setenv X11_libs "-L$mg/lib/syslibs -lX11"
setenv PRECISION -DDOUBLE
setenv C_comp gcc
setenv CPP_comp g++
setenv F77_comp gfortran
setenv mpi_CC mpic++
setenv Lib_opts  "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv Comp_opts "-O3 -w -Wno-write-strings $PRECISION -I$mg/lib"
setenv system "-L$mg/lib/syslibs -lreadline -lncurses -lpthread"
setenv MUVI_FONT_TABLE $mg/lib/muvi.fonts
```

Libraries: `$mg/lib/dparcmpi.a` (parc, MPI), `$mg/lib/dmuvi.a` (MUVI 2.20), X11, readline, ncurses,
pthread, CUDA runtime (libcudart, CUDA 12.6), and Open MPI 5.0.6 (added by `mpic++`).

Compile and link commands (from the build log; MAXQ 7 is set in `mg_g/struct.h` by `aire_build.sh`, not by a flag):

```bash
# cd /mnt/scratch/phymku/github_repositories/calcs/glob; tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'
# makemg runs "make gpus" in /mnt/scratch/phymku/github_repositories/calcs/glob/src, which runs the commands below

# each source file is compiled as:  <compiler> -c <file>.c -O3 --no-warnings -DDOUBLE -I/mnt/scratch/phymku/github_repositories/calcs/glob/lib
#   g++   : main start march mg mug grid utils plot readxq mvcmd modelrw help iop usr mf photo
#   mpic++: para
#   gcc   : kpp roe remap ionosphere_Rates ionosphere_Integrator ionosphere_Function ionosphere_Initialize
#           ionosphere_Jacobian ionosphere_LinearAlgebra ionosphere_Hessian ionosphere_Stoichiom ionosphere_Util
#           ionosphere_Monitor ionosphere_JacobianSP ionosphere_HessianSP ionosphere_StoichiomSP

# the GPU code:
/opt/apps/pkg/compilers/cuda/12.6.2/bin/nvcc -x cu -O3 -arch=sm_89 --extended-lambda -fmad=false -w -DDOUBLE -DGPUSINGLE -c gpu.cu -o linux/gpu.o

# link:
mpic++ -Ikpp_obj -o linux/mg linux/*.o \
  /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dparcmpi.a /mnt/scratch/phymku/github_repositories/calcs/glob/lib/dmuvi.a \
  -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lX11 -L/mnt/scratch/phymku/github_repositories/calcs/glob/lib/syslibs -lreadline -lncurses -lpthread -L/opt/apps/pkg/compilers/cuda/12.6.2/lib64 -lcudart
```

<details><summary>aire_build.sh</summary>

```bash
#!/bin/bash
# Build mg_g for the GPU, single precision on the card, with MAXQ 7 -> speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus
# MAXQ (in mg_g/struct.h) is how many values each cell can hold. 7 is the smallest that works
# for 3D gas (5 variables + 2 extras) and is what Sam used for the speed slide; the normal tree has 12.
# Run:  bash aire_build.sh   (on the login node; no GPU needed to build)

# the glob directory and this folder
# machine-correct paths (PATH_TO_REPO = the calcs directory, five levels up from speed_tests/aire/setup/<build>)
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/../../../../../env.sh"
G="$PATH_TO_REPO/glob"
HERE=$G/speed_tests/aire/setup/mg_gpu_single_q7

# load the compilers and MPI (the same module is used to run)
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2

# keep a copy of struct.h, then set MAXQ to 7 for this build only
cp $G/mg_g/struct.h $HERE/struct.h.saved
sed -i 's/#define MAXQ 12/#define MAXQ 7/' $G/mg_g/struct.h
grep 'define MAXQ' $G/mg_g/struct.h

# remove old compiled pieces: make does not notice that struct.h changed, so everything must be recompiled
rm -f $G/src/linux/*.o

# build with Sam's makemg; "gpus" = GPU version in single, which it puts in mg_g/bin/mg_g_gpus
cd $G
tcsh -c 'source _cshrc; cd mg_g; ./makemg gpus'

# copy the program into this folder
cp $G/mg_g/bin/mg_g_gpus $HERE/bin/mg_g_gpus

# put struct.h back (MAXQ 12) and remove the MAXQ 7 compiled pieces, so later builds start clean
cp $HERE/struct.h.saved $G/mg_g/struct.h
rm $HERE/struct.h.saved
rm -f $G/src/linux/*.o
grep 'define MAXQ' $G/mg_g/struct.h

ls -l $HERE/bin/mg_g_gpus
```

</details>

**Run-time environment:** the modules loaded at the top of the script below, and the Open MPI
settings on its `mpirun` line(s). Slurm sets `SLURM_SUBMIT_DIR`, `SLURM_JOB_ID`, `SLURM_NTASKS`,
`SLURM_NNODES` and `SLURM_JOB_NODELIST`.

**Submission script** (submitted with `sbatch` from the script's folder)

```bash
#!/bin/bash
# --- Slurm settings (lines starting #SBATCH are read by sbatch, not by bash) ---
#SBATCH --job-name=mg_sodlast_g     # name shown in squeue
#SBATCH --partition=gpu             # the GPU nodes (3 x NVIDIA L40S each)
#SBATCH --gres=gpu:1                # one card
#SBATCH --nodes=1                   # one node
#SBATCH --ntasks=1                  # one MPI process
#SBATCH --cpus-per-task=1           # one CPU core for the host side
#SBATCH --mem=240G                  # main memory: about 211 GB needed (1.28e8 cells at MAXQ 7)
#SBATCH --time=01:00:00             # time limit
#SBATCH --output=../../output/mg_gpu_single_q7/sodlast_%j.log     # log file; %j is replaced by the job number

# GPU test, SINGLE precision on the card, MAXQ 7: planar Sod (CASE SODLAST) on 400 x 400 x 800
# cells (x, y from -25 to 25, z from 0 to 100), interface at z = 50, on one L40S and one core.
# Same problem as speed_tests/aire/setup/mg_cpu_double_q7/aire_sodlast.sbatch (the CPU scaling runs).
# On the card about 22 GB of 45 GB.
# Run from glob/speed_tests/aire/setup/mg_gpu_single_q7:  sbatch aire_sodlast.sbatch
#
# Timing as in aire_gpu_speed.sbatch:
#   per step speed = 100 x cells / (time of march 110 - time of march 10), cells = 1.28e8.

# machine-correct paths (Slurm runs a spooled copy of this script, so go from the
# submit folder glob/speed_tests/aire/setup/<build>: five levels up is the calcs directory)
source "$SLURM_SUBMIT_DIR/../../../../../env.sh"

# start from a clean set of modules, then load MPI and CUDA
module purge
module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2
module load cuda/12.6.2

# full path of the MAXQ 7 single precision GPU program (made by aire_build.sh)
BIN="$PATH_TO_REPO/glob/speed_tests/aire/setup/mg_gpu_single_q7/bin/mg_g_gpus"

# make a new directory for this job's output, named after the job number, and go into it
RUN_BASE="$PATH_TO_OUTPUT_DATA/$(basename "$SLURM_SUBMIT_DIR")"
mkdir -p "$RUN_BASE"
RUN="$RUN_BASE"/run_$SLURM_JOB_ID
mkdir $RUN
cd $RUN

# copy in the input file (kept with the CPU test)
cp "$SLURM_SUBMIT_DIR"/../mg_cpu_double_q7/sodlast.dat .

# record which node and which card the job ran on
hostname > machine.txt
nvidia-smi >> machine.txt

# write the commands mg_g reads: load the case, switch on the GPU,
# march 3 steps (settle), then 10 and 110 steps (the two timed marches), then quit
printf '$read sodlast\ngpu\nmarch 3\nmarch 10\nmarch 110\nq\n' > sodlast.in

# run one process, fixed to the job's core
mpirun --bind-to core -np 1 $BIN < sodlast.in > sodlast.out 2>&1

# collect the GPU, speed and time lines into speeds.txt and show them in the log
# (-a: treat the file as text; mg_g's output has a few non-text bytes, so plain grep skips it)
grep -a -E 'GPU on|wall clock speed|that took|Error' sodlast.out > speeds.txt
cat speeds.txt
```

### A19. Calder, planar Sod, MAXQ 7

**Machine:** calder. CPU: one CPU node, `calder-cpu077` (2 × AMD EPYC 9555, 128 cores), booked whole. One GPU (single and double): one NVIDIA H200 NVL on `calder-h200-07`. Two GPUs (double and single): two H200 NVL on one node, `calder-h200-01`.

Calder's own tree is `glob/calder/` (`source glob/calder/env.sh` first). Builds and scripts are in
`glob/calder/speed_tests/setup/<build>/` (`build.sh`, `sodlast.sbatch`, `bin/`), results in
`glob/calder/speed_tests/output/<build>/` (`run_<job>/`, `sodlast_<job>.log`). Calder's diary is
`glob/calder/doc/scaling_tests.md`.

| Build | Program | Modules | Job |
|---|---|---|---|
| `mg_cpu_double_q7` | `bin/mg_g` (`makemg mpi`) | `calder/cpu gcc/15.3.0 openmpi/5.0.10` | 948205, CPU, 8–128 cores of `calder-cpu077` |
| `mg_gpu_single_q7` | `bin/mg_g_gpus` (`makemg gpus`) | `calder/hopper gcc/15.3.0 openmpi/5.0.10 cuda/13.3.0` | 948206, one H200 on `calder-h200-07`; 958888, 2 H200s on `calder-h200-01` (`mgpu2_sodlast.sbatch`, `earfw_project`) |
| `mg_gpu_double_q7` | `bin/mg_g_gpu` (`makemg gpu`) | as GPU single | 948647, one H200 on `calder-h200-07` (`earfw_project`); 955537, 2 H200s on `calder-h200-01` (`mgpu2_sodlast.sbatch`, `earfw_project`) |

Differences from Aire's builds (in `glob/calder/_cshrc` and `glob/calder/src/Makefile`):

- **gcc 15.3.0** (Aire: 13.2.0). It makes implicit `int` and undeclared functions errors, and defaults to C23,
  where `int (*f)()` means "no arguments": the C code is compiled with `-std=gnu17 -fpermissive`
  (`lib/` through `Lib_opts`, the C files in `src/` through `COPTS`), as gcc 13 compiled it.
- **CUDA 13.3.0, `nvcc -arch=sm_90`** for the H200 (Aire: CUDA 12.6.2, `sm_89` for the L40S), from `$CUDA_HOME`.
- **Open MPI 5.0.10** (Aire: 5.0.6). The CPU and GPU module sets have different builds of it, so each
  `build.sh` rebuilds `lib/*.a` with its own modules first.
- The build runs `tcsh -f`: the shared home's `~/.cshrc` loads Aire modules.
- Jobs use the `default` account. The CPU job books a whole node (`--ntasks-per-node=128 --exclusive --mem=0`);
  the GPU jobs ask for `--gres=gpu:nvidia_h200:1`, one core and 240 GB.
- Commands and timing are the same as on Aire ([A17](#a17-cpu-planar-sod-maxq-7), [A18](#a18-one-gpu-planar-sod-single-maxq-7)).
