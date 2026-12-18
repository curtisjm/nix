# Use the system Docker daemon on Linux

Development workflows mount the system Docker socket and bind relays to bridge addresses. Use the system daemon to keep those workflows intact and bind published ports to loopback by default. Membership in the Docker group gives Curtis and processes running as Curtis effective root access.
