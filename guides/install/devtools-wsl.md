---
title: 'Guide: Install developer tools on Windows WSL'
toc: true
---

<script>
$().ready(function() {
    var elems = document.getElementsByClassName('language-console');
    for (const elem of elems) elem.className += ' console-ubuntu';
});
</script>

These are the instructions for installing the developer tools into your Windows Subsystem for Linux (WSL) environment. We peppered the installation instructions with <i class="icon-check-square-o"></i> __Check__ steps that confirm your progress. Use each to validate a step before moving on.  If you hit a snag, stop and reach out (forum, office hours) and we can help you out!

## Requirements
> __Got WSL?__ By now you should already have installed WSL. If you haven't, first follow the [WSL installation guide](../wsl-setup) and then come back here to install the developer tools.
{: .callout-warning}

__Note: all terminal commands below should be entered in the WSL terminal__! To open one, launch Terminal from the Start menu and choose Ubuntu from the dropdown arrow next to the `+` tab (or type `wsl` in a PowerShell tab).

Before starting, confirm that you are running an appropriate version of Ubuntu and WSL.

{% include checkstep.html content="confirm Ubuntu and WSL version 1" %}
```console
$ lsb_release -a
No LSB modules are available.
Distributor ID: Ubuntu
Description:    Ubuntu 26.04.1 LTS
Release:        26.04
Codename:       resolute
$ powershell.exe "wsl --list --verbose"
  NAME              STATE       VERSION
 *Ubuntu-26.04      Running     1
```
> __Be sure you have WSL version 1__
> WSL version 2 is not compatible with the tools we use in this course.
{: .callout-warning}

## Install riscv toolchain and prerequisites

1. Install prerequisites and base toolchain.
    ```console
    $ sudo apt install -y build-essential gcc-riscv64-unknown-elf libarchive-tools libexpat1 curl
    ```

1. Download archive of our custom debugger build and extract files into place.
    ```console
    $ curl -fLO https://github.com/cs107e/homebrew-cs107e/releases/download/wsl-tools/riscv64-gdb-wsl.tar.xz
    $ sudo bsdtar -xvf riscv64-gdb-wsl.tar.xz -C /usr/local/bin   # bsdtar, GNU tar doesn't work under WSL1
    $ rm riscv64-gdb-wsl.tar.xz  # remove archive, not needed
    ```
{% comment %}
REMINDER TO SELF (Winter 2027, Ubuntu 26.04): GNU tar on 26.04 extracts files using the openat2 syscall, which WSL1 does not implement. Every file fails with "Cannot open: Function not implemented" (strace shows openat2 -> ENOSYS), anywhere in the filesystem, and sudo does not help. bsdtar (package libarchive-tools) uses plain openat and works fine, so we use it here for the gdb archive, which goes into /usr/local/bin. The xfel archive goes onto /mnt/c instead, so there we use Windows tar.exe. Do NOT switch the gdb step to tar.exe: it can't set Linux exec bits or root ownership, and Windows programs shouldn't write into the WSL1 Linux filesystem. Revisit if a future GNU tar falls back to openat on ENOSYS.
{% endcomment %}

{% include checkstep.html content="confirm compiler and debugger with simulator" %}
```console
$ riscv64-unknown-elf-gcc --version
riscv64-unknown-elf-gcc (14.2.0+19) 14.2.0
Copyright (C) 2024 Free Software Foundation, Inc.
```

```console?prompt=(gdb),$
$ riscv64-unknown-elf-gdb
GNU gdb (GDB) 18.1
... blah blah blah ...
(gdb) target sim
Connected to the simulator.
(gdb) quit
```
## Install xfel

Next, we need to install xfel (<https://github.com/xboot/xfel>), which is the tool that we use to communicate with your Pi. This tool must be installed into the Windows filesystem. Follow the steps below exactly.

1. Set the variable `WINHOME` to the path of your __Windows__ home folder (this is NOT the same as your Ubuntu home directory!). The command below asks Windows for the location, so there is nothing to edit; copy and paste it exactly. Use `echo` to confirm it printed the path of your Windows home folder.
    ```console
    $ WINHOME=$(wslpath "$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')")
    $ echo $WINHOME
    /mnt/c/Users/[your-windows-name]
    ```

1. Change to your Windows home folder, download the xfel archive, and unpack it.
    ```console
    $ cd "$WINHOME"
    $ curl -fLO https://github.com/cs107e/homebrew-cs107e/releases/download/wsl-tools/xfelWin32.tar.gz
    $ tar.exe -xvf xfelWin32.tar.gz     # use Windows tar to unpack
    $ rm xfelWin32.tar.gz               # done with archive, remove
    ```
1. Run the "zadig-2.9.exe" to install the USB device driver.
    ```console
    $ cd "$WINHOME/xfel"
    $ powershell.exe "./zadig-2.9.exe"  # open zadig application
    ```
    When zadig launches, it will pop up an alert to ask for permission to make changes to your drivers, be sure to click "yes".

1. In the Zadig window:
    - choose `Load Preset Device` from the `Device` menu, select the file `mangopi.cfg`, and click `Open`
    - confirm the window now matches the screenshot below: description `Mango Pi`, USB ID `1F3A` `EFE8`, and `libusbK` selected next to the green arrow
    - click the large button that says `Install Driver` or `Reinstall Driver`.
    The progress meter comes up for "Installing Driver...". Wait to confirm the installation successfully completes and then close zadig.

    ![zadig.exe popup](../images/zadig.png){: .w-75}

1. Now we will create a symbolic link for the xfel executable. This allows us to keep the executable in the Windows file system while still being able to call it from WSL (this arrangement is needed to avoid a painfully long antivirus scan by Windows Defender on every invocation of xfel).
    ```console
    $ sudo ln -sf "$WINHOME/xfel/xfel" /usr/local/bin
    ```

    xfel should now be findable on your wsl path:
    ```console
    $ which xfel          # find xfel command and report its path
    /usr/local/bin/xfel
    ```

{% include checkstep.html content="confirm xfel" %}

Confirm xfel is installed by running the command below.

```console?prompt=$
$ xfel
xfel(v1.3.2) - https://github.com/xboot/xfel
usage:
    xfel version                                        - Show chip version
    xfel hexdump <address> <length>                     - Dumps memory region in hex
    xfel dump <address> <length>                        - Binary memory dump to stdout
    ... blah blah blah ...
```

{% include checkstep.html content="confirm xfel communicates with Mango Pi" %}
A more robust test is to confirm that xfel can communicate with your Mango Pi.  If you have your Mango Pi in hand, connect it to a USB port on your laptop and use `xfel version` to read the chip id.

```console?prompt=$
$ xfel version
AWUSBFEX ID=0x00185900(D1/F133) dflag=0x44 dlength=0x08 scratchpad=0x00045000
```

If `xfel version` instead responds with `ERROR: xfel cannot connect to usb device: -12`, your installation is not quite right. Double-check that you have WSL __version 1__ (NOT version 2) and the zadig driver is properly installed. Retrace the steps above to correct the problem and use `xfel version` to confirm.


## Installation complete

Yay! You have a cross-compile tool chain and a working xfel. Head back to the [main installation guide](../devtools) to do one last set of checks.
