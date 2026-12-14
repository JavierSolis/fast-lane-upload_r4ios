fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios beta_dev

```sh
[bundle exec] fastlane ios beta_dev
```

Compila r4-ios (Dev) y sube a TestFlight, grupo Dev Interno

### ios beta_pro

```sh
[bundle exec] fastlane ios beta_pro
```

Compila r4-ios-PRO y sube a TestFlight, grupo Qa-PRO

### ios update_snippet

```sh
[bundle exec] fastlane ios update_snippet
```

Actualiza el snippet de versión mínima — a demanda, recién después de asignar el build al grupo en App Store Connect

### ios update_snippet_both

```sh
[bundle exec] fastlane ios update_snippet_both
```

Actualiza dev y pro del snippet en una sola escritura — para cuando se suben los dos canales juntos

### ios update_gist

```sh
[bundle exec] fastlane ios update_gist
```

LEGADO: actualiza el gist de GitHub de versión mínima (la app lee el snippet de GitLab, ver update_snippet)

### ios update_gist_both

```sh
[bundle exec] fastlane ios update_gist_both
```

LEGADO: actualiza dev y pro del gist de GitHub en una sola escritura (ver update_snippet_both)

### ios wait_build

```sh
[bundle exec] fastlane ios wait_build
```

Espera a que Apple procese un build ya subido, con reintentos ante cortes de red — para cuando beta_dev/beta_pro corrió con wait:false

### ios assign_build

```sh
[bundle exec] fastlane ios assign_build
```

Asigna un build ya procesado al grupo de TestFlight de su canal — a demanda; si el alta se hace a mano en App Store Connect, no se corre

### ios commit_bump

```sh
[bundle exec] fastlane ios commit_bump
```

Commitea el bump de versión/build de r4-ios en git — a demanda, después de subir Dev, PRO o ambos

### ios push_and_create_mr

```sh
[bundle exec] fastlane ios push_and_create_mr
```

Empuja jsolis-dev y pide a GitLab que cree el MR hacia dev-onp — solo crea; la fusión es manual. Param opcional: title:

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
