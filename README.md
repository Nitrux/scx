# sched_ext Schedulers for Nitrux

[![Generic badge](https://img.shields.io/badge/Arch-x64-yellowgreen.svg)](https://shields.io/)

# Introduction

Builds the Nitrux `scx` package with sched_ext schedulers and monitoring tools from [sched-ext/scx](https://github.com/sched-ext/scx).

# Building

Set the upstream release in `UPSTREAM_VERSION` and the Nitrux kernel in `VERSION`. With the Nitrux testing APT repository configured, run:

```sh
./scripts/install-build-deps.sh
./scripts/build-deb.sh
```

Packages are written to `build/`. Set `PACKAGE_VERSION` to override the Debian package version; its upstream version must match `UPSTREAM_VERSION`.

# Licensing

Build and packaging automation uses **BSD-3-Clause** (see `LICENSE`). Upstream source and package content retain their respective licenses.

# Issues

Check the [existing bug reports](https://github.com/Nitrux/scx/issues) before opening an issue with the **🐞 Bug report** template.

©2026 Nitrux Latinoamericana S.C.
