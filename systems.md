# Systems

The machines I may want to run mg_g / WACCM benchmarks on: Leeds' own clusters, the UK national
and regional services, and the cloud HPC instances. Collected 30 Nov 2026 from the public pages
listed under each system. Figures are as the providers state them; where their own numbers
disagree, that is noted.

**Tiers (UK usage).** Tier 1 = national services (now the AIRR systems and the UKRI National
Compute Resources, after ARCHER2 closed). Tier 2 = regional / EPSRC-funded services. Tier 3 =
a single university's own cluster.

## Summary

| System | Tier | Where | CPU per node | Cores per node | Memory per node | GPUs | Interconnect | Status |
|---|---|---|---|---|---|---|---|---|
| Aire | 3 | Leeds | 2 × AMD EPYC 9634 (Genoa-X, 84c, 2.2 GHz) | 168 | 768 GB | 3 × L40S (48 GB) on 28 nodes | 100 Gb/s Omni-Path | In service |
| Calder | 3 | Leeds | 2 × AMD EPYC 9555 (Turin, 64c, 3.2 GHz) | 128 | 768 GB | 8 × H200 (141 GB) on 7 nodes | 100 Gb/s InfiniBand | In service (used for mg_g from 2 Dec 2026) |
| Cirrus NCR | 1 | EPCC, Edinburgh | 2 × AMD EPYC 9825 (Turin, 144c, 2.2 GHz) | 288 | 768 GB / 1,536 GB | none | Slingshot 11, 2 × 200 Gb/s | In service; ARCHER2 projects moving here |
| ARCHER2 | 1 | EPCC, Edinburgh | 2 × AMD EPYC 7742 (Rome, 64c, 2.25 GHz) | 128 | 256 / 512 GB | none (small MI210 testbed) | Slingshot | **Closed 20 Nov 2026** |
| Isambard-AI | 1 (AIRR) | Bristol | 4 × NVIDIA Grace (72c Arm) | 288 | 512 GB LPDDR5X + 4 × 96 GB HBM3 | 4 × H100 (in GH200) | Slingshot 11, 4 × 200 Gb/s | In service |
| Dawn | 1 (AIRR) | Cambridge | Intel (GPU-hosted) | – | – | 1,024 Intel Max 1550; adding AMD MI355X | – | In service; expansion 2026 |
| Isambard 3 | 2 | Bristol (GW4) | 2 × NVIDIA Grace (72c Arm, 3.1 GHz) | 144 | 240 GB LPDDR5X | none | Slingshot 11, 200 Gb/s | In service |
| CSD3 | 2 | Cambridge | Intel Xeon (Cascade Lake, Ice Lake, Sapphire Rapids) | varies | ~3.5–6 GB/core | A100 (Wilkes3) | HDR InfiniBand | In service |
| Sulis | 2 | Warwick | 2 × AMD EPYC 7742 (Rome, 64c) | 128 | 512 GB | A100, L40 | HDR100 InfiniBand | UKRI access ended Mar 2026 |
| Imperial CX3/HX1 | 3 | Imperial | mainly 2 × AMD EPYC 7742 | 128 | 1 TB | 216 GPUs (facility) | – | In service |
| Stanage | 3 | Sheffield | 2 × Intel Xeon 8358 (Ice Lake, 32c) | 64 | – | 104 | – | In service |
| AWS Hpc8a | cloud | AWS | 2 × AMD EPYC 5th gen (Turin, 96c, up to 4.5 GHz) | 192 | 768 GiB | none | EFA, up to 300 Gb/s | GA Feb 2026 |
| Azure HBv5 | cloud | Azure | 4 × AMD EPYC 9V64H (Zen 4 + HBM3) | up to 368 | 432 GB HBM3 (6.7 TB/s) | none | InfiniBand (NDR) | GA |
| Google H4D | cloud | GCP | AMD EPYC Turin (2.7 GHz base, 4.1 GHz max) | 192 | up to 1,488 GB | none | Cloud RDMA, 200 Gb/s | GA Mar 2026 |
| hermann | local | Home | 1 × Intel Core i5-4570 (Haswell, 4c, 3.2 GHz) | 4 | 7.7 GiB | none (Intel HD 4600 iGPU) | 1 Gb/s Ethernet | In service (always on) |

---

## Leeds (Tier 3)

