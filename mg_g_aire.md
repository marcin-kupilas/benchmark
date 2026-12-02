# mg_g speed tests on Aire (CPU and GPU)

Speed of the `mg_g` code (`mg_glob`) on the Aire cluster, on its CPU nodes and its NVIDIA L40S
GPUs, measured 24–27 Nov 2026. The test is the one used for the speed slide in `amr.pdf`
(Sam's desktop: Ryzen 9 9950X CPU, RTX 5060 GPU), so the two can be compared.

Speeds are in **cell updates per second**: cells × time steps ÷ wall-clock time.

## Method

### Test problem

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

### Hardware

| | CPU node | GPU node |
|---|---|---|
| Processors | 2 × AMD EPYC 9634, 168 cores, max 3.7 GHz | 24 cores |
| Cards | – | 3 × NVIDIA L40S, 45 GB each |
| Main memory | 772 GB | 256 GB |

Inside a CPU node, 7 cores share one L3 cache (a "chiplet", 24 in all), and 21 cores (3 chiplets)
share one set of memory channels (a NUMA domain, 8 in all).

### Builds

- One source, three programs: CPU (`makemg mpi`), GPU with double-precision arithmetic on the card
  (`makemg gpu`), GPU with single precision on the card (`makemg gpus`). The CPU side is always
  double precision; there was no single-precision CPU build.
- Each was built with MAXQ 12 (the number of values a cell can hold; our default, needed for the
  gravity wave runs), with MAXQ 7 (the smallest for 3D gas, as on the slide), and with MAXQ 64 (for
  runs with many scalars, e.g. Sod + 50 scalars needs 57).
- Built for the L40S (`sm_89`) with the Aire module `openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2`.

#### Programs

MAXQ is fixed when mg_g is compiled (`#define MAXQ` in `mg_g/struct.h` sets the size of arrays in
every cell and face), so there is one program per MAXQ. The GPU code's limit on values per cell
follows it (`GQ = MAXQ` in `gpu.cu`). Each folder's `build.sh` sets MAXQ for its own build only and
puts `struct.h` back to 12. Paths are relative to the `mg_glob` directory:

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
- For another MAXQ, copy a `_q64` folder and change the number in its `build.sh`.

#### Compilers, flags and libraries

All three programs are built by Sam's `makemg` from `src/Makefile`, after `module purge` and
`module load openmpi/5.0.6/gcc-13.2.0_cuda-12.6.2`. Below, `$mg` is the `mg_glob` directory.

**Tools**

| Tool | Version |
|---|---|
| C / C++ compilers (`gcc`, `g++`) | GCC 13.2.0 |
| MPI (`mpicc`, `mpic++` wrap GCC 13.2.0) | Open MPI 5.0.6 |
| CUDA (`nvcc`, `libcudart`) | CUDA 12.6 (V12.6.77), from `/opt/apps/pkg/compilers/cuda/12.6.2` |

**Compiling mg_g**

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

### How the GPU code works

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

### How the domain is split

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

### Timing

- **CPU:** `march 3` to settle, then `march 20` timed. The speed is mg_g's "wall clock speed" for
  the timed march.
- **GPU:** `march 3`, then two timed marches of 10 and 110 steps. Taking the difference removes the
  fixed copy cost: speed per step = 100 × cells ÷ (time of `march 110` − time of `march 10`).
- **Checks:** every run of the same grid reached the same simulated time, whatever the number of
  processes, cards, MAXQ or precision.

### Tests

**Where they are.** All test scripts, inputs and results are in `glob/speed_tests/` (moved there on
30 Nov). Each folder there is named after the build its tests use. The programs stay in the build
folders (`glob/<same name>/bin/`), so `speed_tests/mg_gpu_single_q7/` holds the tests of
`glob/mg_gpu_single_q7/bin/mg_g_gpus`.

**Running a test.** `cd glob/speed_tests/<folder>` and `sbatch <script>.sbatch`. Each job makes
`run_<job number>/` in that folder, with the mg_g output, `machine.txt` (the node and its CPU or
card) and a summary `speeds.txt`. The Slurm log is `<name>_<job number>.log`.

**MPI settings on Aire.** Open MPI's default network library (Omni-Path, PSM2) crashed, both inside a
node and between nodes. Inside a node the runs use shared memory (`--mca pml ob1 --mca btl self,sm`),
and between nodes plain TCP (`--mca pml ob1 --mca btl self,sm,tcp`). Processes are bound to cores
(`--bind-to core`, filled in order), and the CPU runs use `norepart`.

**All test cases**

| Folder in `speed_tests/` | Script | Problem | How it runs | Jobs |
|---|---|---|---|---|
| `mg_cpu_double`, `mg_cpu_double_q7` | `cpu_scaling.sbatch` | spherical Sod, $100^3$, $200^3$, $400^3$ | one MPI job on 1–168 cores of one node | 9624248 (MAXQ 12), 9624288 (MAXQ 7) |
| `mg_cpu_double`, `mg_cpu_double_q7` | `independent.sbatch` | spherical Sod, $100^3$ | 1–168 separate 1-core jobs at once, job j on core j | 9624249, 9624289 |
| `mg_cpu_double` | `one_core_400.sbatch` | spherical Sod, $400^3$ | 1 core | 9627465 |
| `mg_gpu_double`, `mg_gpu_single` and their `_q7` | `gpu_speed.sbatch` | spherical Sod, $100^3$ and $200^3$ | 1 card, 4 cores | 9624225, 9624226, 9624290, 9624291 |
| `mg_gpu_double`, `mg_gpu_single` | `gpu_400.sbatch` | spherical Sod, $400^3$ | 1 card, 1 core | 9627466, 9627467 |
| `mg_gpu_double_q7`, `mg_gpu_single_q7` | `mgpu_630.sbatch` | spherical Sod, $630^3$ | 2 GPU nodes × 3 cards, 1 core per card | 9637624, 9637625 (first tries 9628966, 9628974 failed) |
| `mg_gpu_single_q7` | `mgpu2_630.sbatch` | spherical Sod, $630^3$ | 2 GPU nodes × 1 card | 9657388 |
| `mg_gpu_double_q7` | `mgpu2_630.sbatch` | spherical Sod, $630^3$, double | 2 GPU nodes × 1 card | not run (may not fit on the cards) |
| `mg_cpu_double_q64` | `s50_200.sbatch` | spherical Sod + 50 scalars, $200^3$ | 8, 16, 32, 64 cores, one run after another, on a booked whole node | 9659058 |
| `mg_gpu_single_q64` | `s50_200.sbatch` | spherical Sod + 50 scalars, $200^3$ | 1 card, 1 core; single then double | 9659059 |
| `mg_cpu_double_q7` | `sodlast.sbatch` | planar Sod, 400 × 400 × 800 | 8, 16, 32, 64, 128 cores, one run after another, on a booked whole node | 9674624 |
| `mg_gpu_single_q7` | `sodlast.sbatch` | planar Sod, 400 × 400 × 800 | 1 card, 1 core, single | 9674625 |

**Input files**

| File | Problem |
|---|---|
| `glob/mg_g/test_glob/sod3.dat`, `sod3b.dat` | spherical Sod (`CASE CIRCLE`, radius 1) on $[0,2]^3$, $100^3$ and $200^3$, symmetric at 0 and free at 2 |
| `speed_tests/mg_cpu_double/sod3c.dat` (also in `mg_cpu_double_q7/`) | the same, $400^3$ |
| `speed_tests/mg_gpu_single_q7/sod3f.dat` | the same, $630^3$ |
| `speed_tests/mg_cpu_double_q64/sod3s50.dat` | the same, $200^3$, carrying 50 advected scalars (`CASE SCALAR`, `SCALARS 50 ADVECT 50`; needs MAXQ 64) |
| `speed_tests/mg_cpu_double_q7/sodlast.dat` | planar Sod (`CASE SODLAST`): x and y from −25 to 25, z from 0 to 100, 400 × 400 × 800 cells of 0.125, interface at z = 50, outflow (`FREE`) on every face. z is listed last, so the processes get slabs of x–y planes and the waves cross them |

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

## Results

### CPU: one job over more cores (double precision)

| Processes | $100^3$ MAXQ 12 | $100^3$ MAXQ 7 | $200^3$ MAXQ 12 | $200^3$ MAXQ 7 | $400^3$ MAXQ 12 | $400^3$ MAXQ 7 |
|---|---|---|---|---|---|---|
| 1 | 1.16e6 | 1.24e6 | 1.12e6 | 1.23e6 | 0.22e6 * | |
| 2 | 1.99e6 | 2.03e6 | 1.96e6 | 2.01e6 | | |
| 4 | 2.91e6 | 3.12e6 | 2.88e6 | 2.82e6 | | |
| 8 | 3.25e6 | 3.01e6 | 3.31e6 | 3.25e6 | | |
| 16 | 4.91e6 | 4.67e6 | 5.07e6 | 4.82e6 | | |
| 32 | 7.21e6 | 6.86e6 | 7.91e6 | 7.57e6 | 8.77e6 | 8.10e6 |
| 64 | | | 12.9e6 | 12.4e6 | 15.0e6 | 13.7e6 |
| 128 | | | | | 24.0e6 | 23.3e6 |
| 168 (whole node) | | | | | **27.8e6** | **26.4e6** |

\* A separate run, on another CPU node. One core on $400^3$ is 5 times slower per cell than on $100^3$
or $200^3$; not yet understood.

- More cores help, but far from in proportion. Each doubling gives about 1.6 times the speed from 8
  to 128 processes, and the whole node gives 24 times one core.
- 4 to 8 processes gain almost nothing, because they all sit in one chiplet and share its memory
  bandwidth.
- Bigger grids scale a little better (more work per process for the same communication).
- MAXQ 7 and 12 are within about 10%, with no consistent difference.

### CPU: many separate 1-core jobs at once ($100^3$, double)

| Jobs at once | Each job, MAXQ 12 | All together, MAXQ 12 | Each job, MAXQ 7 | All together, MAXQ 7 |
|---|---|---|---|---|
| 1 | 1.16e6 | 1.2e6 | 1.24e6 | 1.2e6 |
| 2 | 1.08e6 | 2.2e6 | 1.16e6 | 2.3e6 |
| 4 | 0.80e6 | 3.2e6 | 0.80e6 | 3.2e6 |
| 8 | 0.53e6 | 4.2e6 | 0.50e6 | 4.0e6 |
| 16 | 0.38e6 | 6.1e6 | 0.36e6 | 5.7e6 |
| 32 | 0.38e6 | 12.2e6 | 0.35e6 | 11.1e6 |
| 64 | 0.34e6 | 21.9e6 | 0.31e6 | 20.1e6 |
| 168 | 0.33e6 | **55.2e6** | 0.31e6 | **51.2e6** |

- **Memory bandwidth is the limit, per group of cores.** One chiplet tops out at about 3.2e6 and one
  NUMA domain at about 6.9e6 together. A job alone in a new chiplet or domain runs at nearly full
  speed (0.94–1.17e6).
- **The whole node does 5.5e7, 48 times one job.** That's twice one MPI job on all 168 cores (2.8e7),
  which spends much of its time exchanging boundaries: each slab is only about 2.4 planes thick.
- Spreading MPI processes over chiplets (`--map-by l3cache` or `--map-by numa`) should help at low
  core counts; not tested.

### GPU: one L40S and one core

| Precision (on the card) | MAXQ | $100^3$ | $200^3$ | $400^3$ |
|---|---|---|---|---|
| double | 12 | 1.5e8 | 1.4e8 | 1.47e8 |
| double | 7 | 1.5e8 | 1.4e8 | |
| single | 12 | 3.6e8 | 2.8e8 | 3.30e8 |
| single | 7 | 4.3e8 † | 2.9e8 | |
| RTX 5060 on the slide, double / single | 7 | 5.4e7 / 1.8e8 | 5.8e7 / 1.9e8 | |

† Rests on only 0.23–0.28 s of timing, so probably noise.

- **Single is 2–2.5 times double.** The card is much faster than that at single-precision arithmetic,
  so the code is probably limited by moving data.
- **MAXQ makes no difference on the card,** because the card stores only the values in use (7 here).
- **Speed per cell hardly depends on grid size.** The copy to the card and back costs about 30 s per
  `march` at $400^3$.

### GPU: several L40S on 2 nodes ($630^3$ = 2.5e8 cells, MAXQ 7, MPI over TCP)

One process and one core per card. $630^3$ needs 2 GPU nodes for its main memory (about 206 GB per node).

| Cards | Precision (on the cards) | Time per step | Speed | Per card |
|---|---|---|---|---|
| 6 (3 per node) | single | 0.22 s | **1.13e9** | 1.89e8 |
| 6 (3 per node) | double | 0.52 s | **4.84e8** | 0.81e8 |
| 2 (1 per node) | single | 0.66 s | **3.78e8** | 1.89e8 |

- **Each card runs at 55–57% of its speed alone,** with 2 cards as with 6. So 6 cards are about 3.3–3.4
  times one card, and 2 cards 1.14 times. The likely cost is the edge-plane swaps (three a step,
  through main memory and over TCP between the nodes); not measured separately.
- The copy cost per `march` is about 22 s with 6 cards and about 110 s with 2, because it scales with
  the size of each card's slab.

### Sod with 50 scalars ($200^3$, MAXQ 64, 57 values per cell)

The $200^3$ Sod carrying 50 advected scalars (`CASE SCALAR`, `SCALARS 50 ADVECT 50`), with the MAXQ 64
programs, compared with the plain $200^3$ Sod (7 values per cell). CPU: one MPI job on 8–64 cores of
a booked whole node, double. GPU: one card and one core.

| Run | 50 scalars | Plain Sod | Slowdown |
|---|---|---|---|
| CPU, 8 cores | 0.99e6 | 3.31e6 | 3.3 |
| CPU, 16 cores | 1.55e6 | 5.07e6 | 3.3 |
| CPU, 32 cores | 2.26e6 | 7.91e6 | 3.5 |
| CPU, 64 cores | 3.48e6 | 12.9e6 | 3.7 |
| 1 L40S, single | 1.72e7 | 2.8e8 | 16 |
| 1 L40S, double | 8.4e6 | 1.4e8 | 17 |

- **The card slows down far more than the data per cell grows** (about 7.8 times). The likely reason,
  not measured: with up to 64 values per cell, each thread's working arrays no longer fit in the
  card's fastest memory (registers), and fewer threads run at once.
- **The CPU slows down much less**, because much of its work per cell does not depend on the scalars
  (the gas, the Riemann solves, walking the cell lists).
- **So with many species, the card's lead shrinks a lot:** one card in double is 2.4 times 64 cores (4.9
  times in single), against about 11 times for the plain Sod.
