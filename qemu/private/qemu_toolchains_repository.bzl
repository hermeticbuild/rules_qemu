"""Repositories for QEMU toolchains."""

_USER_TOOLCHAINS_BUILD = """\
load("@rules_qemu//qemu:declare_toolchains.bzl", "declare_toolchains")

package(default_visibility = ["//visibility:public"])

EXEC_PLATFORMS = [
    ("linux", "x86_64"),
    ("linux", "aarch64"),
    ("macos", "aarch64"),
]

TARGET_PLATFORMS = [
    ("linux", "aarch64"),
    ("linux", "arm"),
    ("linux", "armv7"),
    ("linux", "i386"),
    ("linux", "mips64"),
    ("linux", "ppc"),
    ("linux", "ppc32"),
    ("linux", "ppc64le"),
    ("linux", "riscv32"),
    ("linux", "riscv64"),
    ("linux", "s390x"),
    ("linux", "x86_32"),
    ("linux", "x86_64"),
]

declare_toolchains(
    exec_platforms = EXEC_PLATFORMS,
    target_platforms = TARGET_PLATFORMS,
)
"""

_SYSTEM_TOOLCHAINS_BUILD = """\
load("@rules_qemu//qemu:declare_toolchains.bzl", "declare_system_toolchains")

package(default_visibility = ["//visibility:public"])

EXEC_PLATFORMS = [
    ("linux", "x86_64"),
    ("linux", "aarch64"),
    ("macos", "aarch64"),
]

SYSTEM_TOOLCHAINS = [
{system_toolchains}
]

declare_system_toolchains(
    exec_platforms = EXEC_PLATFORMS,
    system_toolchains = SYSTEM_TOOLCHAINS,
)
"""

_SYSTEM_TOOLCHAIN_DEFAULTS_BUILD = """\
load("@rules_qemu//qemu:declare_toolchains.bzl", "EXEC_PLATFORM_TO_REPO_ARCH", "declare_system_toolchains")

package(default_visibility = ["//visibility:public"])

declare_system_toolchains(exec_platforms = EXEC_PLATFORM_TO_REPO_ARCH)
"""

def _qemu_toolchains_repository_impl(rctx):
    rctx.file("BUILD.bazel", _USER_TOOLCHAINS_BUILD)
    return rctx.repo_metadata(reproducible = True)

qemu_toolchains_repository = repository_rule(
    implementation = _qemu_toolchains_repository_impl,
)

def _qemu_system_toolchains_repository_impl(rctx):
    rctx.file(
        "BUILD.bazel",
        _SYSTEM_TOOLCHAINS_BUILD.format(
            system_toolchains = rctx.attr.system_toolchains,
        ),
    )
    rctx.file("defaults/BUILD.bazel", _SYSTEM_TOOLCHAIN_DEFAULTS_BUILD)
    if hasattr(rctx, "repo_metadata"):
        return rctx.repo_metadata(reproducible = True)
    return None

qemu_system_toolchains_repository = repository_rule(
    implementation = _qemu_system_toolchains_repository_impl,
    attrs = {
        "system_toolchains": attr.string(),
    },
)
