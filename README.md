# StrongHands Classic container

[![Image build](https://github.com/arqop/docker-stronghands/actions/workflows/publish.yml/badge.svg)](https://github.com/arqop/docker-stronghands/actions/workflows/publish.yml)

> **Deployment remains paused.** Do not start this image on Elias until the canonical StrongHands chain and compatible daemon source are verified.

This repository builds StrongHands Classic v0.7.3.01 from a pinned source archive and publishes `ghcr.io/arqop/stronghands`. The image is amd64-only, runs as UID/GID 10001 by default, and keeps daemon data under `/home/stronghands/.SHND`.

## Why the Elias service is paused

On 2026-12-02 the Elias daemon was stopped after the wallet was found to have 0 SHND and 0 transactions, the daemon warned that its version was obsolete, and Elias and Chainz returned different block hashes at shared heights 1,991,000 and 1,991,182. Elias was following an unverified branch. CoinExplorer identifies its StrongHands network as `v0.8.0.0-g` and points to `bumbacoin/stronghands-new` on Bitbucket, while the public GitHub source/release repository exposes v0.7.3.01, not that reported version. The stop ended with exit code 139 after a Boost mutex lock error (`pthread_mutex_lock: Invalid argument`); Docker reported `OOMKilled=false`.

The published v0.7.3.01 image uses that old source and does not resolve the chain divergence. The service and its full datadir remain stopped and preserved at `/mnt/disk6/arqop/stronghands-stack/dot-stronghands`. Network and credential configuration in this repository prepares the service for the standard stack; it does not establish that the daemon follows the canonical chain.

The Compose service is guarded by the `unverified-chain` profile and is excluded from ordinary `docker compose up -d`. Compose can still start it if targeted by name or if the profile is enabled. Do not start it until the chain and compatible software are verified.

## Configuration and networking

For a standalone deployment, copy `.env.example` to `.env`, set unique `STRONGHANDS_RPC_USER` and `STRONGHANDS_RPC_PASSWORD` values, create `stronghands-data`, and copy `stronghands.conf.example` to `stronghands-data/stronghands.conf`. Keep `.env` private. The entrypoint reads Compose secrets, replaces any existing RPC credential lines at every start, writes the config with mode 0600, then starts the daemon. Credentials may contain letters, numbers, underscores, and hyphens.

Compose publishes only P2P TCP 29001 on host IPv4 and IPv6. RPC TCP 29002 is not published. The daemon is assigned IPv4 `10.240.41.2` on its own dual-stack Docker bridge; IPv4 RPC allow rules are restricted to loopback and `10.240.41.*`. This legacy daemon has no `rpcbind` option, so the RPC port is kept off host publications and isolated on the coin-specific network. Health checks call `stronghands-cli getblockcount` and allow 30 minutes for startup/index loading.

## Wallet and data

Keep the entire data directory persistent. It contains the wallet, config, and chain data. Back up the wallet before changing versions or replacing the data directory. The default image UID/GID is 10001. Elias's existing datadir is owned by UID/GID 1000, so the Elias Compose override retains that non-root identity for its bind mount.

The builder uses Ubuntu 16.04 for the legacy C++ code and Debian Bookworm for runtime. Berkeley DB 4.8 and the pinned source archive are SHA-256 checked. The pinned commit is `d869297d7525a5d46b3dbeece7b7a2a5dbb25b4c` from upstream tag `v07301`.

## License

The Docker materials in this repository are MIT licensed. The upstream StrongHands license notice is included at `licenses/upstream-COPYING`.

## Live chain check on 2026-12-03

The newly configured container was started briefly for a peer/version comparison, then stopped cleanly. Its daemon reported `v0.7.3.01-g`, protocol 70002, five peers, and height 1,991,215 (it advanced to 1,991,235 shortly afterward). Its peers included two `v0.8.0.0g` nodes and three `v0.7.3.01g` nodes; Chainz's node API listed both versions. The connected peers were `185.243.114.122`, `207.180.192.124`, `80.208.229.117`, `194.158.65.94`, and inbound peer `185.220.69.187`.

Chainz reported height 1,992,047. At shared height 1,991,215, Elias returned hash `bc14154bc1a052ae5d0f6e70461f1f1943faa4961add0f0eb4792aec34767248`, while Chainz returned `00000000000003eceb8482634e14db9507afb3b2a07c9f15f9e24513d3a67747`. The software version is present among Chainz's peers, but the block hash confirms Elias is still on a different chain. The wallet balance remained zero and minting was disabled. The container is stopped; no datadir or wallet files were deleted.
