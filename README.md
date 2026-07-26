# NixOS Remote Labs

Reproducible NixOS and Fediversity infrastructure for independently operated
remote laboratories.

NixOS Remote Labs is an independent open-source project initiated by
[LabsLand](https://labsland.com/). It explores how institutions can deploy,
operate, recover, and move remote-laboratory services without depending on a
proprietary deployment platform.

The initial reference application is
[LabDiscoveryEngine](https://github.com/labsland/labdiscoveryengine), an
AGPL-3.0 remote-laboratory management system. The intended project scope
includes:

- reproducible LabDiscoveryEngine packaging;
- an independently useful NixOS service module;
- a Fediversity application and resource mapping;
- lifecycle tests for installation, backup, restore, upgrade, and rollback;
- an open equipment-gateway profile and bounded physical reference fixture;
  and
- documentation and independent deployment reproduction.

## Current status

This repository begins with an unfunded, pre-submission feasibility prototype.
It is not yet a production deployment profile. Production database and secret
profiles, x86-64 build evidence, lifecycle assurance, Fediversity integration,
equipment-gateway work, hardware tests, and independent reproduction remain
future work.

## Independence

The project is not an official NixOS or Fediversity project. Its outputs are
intended to be useful without a LabsLand account, deployment API, or
proprietary equipment-management software.

## Licensing

New source and test code in this repository is licensed under the MIT License.
LabDiscoveryEngine is fetched from its public upstream and retains its
AGPL-3.0 licence. See [THIRD_PARTY.md](THIRD_PARTY.md).