- Main memory: 4.6 kB per cell on the GPU node (36.5 GB at $200^3$).

### Planar Sod, 400 × 400 × 800 (1.28e8 cells, MAXQ 7)

Planar Sod (`CASE SODLAST`) on x, y from −25 to 25 and z from 0 to 100, cells of 0.125, interface at
z = 50. The processes get slabs of x–y planes, so the waves cross them. CPU: one MPI job on 8–128
cores of a booked whole node, double. GPU: one card and one core, single.

| Run | Speed | Times 8 cores |
|---|---|---|
| CPU, 8 cores | 3.21e6 | 1.00 |
| CPU, 16 cores | 5.40e6 | 1.68 |
| CPU, 32 cores | 7.91e6 | 2.47 |
| CPU, 64 cores | 16.2e6 | 5.06 |
| CPU, 128 cores | **27.7e6** | 8.64 |
| 1 L40S, single | **2.82e8** | 88 |

- **CPU:** each doubling of cores gives 1.5–2 times the speed; 128 cores are 8.6 times 8 cores. About
  the same as the spherical Sod at $400^3$ (13.7e6 and 23.3e6 on 64 and 128 cores), with twice the
  cells; the waves crossing between the slabs make no visible difference.
- **One card (single) is 10 times 128 cores (double).**
- **One card with the newest program does 2.82e8,** close to one card's 3.30e8 on the spherical $400^3$
  with the older program. So each card's lower speed in the several-card runs (1.89e8) comes mostly
  from using several cards, not from the newer code.
