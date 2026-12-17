# Let projects select their toolchains

Some repositories lack development shells, so each machine supplies compilers and language tools through Home Manager. A project shell takes precedence on the command path. Editors and agents inherit that environment so a project can pin a different compiler without changing the fleet.
