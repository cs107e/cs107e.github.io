---
title: 'Guide: Install developer tools on macOS'
toc: true
---

<script>
$().ready(function() {
    var elems = document.getElementsByClassName('language-console');
    for (const elem of elems) elem.className += ' console-mac';
});
</script>

These are the instructions for installing the development tools on macOS. We peppered the instructions with <i class="icon-check-square-o"></i> __Check__ steps that confirm your progress. Use each to validate a step before moving on.  If you hit a snag, stop and reach out (forum, office hours) and we can help you out!

## Install Homebrew/Xcode

To ease the installation process, we are using Homebrew.
[Homebrew](http://brew.sh/) is a popular [package
manager](https://en.wikipedia.org/wiki/Package_manager) for macOS.

If you already use Homebrew, skip to the next section; otherwise follow these steps.

- Homebrew requires the Xcode command line tools which can be installed by running the command below.
    ```console
    $ xcode-select --install
    ```

- Install Homebrew by running this command.
    ```console
    $ /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    ```

{% include checkstep.html content="confirm Homebrew installation" %}
```console
$ brew -v
Homebrew 5.1.0
```
Fine if your version number is newer!

## Install riscv toolchain and xfel
We prepared a brew package containing the cross-compile toolchain (gcc, binutils, gdb) and the xfel
utility needed to compile and run programs on the Mango Pi.

{% comment %}
If you installed our older package `riscv-gnu-toolchain-13` in a previous quarter, first uninstall it. The two packages install tools with the same names and cannot both be installed.
```console
$ brew uninstall riscv-gnu-toolchain-13
```
{% endcomment %}

Use homebrew to install our custom brew package.
```console
$ brew install cs107e/cs107e/riscv-gnu-toolchain-14
```

{% include checkstep.html content="confirm compiler" %}
```console?prompt=$
$ brew info riscv-gnu-toolchain-14
==> cs107e/cs107e/riscv-gnu-toolchain-14: stable 14.2.0 (bottled)
RISC-V bare-metal toolchain for CS107e (gcc, binutils, gdb, xfel)
https://cs107e.github.io/guides/install/
 ... blah blah blah ...
Installed (on request)
 ... blah blah blah ...

$ riscv64-unknown-elf-gcc --version
riscv64-unknown-elf-gcc (GCC) 14.2.0
Copyright (C) 2024 Free Software Foundation, Inc.
This is free software; see the source for copying conditions.  There is NO
warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
```

{% include checkstep.html content="confirm debugger" %}
```console?prompt=$
$ riscv64-unknown-elf-gdb --version
GNU gdb (GDB) 18.1
Copyright (C) 2026 Free Software Foundation, Inc.
 ... blah blah blah ...
```

{% include checkstep.html content="confirm xfel" %}

```console?prompt=$
$ xfel
xfel(v1.3.2) - https://github.com/xboot/xfel
usage:
    xfel version                                        - Show chip version
    xfel hexdump <address> <length>                     - Dumps memory region in hex
    xfel dump <address> <length>                        - Binary memory dump to stdout
    ... blah blah blah ...
```

## Installation complete

Nice job! Head back to the [main installation guide](../devtools) to do one last set of checks.