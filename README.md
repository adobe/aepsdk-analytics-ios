# Adobe Experience Platform Analytics SDK

[![SPM](https://img.shields.io/github/v/release/adobe/aepsdk-analytics-ios?label=SPM&logo=apple&logoColor=white&color=orange)](https://github.com/adobe/aepsdk-analytics-ios/releases) 
[![CircleCI](https://img.shields.io/circleci/project/github/adobe/aepsdk-analytics-ios/main.svg?logo=circleci&label=Build)](https://circleci.com/gh/adobe/workflows/aepsdk-analytics-ios) 
[![Code Coverage](https://img.shields.io/codecov/c/github/adobe/aepsdk-analytics-ios/main.svg?logo=codecov&label=Coverage)](https://codecov.io/gh/adobe/aepsdk-analytics-ios/branch/main)

## About this project

The AEPAnalytics extension enables sending mobile application interaction data to Adobe Analytics when using the [Adobe Experience Platform SDK](https://developer.adobe.com/client-sdks).

## Requirements
- Xcode 15.3 (or newer)
- Swift 5.10 (or newer)

## Installation

### [Swift Package Manager](https://github.com/apple/swift-package-manager)

To add the AEPAnalytics Package to your application, from the Xcode menu select:

`File > Add Packages...`

> **Note** 
> The menu options may vary depending on the version of Xcode being used.

Enter the URL for the AEPAnalytics package repository: `https://github.com/adobe/aepsdk-analytics-ios.git`.

When prompted, input a specific version or a range of versions for Version rule.

Alternatively, if your project has a `Package.swift` file, you can add AEPAnalytics directly to your dependencies:

```
dependencies: [
    .package(url: "https://github.com/adobe/aepsdk-analytics-ios.git", .upToNextMajor(from: "5.0.0"))
]
```

### Project Reference

Include `AEPAnalytics.xcodeproj` in the targeted Xcode project and link all necessary libraries to your app target.

### Binaries

Run `make archive` from the root directory to generate `AEPAnalytics.xcframework` under the `build` folder. Drag and drop the `.xcframework` to your app target in Xcode.

`AEPAnalytics.xcframework` links `AEPCore`, `AEPServices` and `AEPRulesEngine` dynamically and does not embed them; add the matching core XCFrameworks from the [aepsdk-core-ios releases](https://github.com/adobe/aepsdk-core-ios/releases) to your app as well.

## Development

The `AEPAnalytics` framework target in `AEPAnalytics.xcodeproj` (used by `make archive` to build `AEPAnalytics.xcframework`) compiles and links against the released core XCFrameworks. To download them after cloning the project, run the following command from the root directory:

```shell
make setup-deps
```

This downloads `AEPCore`, `AEPServices` and `AEPRulesEngine` from the [aepsdk-core-ios release](https://github.com/adobe/aepsdk-core-ios/releases) pinned by `AEPCORE_VERSION` in the `Makefile` into the git-ignored `.deps` folder. `make archive`, `make open` and the other framework build targets run it automatically. To use another core release, pass the version, for example `make setup-deps AEPCORE_VERSION=5.13.0`.

### Open the Xcode project

To open the project in Xcode, run the following command from the root directory of the repository:

```shell
make open
```

### Sample apps

The `TestAppiOS`, `TestApptvOS` and `TestAppExt` (File Provider extension) sample apps live in the Swift Package Manager project `TestApps/AEPAnalyticsTestApp.xcodeproj`. It uses this checkout of `AEPAnalytics` as a local package and fetches `AEPCore` (including `AEPServices`, `AEPIdentity` and `AEPLifecycle`) and (for the iOS app) `AEPAssurance` from their GitHub repositories. To open it, or to build both apps, run:

```shell
make open-app
make build-sample-apps
```

### Command line integration

To run all test suites from the command line, use the following command:

```shell
make test
```

Tests run from the Swift Package Manager test project `TestApps/AEPAnalyticsSPMTests/AEPAnalyticsSPMTests.xcodeproj`. It uses this checkout of `AEPAnalytics` as a local package and fetches `AEPCore` and the test-only `AEPTestUtils` package from their GitHub repositories; no sibling checkouts are needed. To try a local change in one of those packages, drag its folder into the open project in Xcode (local package override) and do not commit that change.

`AEPTestUtils` is never a dependency of `Package.swift`; run `make check-test-setup` to verify the test setup and that `AEPAnalytics.xcodeproj` compiles the same files as `Package.swift`. If the repository lives in a privacy-protected folder (for example `~/Documents`), pass a DerivedData path outside of it, for example `make test TEST_DERIVED_DATA=~/Library/Developer/Xcode/DerivedData/AEPAnalyticsSPMTests`.

### Code style

This project uses [SwiftLint](https://github.com/realm/SwiftLint) to check and enforce Swift style and conventions. Install it with [Homebrew](https://brew.sh) (`brew install swiftlint`); `make lint` and `make lint-autocorrect` use the `swiftlint` found on your `PATH`.

## Documentation

Additional documentation for usage and SDK architecture can be found under the [Documentation](Documentation) directory.

## Contributing

Contributions are welcomed! Read the [Contributing Guide](./.github/CONTRIBUTING.md) for more information.

## Kept until aepsdk-commons is fixed

The GitHub workflows (`build-and-test.yml`, `release.yml`, `update_versions.yml`) call the shared [aepsdk-commons](https://github.com/adobe/aepsdk-commons) workflows, which still run CocoaPods steps. Until those steps become optional, this repository keeps a stub `Gemfile` (for `bundle install`) and the no-op `make ci-pod-install` and `make test-podspec` targets. CocoaPods is not used anywhere else.

## Licensing

This project is licensed under the Apache V2 License. See [LICENSE](LICENSE) for more information.
