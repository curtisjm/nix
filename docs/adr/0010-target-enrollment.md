# Generate machine identities on the installation target

The first boot needs working secrets and an account that can use sudo. Split formatting from installation so the operator can verify public identities at the console and commit the updated ciphertext while private keys stay on persistent target storage. Recovery mounts existing filesystems and checks those identities before installation continues.
