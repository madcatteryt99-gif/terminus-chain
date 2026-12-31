# Notice

This repository is a derivative work. Attribution for the components it
contains:

## Terminus kernel exploit

The kernel read/write primitives (`sources/krw/`), KASLR helpers and offset
tables (`sources/kaslr/`), and the ANE HWX templates (`resources/`) derive
from **Terminus** by the Revealer-team contributors:

- Upstream: https://github.com/Revealer-team/Terminus
- License: GPL-3.0 (see LICENSE.txt)

Terminus Chain reuses that code under the same GPL-3.0 terms. Changes in this
repository are limited to the application layer (`app/`): the chain runner,
the SwiftUI UI, and the Xcode project/scheme/CI wiring. One kernel-exploit
file is modified: `sources/krw/krw_bulk.m` relaxes a compile-time assertion
that pinned the SDK's `vm_statistics64` field count to the iOS 27 SDK value
(104), so the project can build against older SDKs (e.g. the iPhoneOS 26.5
SDK used by GitHub Actions runners) while still targeting iOS 27 kernels.
The change is build-time only; runtime exploit logic is untouched. All other
exploit sources are unmodified.

## libgrabkernel2

`third_party/libgrabkernel2` is by [Alfie CG](https://github.com/alfiecg24),
vendored from
[alfiecg24/libgrabkernel2](https://github.com/alfiecg24/libgrabkernel2)
(MIT). It is used to download the exact kernelcache for a device build at
runtime. The vendored copy's license is at
`third_party/libgrabkernel2/LICENSE`.

## Dopamine (UI design + theme asset)

The app's user interface is derived from **Dopamine** by Lars Fröder
(opa334), MIT License, Copyright (c) 2023-2024 Lars Fröder (opa334):

- Upstream: https://github.com/opa334/Dopamine
- License text kept at `third_party/Dopamine/LICENSE.md`

Adapted elements: the main-screen layout (header with title and subtitle
lines, rounded action-menu card, the expandable run button that opens a
streaming log), the default theme values (action-menu colour `0x723F3F3F`,
window tint `0x994C4C4C`, blur radius 18), and the `Background_Green`
theme image, vendored at `app/Assets.xcassets/Background_Green.imageset`.
Name, version-support text, contributors and credits were changed for
Terminus Chain; the Dopamine name and logo are not used in this app.

## Application code

`app/chain_run.{h,m}`, `app/chain_app.swift`, `app/bridging_header.h`,
`app/info.plist`, the Xcode project, and the CI scripts are part of Terminus
Chain and are distributed under GPL-3.0 like the rest of this repository.