# StrongHands Classic container

This repository builds the StrongHands Classic v0.7.3.01 daemon from a pinned upstream release source archive and publishes it as `ghcr.io/arqop/stronghands`. The image is amd64-only and runs as UID/GID 10001 with `/home/stronghands` as its home directory.

The image contains the daemon and CLI only. Copy `stronghands.conf.example` to `stronghands-data/stronghands.conf`, set unique RPC credentials, then start the service with `docker compose up -d`. The default Compose file publishes only StrongHands P2P TCP 29001; RPC TCP 29002 remains private to the container.

The source archive and Berkeley DB 4.8 inputs are SHA-256 checked during the build. The builder uses Ubuntu 16.04 for this legacy C++ code; the runtime is Debian Bookworm. The exact source pin is `d869297d7525a5d46b3dbeece7b7a2a5dbb25b4c` from the `v07301` upstream release tag. No newer upstream release tag was found during packaging; the daemon may report an obsolete-version warning even while it continues syncing.

## Wallet and data

Keep the entire `stronghands-data` directory persistent. This includes `wallet.dat`, the config, and chain data. The published Compose manifest uses this directory as a bind mount. Back up the wallet before changing versions or replacing the data directory.

## License

The Docker materials in this repository are MIT licensed. Upstream StrongHands code and its license notice are included separately at `licenses/upstream-COPYING`.