Source: [Calder unveiled, ARC Leeds](https://arc.leeds.ac.uk/knowledge-centre/calder-unveiled/).

### Aire (current)

| Component | Specification |
|---|---|
| CPU nodes | 52 standard-memory nodes, 768 GB each; 2 large-memory systems, 2.25 TB each |
| CPUs | 2 × AMD EPYC 9634 (Genoa-X), 84 cores, 2.2 GHz — 168 cores per node |
| CPU cores in total | 9,072 |
| GPU nodes | 28 nodes, each 3 × NVIDIA L40S (48 GB, PCIe) — 84 GPUs |
| GPU host CPU | AMD EPYC 9254 (Genoa-X), 24 cores, 2.9 GHz |
| Storage | 130 TB NVMe scratch; 3.6 PB Lustre scratch |
| Network | 100 Gb/s Omni-Path; 25 Gb Ethernet |

Measured details (from [mg_g.md](mg_g.md)): 772 GB usable per CPU node, 256 GB per GPU
node; 7 cores share an L3 cache (24 chiplets), 21 cores share a NUMA domain (8 per node);
Omni-Path (PSM2) crashed with Open MPI 5.0.6, so the runs used shared memory / TCP.

### Calder (in service)

| Component | Specification |
|---|---|
| CPU nodes | 98 nodes, 768 GB each |
| CPUs | 2 × AMD EPYC 9555 (Turin), 64 cores, 3.2 GHz — 128 cores per node |
| CPU cores in total | 12,228 as stated (98 × 128 = 12,544, so the page's figures don't quite agree) |
| GPU nodes | 7 nodes, each 8 × NVIDIA H200 (141 GB, PCIe) — 56 GPUs |
| GPU host CPU | 2 × AMD EPYC 9555 (Turin), 64 cores, 3.2 GHz |
| Storage | 50 TB NFS; 5.4 PB Lustre scratch |
| Network | 100 Gb/s InfiniBand; 25 Gb Ethernet |
| Timeline | Targeted operational spring 2026 |
| Supplier | MTI, with Dell hardware and support from Cambridge Research Computing |

Measured details (from [mg_g.md](mg_g.md), 2 Dec 2026): Slurm partitions `calder-cpu-turin` (95 nodes, 128
cores and about 717 GB usable each) and `calder-gpu-hopper` (7 nodes, 8 × H200 NVL with 143 GB each, 128
cores, about 1.4 TB). Software comes from calder's own Spack modules (`calder/cpu`, `calder/hopper`: gcc
15.3.0, Open MPI 5.0.10, CUDA 13.3.0, nvhpc 26.3, Intel oneAPI 2026). The compute nodes mount only
`/users`, `/scratch-calder` and `/flash-calder`, not Aire's scratch (the login nodes see it as `/scratch-aire`).

Not on the page: operating system, scheduler, partitions, exact start date.

**Increases over ARC3 + ARC4**, as the page states them (baseline not given): CPU cores 179%,
CPU TFLOPS (single) 473%, GPU TFLOPS (single) 2775%, scratch capacity 455%, network bandwidth
179%, total TFLOPS (single) 1647%.

---

## Cirrus NCR (EPCC) — where ARCHER2 work goes

