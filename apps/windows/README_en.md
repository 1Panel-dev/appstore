## Introduction

Windows inside a Docker container.

## Features
 
- ISO downloader
- KVM acceleration
- Web-based viewer

> [!TIP]
>
> After a successful operating system installation, the first startup should include a normal shutdown within Windows to complete the entire installation process, thereby avoiding the need to reinstall Windows when the container is next started.
>
> Before restarting the container, it is recommended to configure the application parameters to RDP only, to protect the Windows system and prevent malicious intrusions.

Detailed documentation can be found at: [https://github.com/dockur/windows](https://github.com/dockur/windows)
