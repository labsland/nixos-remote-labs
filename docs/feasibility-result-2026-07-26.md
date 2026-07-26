# Pre-grant feasibility result — 2026-07-26

## Outcome

The pre-submission spike passed on a native AArch64 Linux guest. It proves that
the pinned public LabDiscoveryEngine (LDE) source can be packaged with Nix and
run through a NixOS service module in a disposable VM. This is feasibility
evidence, not a completed production or grant deliverable.

## Reproducible inputs

- LDE source: `3602aec905ab62899f8dab3bfba924a496c11c2a`
- Nixpkgs: `597283ad8aa0b331c788e97c4c262d58877074ef`
  (`nixos-26.05`, pinned by `flake.lock`)
- Guest: Ubuntu 26.04, AArch64, 4 CPUs, 8 GiB RAM
- Guest kernel: Linux 7.0.0-28-generic, AArch64
- Nix: 2.35.1, multi-user installation with sandboxing
- Python: 3.12 from the pinned Nixpkgs revision

## Checks completed

Running `./scripts/run-feasibility.sh` completed successfully:

1. built the native `aarch64-linux` LDE package;
2. built the NixOS module-evaluation check;
3. passed the disposable NixOS service test;
4. passed the native flake checks; and
5. evaluated the `x86_64-linux` package derivation.

The disposable service test booted a clean NixOS VM and verified:

- the local Redis instance starts;
- the Gunicorn web service and LDE asynchronous worker both start;
- the LDE index returns a non-empty successful HTTP response;
- a generated CSS asset and a Font Awesome webfont are served successfully;
- web and worker processes run as the dedicated `labdiscoveryengine` user; and
- a non-default state directory is created with mode `0750` and the expected
  user/group ownership.

The final package output was
`/nix/store/yvnvjmbg904mrwybkfml0wn9r2mf74yl-labdiscoveryengine-0.6.0-unstable-2026-07-16`.
Its direct store-path disk use was 8.1 MiB and its full runtime closure was
371.0 MiB. The disposable service-test result was
`/nix/store/70zvdgc6ckby7x76y6rvny177xc9iwfh-vm-test-run-labdiscoveryengine-service`.

The complete service-test log was 115,309 bytes with SHA-256
`9b9bc654ce01ca528c3e67ad569967a24df7f71da22865bcdbffc4df4891032d`.
The final one-command runner log was 2,040 bytes with SHA-256
`90cc8fc48b08a2dac40184357ea780001cf04462b12ae333b057cae097f96f77`.
The raw logs are not committed because they are noisy and the test is
reproducible from the pinned source.

## Problems found and resolved

- Corrected the PyPI source name for `pymysql-sa`.
- Used modern Python packaging backends for legacy `setup.py` dependencies.
- Made the pinned npm lock work offline with its legacy peer-dependency graph.
- Built LDE's Flask-Assets bundles inside the Nix build.
- Pinned Flask-Admin 1.6.1 because current 2.x removed an API used by LDE.
- Preserved the build backend when extending `PYTHONPATH`.
- Wrapped Gunicorn with the complete runtime Python environment.
- Reduced packaged npm input files to the five sources Flask-Assets validates
  at runtime, while retaining generated assets and required webfonts.
- Made a configured custom state directory authoritative instead of relying on
  a fixed systemd `StateDirectory` name.

These are the dependency and service-boundary issues the feasibility exercise
was intended to expose.

## Evidence boundary

The result is a native AArch64 package and an AArch64 disposable NixOS VM test.
The guest had no nested KVM, so QEMU explicitly fell back to TCG. The runner
uses a command-scoped Nix feature override for this case and does not change
global guest configuration.

The `x86_64-linux` expression evaluated to derivation
`/nix/store/9a23s41h6csxi6yhb5il9vj8n7bk9s1q-labdiscoveryengine-0.6.0-unstable-2026-07-16.drv`;
it was not built on an x86-64 machine. No physical Raspberry Pi, camera,
serial, or programmer test was performed.

The spike does not provide production SQL/MongoDB profiles, secret
provisioning, backup/restore, upgrade/rollback, a Fediversity application
mapping, equipment contract, ARM gateway image, hardware-in-the-loop test,
independent reproduction, upstream submission, or production operator guide.
