# cmake-fetchonce

Reusable CMake helpers and `Find*.cmake` modules that **fetch, build, and cache** third-party dependencies once in a shared global cache directory (`~/.cmake-fetchonce-global-cache` on Linux/macOS, `%USERPROFILE%\.cmake-fetchonce-global-cache` on Windows) so multiple projects and build configurations reuse prebuilt packages without re-downloading or recompiling.

## Features

- **`FetchAndPreparePackage.cmake`**: Downloads, builds, installs, and discovers CMake packages via `find_package(... CONFIG)` inside `GLOBAL_DEPS_CACHE` (keyed by package, version, OS, arch, compiler, and CRT).
- **`FetchCSourcePackage.cmake`**: Helper for small C/C++ libraries without an upstream `CMakeLists.txt` (generates `CMakeLists.txt`, `*Config.cmake`, and `*ConfigVersion.cmake`, then delegates to `fetch_and_prepare_package`).
- **`CleanCache.cmake`**: CLI script (`cmake -P CleanCache.cmake [-DPACKAGE=name] [-DVERSION=ver] [-DDRY_RUN=ON]`) to inspect or prune cached packages.
- **Included `Find*.cmake` Modules**: `Boost`, `Catch2`, `ZLIB`, `cxxopts`, `fkYAML`, `jwt-cpp`, `libpqxx`, `linenoise`, `magic_enum`, `nlohmann_json`, `reflectcpp`, `reproc`, `spdlog`, `Sqlpp11`, `twsapi`, `wxWidgets`.
- **Developer Helpers**: `SetupAutomaticClangTidyTargets.cmake`, `SetupAutomaticIwyuTargets.cmake`, `TargetEnableAsan.cmake`, `OptimizeExecutableForSize.cmake`, `GetAllTargets.cmake`.

## Usage

Add the directory to `CMAKE_MODULE_PATH` in your project's `CMakeLists.txt`:

```cmake
list(PREPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake-fetchonce")

find_package(Boost 1.90.0 REQUIRED)
find_package(Catch2 3.7.1 REQUIRED)
find_package(nlohmann_json 3.11.3 REQUIRED)
```

Override the default cache location if needed:

```bash
cmake -DGLOBAL_DEPS_CACHE=/path/to/cache ...
```

## License

MIT — see [LICENSE](LICENSE).
