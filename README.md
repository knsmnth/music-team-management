# Worship Management App (Portable Dev Environment)

A comprehensive Worship Team Management & Song Viewer mobile/web application built with Flutter.

This project is fully refactored for **portable Flutter development** using **VS Code Dev Containers** and **Docker**, eliminating the need to install Android Studio, Java JDKs, or Flutter SDKs on host machines. Inspired by [bastlaca's architecture](https://medium.com/@bastlaca/how-i-built-a-portable-flutter-dev-environment-no-android-studio-required-f4908477180b).

---

## 🚀 Quick Start (No Android Studio Required)

### Prerequisites

1. **Docker Engine**: Install [Docker Desktop](https://www.docker.com/products/docker-desktop/), Rancher Desktop, or Podman on your host machine. Ensure Docker is running.
2. **VS Code**: Install [Visual Studio Code](https://code.visualstudio.com/).
3. **Dev Containers Extension**: Install the [Dev Containers extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) in VS Code.

---

### Step-by-Step Setup

1. **Clone & Open Workspace**:
   Open this workspace folder in VS Code.

2. **Reopen in Container**:
   - When prompted by VS Code, click **"Reopen in Container"**.
   - Or press `F1` (or `Ctrl+Shift+P` / `Cmd+Shift+P`), type `Dev Containers: Reopen in Container`, and hit `Enter`.

3. **Automatic Environment Build**:
   Docker will build the container environment (Debian Bookworm + Java 17 + Android CLI Tools + Flutter SDK 3.27.x).
   - Once initialized, VS Code automatically runs `flutter doctor` and `flutter pub get`.

---

## 📱 Debugging & Running the App

### Option A: Web Debugging (Instant UI Preview)
- Open `lib/main.dart`.
- Press `F5` or go to the **Run & Debug** side panel in VS Code.
- Select **`Flutter (Chrome)`** or **`Flutter (Web Server)`** target and click **Start Debugging**.

---

### Option B: Physical Android Device (Wi-Fi Debugging)

Because Android Emulators in containers are resource-heavy, physical device debugging over Wi-Fi is used.

1. Connect your Android device and host computer to the **same Wi-Fi network**.
2. Enable **Developer Options** and turn on **Wireless Debugging** on your phone.
3. In VS Code, run the preconfigured task:
   - Press `Ctrl+Shift+B` (or `F1` -> `Tasks: Run Task`).
   - Select **`ADB: Connect Wi-Fi Physical Device`**.
4. Enter the Wireless Debugging IP address & port shown on your phone screen when prompted.
5. In VS Code, select **`Flutter (Physical Device via Wi-Fi)`** launch configuration and press `F5`.

> **Note on ADB Key Persistence**:
> ADB authorization keys are mapped between `${localEnv:HOME}/.android` on the host and `/root/.android` inside the container. You only need to accept the "Allow Wireless Debugging" prompt on your phone once!

---

## 🛠️ VS Code Tasks

Quick tasks accessible via `F1` -> `Tasks: Run Task`:
- **`Flutter: Pub Get`**: Fetches all package dependencies.
- **`Flutter: Doctor`**: Runs Flutter environment checks inside the container.
- **`Flutter: Build Runner (Generate Code)`**: Generates code for Isar database and JSON serialization (`build_runner`).
- **`ADB: Connect Wi-Fi Physical Device`**: Connects physical Android device via wireless ADB.

