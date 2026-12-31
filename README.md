# Terminus Chain

Research demo app for **iOS 27.0 – 27.2.1** that chains the public [Terminus]
kernel exploit all the way to **verified kernel read/write**, then deliberately
halts at the SPTM stage: this build ships no SPTM primitive, so the chain
stops there with a real capability error instead of pretending to continue.

The kernel primitives, offset tables, and ANE HWX templates come from
Terminus (GPL-3.0); the app UI is derived from Dopamine by Lars Fröder
(MIT). See [NOTICE.md](NOTICE.md) for attribution.

## The chain

| # | Stage | What it does | Outcome in this build |
|---|-------|--------------|-----------------------|
| 1 | ENV / offsets | Reads `hw.machine` + `kern.osversion`, looks up the exact kernelcache offset row, validates the layout | Passes on supported device/build pairs |
| 2 | KRW init | Triggers the ANE HWX parser bug, resolves KASLR, brings up the socket carrier | Real exploit; passes on supported devices |
| 3 | Kernel read | Reads 4 bytes at the resolved kernel base and checks `MH_MAGIC_64` | Real read; passes |
| 4 | Kernel write | Writes a probe word to one unused 8-byte kernel scratch cell, verifies by readback, restores the original value and verifies again | Real write; passes |
| 5 | SPTM | Looks up the SPTM primitive registry for the exact machine/build | **Fails by design** — no SPTM primitive is bound in this build |
| 6 | Cleanup | `krw_deinit` restores the kernel socket-queue state it owns | Always runs after init was attempted |

A run that reaches stage 5 and halts there, with stage 6 clean, is the
expected result: **kernel R/W proven, SPTM not available**.

### Why SPTM fails here

Stage 5 consults a small registry (`kSptmRows` in `app/chain_run.m`) keyed by
exact machine/build. The table currently contains only its terminator row, so
the lookup returns "no row" and the stage fails with:

```
no SPTM primitive is bound for <machine>/<build> — the chain cannot continue
past kernel R/W until an SPTM primitive is added
```

This is honest by design. SPTM is the largest remaining piece of a full
chain for this exploit class, and no published primitive covers the devices
in this build's offset table yet. When one is bound for a device family, add
a row to `kSptmRows` and implement the apply step before enabling the stage;
nothing else in the app needs to change.

## Supported devices

Stage 1 only proceeds for machine/build pairs present in the Terminus offset
table (`sources/kaslr/offsets.c`). The exact pair list lives there; it covers
builds `24A437`, `24A446`, `24A94232`, `24A94425`, `24B119`, `24B156`, and
`24B91034` across iPhone 11 through iPhone 19 generation identifiers and a
few iPad models. Unsupported pairs fail at stage 1 with `unsupported
machine/build` before the ANE is touched.

## Building

The CI builds an unsigned IPA on a hosted macOS runner:

1. Push to `main` (or run the workflow manually).
2. Download the `TerminusChain-unsigned` artifact from the run.

Or build locally on any Mac with Xcode:

```sh
scripts/build.sh            # output in ./build/Build/Products/Release-iphoneos
```

## Installing

The artifact is **unsigned**. Re-sign it with AltStore, SideStore, or
Sideloadly and install to a device running a supported build. Enable
Developer Mode on the device. The first run downloads the exact kernelcache
for the device's build via libgrabkernel2 (network required once; the file is
cached in the app's Caches directory afterwards).

## Safety notes

- The write proof touches exactly one 8-byte cell in the kernel scratch map
  (`scratchBase + slide + 0x1000`, in the unused gap between the aux cell at
  0xc00 and the zero-redirect procedure at 0x2500). It writes a probe value,
  reads it back, restores the original value, and verifies. The public KRW
  API serializes all access, so no other machinery can hold that cell.
- `krw_deinit` must always run before the process exits: the socket carrier
  uses an app-backed receive-queue header until deinit restores the six
  kernel queue words. Closing the socket first can panic the kernel.
- Every modification is transient; a reboot restores all kernel state.
- This is research software. Run it only on devices you own, only on the
  supported builds, and expect instability.

## License

GPL-3.0 — see [LICENSE.txt](LICENSE.txt). Terminus is © the Revealer-team
contributors; libgrabkernel2 is © Alfie CG (MIT); the UI derives from
Dopamine © Lars Fröder (opa334) (MIT, notice kept at
`third_party/Dopamine/LICENSE.md`). This repository is a derivative work
and is distributed under the same GPL-3.0 terms, with the MIT notices
retained as required.

[Terminus]: https://github.com/Revealer-team/Terminus