Sources: [Cirrus hardware docs](https://docs.cirrus.ac.uk/user-guide/hardware/),
[Expanded Cirrus available (4 Aug 2026)](https://www.cirrus.ac.uk/about/news/2026-08-04-ncr-available/),
[ARCHER2 → Cirrus migration](https://docs.cirrus.ac.uk/archer2-migration-2026/),
[ARCHER2 end of service](https://docs.archer2.ac.uk/end-of-service-2026/).

| Component | Specification |
|---|---|
| Platform | HPE Cray EX4000, liquid-cooled |
| Compute nodes | 640: 576 standard-memory (768 GB DDR5) and 64 high-memory (1,536 GB DDR5) |
| CPUs | 2 × AMD EPYC 9825 (Zen 5 "Turin"), 144 cores, 2.2 GHz base, 3.7 GHz boost |
| Cores per node | 288 (576 threads with SMT; SMT not normally used) |
| CPU cores in total | 184,320 |
| Memory per core | ~2.66 GB (standard), ~5.33 GB (high-memory) |
| Cache | 80 kB L1 and 1 MB L2 per core; 32 MB L3 per CCD (12 cores per CCD, 12 CCDs per socket) |
| NUMA | NPS4: 8 NUMA regions per node, 36 cores each |
| Vector | AVX-512, two 512-bit FMA units per core |
| Interconnect | HPE Slingshot 11, 2 × 200 Gb/s injection per node; dragonfly, 128 nodes per group |
| Storage | Home: 1 PB Ceph (login nodes only, not backed up). Work: 1 PB HPE ClusterStor E1000 Lustre |
| GPUs | none |
| Scheduler | Slurm; HPE Cray Programming Environment |

History and status:

- New EX4000 hardware started full service on 8 Dec 2025 (256 nodes, 73,728 cores), replacing
  the old SGI Cirrus.
- Named one of the first UKRI National Compute Resources (Mar 2026); 384 nodes added, live by
  4 Aug 2026 — now the largest CPU NCR.
- **ARCHER2 closed at 17:00 on 20 Nov 2026.** ARCHER2 projects that UKRI assigned to Cirrus keep
  the same project code in SAFE; migration started 16 Sep 2026. Data must be moved by the user
  (Globus, or via NSCDS/EPCCFS, kept to at least 31 Mar 2027). ARCHER2 RDFaaS data is kept
  until 31 Mar 2027.
- Versus ARCHER2: 640 nodes instead of 5,860, 288 cores per node instead of 128, no GPU nodes.

### ARCHER2 (for reference — closed)

HPE Cray EX, 5,860 nodes, 2 × AMD EPYC 7742 (Rome, 64 cores, 2.25 GHz) per node, 748,544 cores,
1.57 PB total memory, Slingshot, 14.5 PB Lustre work storage; 4-node AMD MI210 GPU testbed.
Sources: [EPCC ARCHER2](https://www.epcc.ed.ac.uk/node/13),
[EPSRC service spec, autumn 2025](https://www.ukri.org/wp-content/uploads/2025/09/EPSRC-150925-A2HPC2025-2-ServiceSpecification-V4.pdf).

---

## UK Tier 1 — top 3

With ARCHER2 gone, the national systems are the AI Research Resource (Isambard-AI, Dawn) and the
UKRI National Compute Resources (Cirrus is the only one fully running; UCL's Charger, 37,000+ CPU
cores, and Birmingham's GPU Baskerville NCR, full service April 2027, are still coming). A £750M
next national supercomputer is being built at EPCC.

### 1. Isambard-AI (Bristol, AIRR)

| Component | Specification |
|---|---|
| Platform | HPE Cray EX (12 × EX4000 cabinets + 1 × EX2500 for phase 1) |
| Nodes | 1,362 (42 phase 1 + 1,320 phase 2) |
| Per node | 4 × NVIDIA GH200 Grace Hopper: 4 × Grace (72-core Arm Neoverse V2) = 288 cores, 4 × H100 (96 GB HBM3); 512 GB LPDDR5X + 384 GB HBM3 |
| Superchips in total | 5,448 |
| Interconnect | Slingshot 11, 4 × 200 Gb/s per node |
| Storage | ~20 PiB all-flash ClusterStor E1000 Lustre + ~3.5 PiB VAST |
| Performance | ~200 PFLOP/s Linpack (stated) |
| Power cap | 660 W per GH200, shared between CPU and GPU |

Sources: [Isambard specs](https://docs.isambard.ac.uk/specs/),
[Inside Isambard-AI](https://www.bristol.ac.uk/research/centres/bristol-supercomputing/articles/2026/inside-isambard-ai.html).

### 2. Cirrus NCR (EPCC)

See the section above: 640 nodes, 184,320 Turin cores, CPU only.

### 3. Dawn (Cambridge, AIRR)

| Component | Specification |
|---|---|
| GPUs | 1,024 Intel Data Centre GPU Max 1550 (Dell / Intel) |
| 2026 expansion | £36M, sixfold capacity, AMD Instinct MI355X (288 GB HBM3E, 8 TB/s each), Dell + StackHPC; deployment from spring 2026 |
| Access | Free via AIRR for UK researchers and SMEs |

Sources: [AIRR supercomputers (gov.uk)](https://www.gov.uk/government/publications/ai-research-resource/airr-advanced-supercomputers-for-the-uk),
[Dawn expansion (gov.uk)](https://www.gov.uk/government/news/cambridge-supercomputer-set-to-get-6-times-more-powerful-as-government-backs-british-ai-innovation).

---

## UK Tier 2 — top 3

Tier 2 services named in the autumn 2025 UKRI Access to HPC call: Isambard 3, Baskerville, Bede,
Cirrus, CSD3, Jade, NI-HPC, Sulis. Cirrus has since become an NCR (above). Ranked here by CPU size.

### 1. Isambard 3 (Bristol, GW4)

| Component | Specification |
|---|---|
| Nodes | 384 |
| Per node | NVIDIA Grace CPU Superchip: 2 × 72-core Arm Neoverse V2 = 144 cores, 3.1 GHz; 240 GB LPDDR5X |
| Cores in total | ~55,000 |
| Interconnect | Slingshot 11, 1 × 200 Gb/s per node |
| Storage | ~2 PB ClusterStor E1000 Lustre |
| Best for | Memory-bandwidth-bound general HPC codes (Arm — mg_g would need an aarch64 build) |

Sources: [Isambard specs](https://docs.isambard.ac.uk/specs/),
[EPSRC service spec, spring 2025](https://ukri.org/wp-content/uploads/2025/04/EPSRC-020425-A2HPC2025-1-ServiceSpecification-v3.pdf).

### 2. CSD3 (Cambridge)

| Component | Specification |
|---|---|
| Cumulus (CPU) | Intel Xeon partitions: Cascade Lake ~37,000 cores (~3.5 GB/core), Ice Lake ~42,000 (~3.5 GB/core), Sapphire Rapids 12,544 (~4.5 GB/core, incl. HBM nodes), Skylake ~18,000 (mostly retired) |
| Wilkes3 (GPU) | 90 Dell XE8545 nodes, 4 × NVIDIA A100 each, 2 × HDR NICs per node |
| Interconnect | Mellanox HDR InfiniBand |
| OS / scheduler | Rocky Linux 8, Slurm |

Sources: [CSD3 HPC](https://www.csd3.cam.ac.uk/high-performance-computing),
[CSD3 docs](https://docs.hpc.cam.ac.uk/).

### 3. Sulis (Warwick, HPC Midlands+)

| Component | Specification |
|---|---|
| CPU nodes | 167 × Dell R6525, 2 × AMD EPYC 7742 (Rome, 64c, 2.25 GHz), 128 cores, 512 GB |
| GPU nodes | 30 × 3 × A100 40 GB; 18 × 3 × L40 48 GB |
| Cores in total | 28,244 (incl. GPU hosts) |
| Interconnect | Mellanox ConnectX-6 HDR100 |
| Best for | Ensemble / high-throughput work |
| Access | No further UKRI calls; exploratory access ended March 2026 |

Sources: [Sulis tech specs](https://github.com/sulis-hpc/sulis-hpc.github.io/blob/main/techspecs.markdown),
[Warwick: access to Sulis](https://warwick.ac.uk/research/rtp/sc/sulis/access).

---

## UK Tier 3 — top 3

Ranked by total CPU cores among the university clusters I checked; there is no official ranking.

| Rank | System | Cores | Notes |
|---|---|---|---|
| 1 | Imperial (CX3 + HX1) | 67,896 (711 nodes, 876 TB RAM, 216 GPUs; Mar 2025) | CX3 mostly 2 × EPYC 7742, 128 cores, 1 TB per node; HX1 is the InfiniBand "capability" cluster. [Spec](https://icl-rcs-user-guide.readthedocs.io/en/latest/hpc/cluster-specification/) |
| 2 | Sheffield Stanage | 12,896 (11,744 Intel, 1,152 AMD), 104 GPUs, 2.2 PB Lustre | Ice Lake 2 × 32-core Xeon 8358. [Spec](https://docs.hpc.shef.ac.uk/en/latest/stanage/cluster_specs.html) |
| 3 | Leeds Calder | 12,228 (stated) | See the Leeds section. Aire (9,072) is next. |

---

## Cloud HPC

The flagship CPU HPC instance of each of the three big clouds. All have SMT off and are sold per
whole node.

### AWS Hpc8a

| Component | Specification |
|---|---|
| Size | hpc8a.96xlarge (single size) |
| CPU | 5th gen AMD EPYC (Turin), 2 sockets × 96 cores = 192 physical cores, up to 4.5 GHz |
| Memory | 768 GiB (4 GiB per core) |
| Network | EFA up to 300 Gb/s (75 Gb/s ordinary network), 6th gen Nitro |
| Storage | EBS only; FSx for Lustre for scratch |
| Vs Hpc7a | Up to 40% faster, 42% more memory bandwidth, 25% better price-performance (AWS figures) |
| Regions at launch | US East (Ohio), Europe (Stockholm) |
| Cluster tools | AWS ParallelCluster, AWS PCS (Slurm) |

Sources: [Hpc8a launch blog](https://aws.amazon.com/blogs/aws/amazon-ec2-hpc8a-instances-powered-by-5th-gen-amd-epyc-processors-are-now-available),
[Hpc8a page](https://aws.amazon.com/ec2/instance-types/hpc8a/).

### Azure HBv5

| Component | Specification |
|---|---|
| Size | Standard_HB368rs_v5 (plus constrained-core sizes) |
| CPU | 4 × custom AMD EPYC 9V64H (Zen 4 with on-package HBM3), up to 368 cores, 3.5 GHz base, 4 GHz boost |
| Memory | 432 GB HBM3, 6.7 TB/s (≈8× a standard DDR5 node); 1.2–9 GB per core depending on size |
| Network | NDR InfiniBand for MPI; 180 Gb/s Ethernet |
| Local disk | 15 TB NVMe (~50 GB/s read) |
| Best for | Memory-bandwidth-bound codes (CFD, weather) — closest cloud match to mg_g's bottleneck on Aire |
| Previous gen | HBv4: 176 Genoa-X cores |

Sources: [HBv5 docs](https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/high-performance-compute/hbv5-series),
[HBv5 performance blog](https://techcommunity.microsoft.com/t5/azure-high-performance-computing/performance-and-scalability-of-azure-hbv5-series-virtual/ba-p/4467230).

### Google Cloud H4D

| Component | Specification |
|---|---|
| CPU | 5th gen AMD EPYC (Turin), 192 cores, 2.7 GHz base, 4.1 GHz max |
| Memory | up to 1,488 GB; >950 GB/s STREAM per VM |
| Peak | >12,000 GFLOP/s per VM (Google figure) |
| Network | Cloud RDMA on Titanium, 200 Gb/s |
| Cluster tools | Cluster Toolkit with Slurm, GKE, Dynamic Workload Scheduler |
| GA | March 2026 |

Sources: [H4D GA blog](https://cloud.google.com/blog/products/compute/h4d-vms-now-ga),
[Compute Engine HPC machines](https://cloud.google.com/compute/docs/hpc-optimized-machines).

---

## Local

### hermann (home machine)

Always-on desktop at home. Collected 2 Dec 2026 from `lscpu`, `free`, `lsblk`, `lspci` and DMI on the machine.

| Component | Specification |
|---|---|
| Machine | Dell OptiPlex 3020 (board 04YP6J) |
| CPU | Intel Core i5-4570 (Haswell, 4th gen), 4 cores / 4 threads (no SMT), 3.2 GHz base, 3.6 GHz turbo, 0.8 GHz min |
| Cache | 32 KiB L1d and 256 KiB L2 per core; 6 MiB shared L3 |
| NUMA | 1 node |
| Vector | AVX2 + FMA3 (no AVX-512) |
| Memory | 7.7 GiB RAM, 7.9 GiB swap (speed / DIMM layout not read: needs `sudo dmidecode -t memory`) |
| Storage | 500 GB Seagate ST500DM002 7,200 rpm SATA HDD (not an SSD); 450 GB ext root, ~2% used |
| GPU | Intel HD Graphics 4600 (integrated) |
| Network | Realtek RTL8111/8168, 1 Gb/s |
| OS | Debian 13 (trixie), kernel 6.12.118+deb13-amd64 |
| CPU governor | `schedutil` (frequency scaling and turbo on) |
| Toolchain | None installed yet (no gcc / gfortran / MPI) |

Notes for using it: fine for build checks and small single-node tests, not for timings comparable
with the clusters. Pin the governor to `performance` before timing runs, and expect anything
I/O-heavy to be limited by the spinning disk.

---

## Notes for benchmarking

- mg_g on Aire is limited by memory bandwidth per chiplet / NUMA domain (see
  [mg_g.md](mg_g.md)), so bandwidth per core matters more than core count:
  Azure HBv5 (HBM) and Cirrus / Calder / Hpc8a / H4D (Turin, DDR5) are the obvious CPU comparisons.
- GPU comparisons: Aire L40S (measured), Calder H200, Isambard-AI GH200 (Arm host), Dawn MI355X
  (AMD — the CUDA code would need porting).
- Isambard 3 and Isambard-AI are Arm (aarch64): mg_g and its libraries need rebuilding there.