- The fixed cost per `march` is about 64 s here (1.28e8 cells handled by one core).

### Memory

| Run | Main memory per cell |
|---|---|
| MAXQ 12, CPU or GPU run | 1.7–1.9 kB |
| MAXQ 7, GPU run | 1.65–1.7 kB |
| MAXQ 64 + 50 scalars, GPU run | 4.6 kB |
| MAXQ 7, planar Sod 400 × 400 × 800: GPU run / CPU on up to 128 cores | 1.65 kB / 1.75 kB |
| On the card | about 340 bytes in double (Sam's figure, not measured); about half in single |

- **Main memory, not the cards, limits the problem size.** The CPU side keeps the whole grid.
- The largest grid on one GPU node (240 GB usable) is about $500^3$ (MAXQ 12) or $520^3$ (MAXQ 7).
  $630^3$ needs 2 GPU nodes, and $800^3$ needs 4–5.

### CPU node vs GPU, and Aire vs the slide

| | Precision | Aire | Slide (Ryzen 9 9950X / RTX 5060) |
|---|---|---|---|
| 1 CPU core | double | 1.1–1.2e6 | 1.8e6 |
| 16 cores, one MPI job ($100^3$) | double | 4.7e6 | 4.3e6 |
| Whole CPU node, one MPI job (168 cores, $400^3$) | double | 2.6–2.8e7 | – |
| Whole CPU node, 168 separate jobs ($100^3$) | double | 5.5e7 | – |
| One GPU | double | 1.4–1.5e8 | 5.4e7 |
| One GPU | single | 2.9–3.6e8 | 1.8–1.9e8 |
| 6 GPUs, 2 nodes ($630^3$) | double / single | 4.8e8 / 1.1e9 | – |
| 2 GPUs, 2 nodes ($630^3$) | single | 3.8e8 | – |
| One GPU, 50 scalars ($200^3$) | double / single | 8.4e6 / 1.7e7 | – |
| 128 CPU cores, planar Sod (400 × 400 × 800) | double | 2.8e7 | – |
| One GPU, planar Sod (400 × 400 × 800) | single | 2.8e8 | – |

- **One L40S in double is about 5 whole CPU nodes** running one MPI job, or about 120 single cores. In
  single precision it is about 10 CPU nodes.
- **Core for core, Aire is slower than the desktop** (3.7 vs 5.7 GHz), but a whole node is about 6 times
  the desktop. The L40S is 1.5–3 times the RTX 5060.
- **The GPU code covers uniform grids only.** For a problem that needs fine cells only in a small region,
  the CPU code with adaptive refinement can still win.
- **With many species the card's lead shrinks:** with 50 scalars ($200^3$), one card in double is only 2.4
  times 64 CPU cores (see "Sod with 50 scalars" above).
