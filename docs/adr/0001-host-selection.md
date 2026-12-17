# Let hosts select named modules

The previous inventory passed host details through separate Linux and Darwin constructors. We use flake-parts to register modules by platform and keep each host's imports explicit. This lets us discover new features automatically without enabling them on unrelated machines.
