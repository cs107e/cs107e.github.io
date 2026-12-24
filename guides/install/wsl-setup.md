---
title: 'Guide: Set up Windows WSL'
toc: true
---

<script>
$().ready(function() {
    var elems = document.getElementsByClassName('language-console');
    for (const elem of elems) elem.className += ' console-ubuntu';
});
</script>

These are the instructions for setting up a development environment using the Windows Subsystem for Linux (WSL). We peppered the installation instructions with <i class="icon-check-square-o"></i> __Check__ steps that confirm your progress. Use each to validate a step before moving on.  If you hit a snag, stop and reach out (forum, office hours) and we can help you out!

You may need to restart your computer a few times throughout this process, so it’s a good idea to save all work before starting so you can restart when prompted.

## Requirements
Confirm that you are running an appropriate version of Windows 11. To find the version number, type `winver` into the start bar and run the command. A panel appears that reports the version information.

When we updated our installation instructions for __Winter 2027__, we tested on __Version 25H2__ of Windows 11.
> __Old Windows version? Stop here!__ If your version of Windows is earlier than what we tested (25H2), do not proceed with the installation instructions. Update to a compatible OS version first. If you need help, reach out to the staff.
{: .callout-danger-invert}

### Enable WSL Windows feature

Windows OS does not natively support the development tools used in this course. Enabling WSL (Windows Subsystem for Linux) allows you to run an Ubuntu instance on top of Windows. You will install the necessary development tools into the Ubuntu WSL environment and do your coursework there.

1. Type `features` into the start bar and open the Control panel to `Turn Windows features on or off`.
1. In the panel, find the checkbox `Windows Subsystem for Linux`. Check the box, and click `OK`. Wait for it to complete the requested changes and then restart your computer when prompted.

### Install Ubuntu 26.04

1. Open Terminal from the Start menu and enter the command below.
    ```powershell
    wsl --install -d Ubuntu-26.04 --version 1
    ```

    > __Be sure to install distro Ubuntu 26.04 and version WSL 1__
    > These exact settings are needed to support our software requirements.
    {: .callout-warning}

1. It will begin installing Ubuntu in this terminal window. Be patient while it works.
1. After the install completes, it starts Ubuntu, which will prompt you to create a username and password for the default user. Follow its prompts. The password won't echo when typed. Be sure to remember what you enter; sudo will ask for it in the next step.
1. Enter the commands below to update the Ubuntu package manager:

    ```console
    $ sudo dpkg-divert --rename --add /usr/bin/systemd-sysusers
    $ sudo ln -sf /usr/bin/true /usr/bin/systemd-sysusers
    $ sudo dpkg-divert --rename --add /usr/bin/systemd-machine-id-setup
    $ sudo ln -sf /usr/bin/true /usr/bin/systemd-machine-id-setup
    $ cat /proc/sys/kernel/random/uuid | tr -d - | sudo tee /etc/machine-id
    $ sudo apt update && sudo apt upgrade -y
    ```
{% comment %}
REMINDER TO SELF: systemd is janked under WSL version 1. Call to systemd-sysusers will fail which errors out on package install. systemd isn't even used in WSL 1, safe to disregard, the trick is to do in a way that doesn't generate a bunch of scary warnings and/or block other installs. We use dpkg-divert to redirect future updates to systemd-sysusers, then replace systemd-sysusers with a no-op.  This clever solution brought to you by Michael Chang.  26.04 also needs systemd-machine-id-setup stubbed (fails 'Cannot open /etc/machine-id: Bad file descriptor' on WSL1), so we write /etc/machine-id by hand from the kernel's random UUID
{% endcomment %}
The update procedure is very chatty; expect a lot of long-winded unix-babble. You will likely see red lines containing `Failed to read` and the name of a `.conf` file; these are harmless, the result of systemd not being supported under WSL1. What matters is how it ends: confirm that the final lines do not include any `Error:`.

{% include checkstep.html content="confirm Ubuntu and WSL version 1" %}
Use the commands below to confirm the correct versions of Ubuntu and WSL.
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

{%- comment %}
2027: was able to use usbipd to achieve serial port pass-through under WSL2 as proof-of-concept (for both CP2102/tio and xfel), I only lightly tested it. The setup is pretty janky (requires bind + running process to auto-attach), so plan to continue using WSL1 & access to USB on the Windows side.
{%- endcomment %}

You now have an up-to-date version of Ubuntu running in WSL on top of your Windows OS.

<a name="files"></a>
### Accessing WSL files from Windows

It is important to recognize that WSL hosts its own file system. The files you access within the WSL terminal are separate from your regular Windows file system. You can access the WSL files in the Windows File Explorer by changing to a particular directory in the WSL terminal and running the command below:

```console
$ explorer.exe .
```

This command opens a window in File Explorer that shows the files in the current WSL directory (`.` is shorthand for the current directory). Windows applications can now access these files, such as to edit a WSL text file using your favorite Windows text editor. Nifty!

## WSL setup complete

Nice job! You now have an Ubuntu instance available on top of Windows. This is where you will do all of your development work for this course.

Whenever you want a WSL terminal, launch Terminal from the Start menu and choose Ubuntu from the dropdown arrow next to the `+` tab (or type `wsl` in a PowerShell tab). Tip: to have Terminal always open directly into Ubuntu, go to Terminal __Settings__ > __Startup__ and set __Default profile__ to Ubuntu.
