"""Rules for running target binaries through QEMU user-mode emulators."""

load("@bazel_lib//lib:transitions.bzl", "platform_transition_binary")
load("@hermetic_launcher//launcher:lib.bzl", "launcher")

_QEMU_TOOLCHAIN_TYPE = Label("//qemu:toolchain_type")

# The runner is a tool for the same execution platform as QEMU. Its target
# configuration therefore selects the right stub even for a foreign guest.
def _qemu_runner_impl(ctx):
    runner = ctx.actions.declare_file(ctx.label.name)
    path = launcher.to_rlocation_path(runner)
    launcher.compile_stub(
        ctx = ctx,
        embedded_args = [path + ".qemu", path + ".guest"],
        transformed_args = [0, 1],
        output_file = runner,
    )
    return [DefaultInfo(executable = runner)]

_qemu_runner = rule(
    implementation = _qemu_runner_impl,
    executable = True,
    toolchains = [
        launcher.finalizer_toolchain_type,
        launcher.template_toolchain_type,
    ],
)

def _qemu_binary_impl(ctx):
    qemu = ctx.toolchains[_QEMU_TOOLCHAIN_TYPE].qemu
    binary = ctx.attr.binary[DefaultInfo]
    binary_executable = binary.files_to_run.executable

    if not binary_executable:
        fail("qemu_binary requires an executable binary")

    executable = ctx.actions.declare_file(ctx.label.name)
    runner = ctx.executable.runner
    ctx.actions.symlink(output = executable, target_file = runner, is_executable = True)

    # Bind the runner's arguments here, where the guest toolchain and the
    # transitioned binary are available. Keep paths unique per wrapper.
    path = launcher.to_rlocation_path(runner)
    runfiles = ctx.runfiles(
        files = [qemu, binary_executable],
        root_symlinks = {
            path + ".qemu": qemu,
            path + ".guest": binary_executable,
        },
    ).merge(binary.default_runfiles)

    return [
        DefaultInfo(
            files = depset([executable]),
            executable = executable,
            runfiles = runfiles,
        ),
    ]

_qemu_binary = rule(
    implementation = _qemu_binary_impl,
    attrs = {
        "binary": attr.label(
            executable = True,
            cfg = "target",
            mandatory = True,
        ),
        "runner": attr.label(executable = True, cfg = "exec", mandatory = True),
    },
    executable = True,
    toolchains = [_QEMU_TOOLCHAIN_TYPE],
)

def qemu_binary(name, binary, target_platform, testonly = False, **kwargs):
    _qemu_runner(
        name = name + "_runner",
        tags = ["manual"],
        testonly = testonly,
    )

    _qemu_binary(
        name = name + "_raw",
        binary = binary,
        runner = name + "_runner",
        tags = ["manual"],
        testonly = testonly,
    )

    platform_transition_binary(
        name = name,
        binary = name + "_raw",
        target_platform = target_platform,
        testonly = testonly,
        **kwargs
    )
