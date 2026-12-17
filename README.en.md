# Mengjing · 梦境

An independent mobile client maintained by 软饭, based on [DSH Go 2.0.0 with the startup fix](https://github.com/ccch1mneyyy/dsh-Go/tree/98ae869089dac4a2fd48b95e13cdd210083f384e). The app uses its own bundle ID, moon icon, light and dark themes, and an original animated fox called Yunzhao. It retains the DSH engine and tool protocols.

Version 1.0.0, modified 2026-12-17, changes the branding, interface, pet, iOS plugin management and build pipeline.

The iOS workflow builds unsigned device archives on macOS using Flutter 3.47.7 and Xcode 26. It verifies the upstream release checksum, reuses six engine frameworks and the base runtime, and applies the local plugin adapter. The app, UI, extensions, and phone controls are built from this repository. Artifacts require signing before device installation. No public release is created automatically.

Connect to the local host and open Settings → Plugins → Installed to import a trusted, pure JavaScript DSH plugin as an npm-packed .tgz. Verify its name and version, approve the installation, and restart the engine when prompted. Agent presets apply to new conversations. The optional Wujian plugin and all private preset material are distributed separately.

See [build instructions](README.md), [asset provenance](ASSETS.md), [AGPL-3.0](LICENSE), and [third-party notices](THIRD_PARTY_NOTICES.md). This project is independent of the upstream project and DeepSeek.
