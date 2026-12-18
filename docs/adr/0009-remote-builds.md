# Build each server generation on its target

Either laptop needs to deploy a Linux generation without maintaining a Linux builder on the Mac. The deploy recipe evaluates the target and checks the deployment schema locally, then deploy-rs builds on the server and asks Curtis to authorize activation with sudo. This keeps the laptop independent of the server architecture and makes free space on the target a deployment requirement.
