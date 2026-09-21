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

### ios test_gist

```sh
[bundle exec] fastlane ios test_gist
```

TEMPORAL — solo para probar el fix de update_version_gist, se borra después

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

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
