# StrongHands Classic container

> **Deployment paused.** Do not run this image on Elias while the StrongHands main chain and compatible daemon source remain unverified.

This repository builds StrongHands Classic v0.7.3.01 from a pinned source archive and publishes it as `ghcr.io/arqop/stronghands`. The image is amd64-only and runs as UID/GID 10001 with `/home/stronghands` as its home directory.

## Why the Elias service is paused

On 2026-12-02 the Elias daemon was stopped after a live check found:

- The wallet had **0 SHND and 0 transactions** (the keypool still had 101 addresses).
- The running v0.7.3.01 daemon warned that its version was obsolete.
- Elias and Chainz returned different block hashes at shared heights 1,991,000 and 1,991,182. Elias was therefore following an unverified branch.
- CoinExplorer identifies its StrongHands network as `v0.8.0.0-g` and points to `bumbacoin/stronghands-new` on Bitbucket, but that source was not accessible. The public StrongHands GitHub source/release repository exposes v0.7.3.01, not the reported v0.8.0.0-g source.

The published `v0.7.3.01` image is built from the same old source. Publishing it did not resolve the chain divergence, so it must not be treated as an upgrade or used to resume Elias. The service and its full datadir remain on Elias, stopped and preserved, until a trusted canonical chain and compatible source are identified and their block hashes agree. The stop ended with exit code 139 after a Boost mutex lock error (`pthread_mutex_lock: Invalid argument`); Docker reported `OOMKilled=false`.

The sample Compose service is guarded by the `unverified-chain` profile. It is excluded from ordinary `docker compose up -d`. Compose can still start it if the service is explicitly targeted by name, so do not target or enable it until the chain issue is resolved. This guard is not evidence that the image follows the main chain.

## Image and configuration

The image contains the daemon and CLI only. Copy `stronghands.conf.example` to `stronghands-data/stronghands.conf`, set unique RPC credentials, then use the profile only after resolving the chain and software issue. The default Compose file publishes only P2P TCP 29001; RPC TCP 29002 remains private to the container.

The source archive and Berkeley DB 4.8 inputs are SHA-256 checked during the build. The builder uses Ubuntu 16.04 for this legacy C++ code; the runtime is Debian Bookworm. The exact source pin is `d869297d7525a5d46b3dbeece7b7a2a5dbb25b4c` from upstream tag `v07301`.

## Wallet and data

Keep the entire `stronghands-data` directory persistent. This includes `wallet.dat`, the config, and chain data. Back up the wallet before changing versions or replacing the data directory. Elias's stopped datadir is still at `/mnt/disk6/arqop/stronghands-stack/dot-stronghands`; it has not been deleted or migrated.

## License

The Docker materials in this repository are MIT licensed. Upstream StrongHands code and its license notice are included separately at `licenses/upstream-COPYING`.
