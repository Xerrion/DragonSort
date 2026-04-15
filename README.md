<div align="center">

# Dragon Sort

*Master your inventory: a dragon-forged sorter for your bags, bank, and warbank.*

</div>

## 🐉 Features

- **4 Sort Algorithms**: Choose the strategy that fits your needs:
    - **Cycle Sort** (Default): Provably minimal item moves to reach the sorted state.
    - **Selection Sort**: Simple and reliable.
    - **Insertion Sort**: Great for nearly-sorted bags.
    - **Shell Sort**: Efficient for larger containers like the Warbank.
- **Full Container Coverage**: Sort bags, bank, reagent bag, and warbank independently or all at once.
- **Smart Stacking**: Automatically consolidates partial stacks before sorting to maximize your available space.
- **Configurable Sort Keys**: Complete control over sorting priority. Group by item type, quality, item level, name, or quantity in any order.
- **Junk Control**: Choose to place your vendor fodder at the very beginning or the very end of your bags.
- **Combat Safe**: Automatically defers any sort command issued during combat and executes it the moment you drop combat.
- **Minimal UI Footprint**: Accessible via a hideable minimap button, clean slash commands, and a robust AceConfig options panel.

## 🎮 Supported Versions

| Version         | Interface | Status       |
|:----------------|:----------|:-------------|
| TBC Anniversary | 20505     | ✅ Supported |
| Mists Classic   | 50503     | ✅ Supported |
| Retail          | 110207    | ✅ Supported |

## 📦 Installation

### Download

- [CurseForge](https://www.curseforge.com/wow/addons/dragon-sort) (Placeholder)
- [Wago](https://addons.wago.io/addons/dragon-sort) (Placeholder)
- [GitHub Releases](https://github.com/Xerrion/DragonSort/releases/latest)

### Manual Install

1. Download the latest release from one of the sources above.
2. Extract the `DragonSort` folder into your AddOns directory:
   ```text
   World of Warcraft/_retail_/Interface/AddOns/DragonSort/
   ```
3. Restart WoW or type `/reload`.

## ⌨️ Commands

Use `/ds` or `/dragonsort`.

| Command | What it does |
|:--------|:-------------|
| `/ds sort` | Sort using configured scope (default: bags) |
| `/ds sort bags` | Sort bags only |
| `/ds sort bank` | Sort bank (requires bank to be open) |
| `/ds sort reagent` | Sort reagent bag (Retail only) |
| `/ds sort warbank` | Sort warbank (Retail only) |
| `/ds sort all` | Sort all containers sequentially |
| `/ds stack` | Consolidate partial stacks without sorting |
| `/ds config` | Open the settings panel |
| `/ds help` | Show the help list |

## ⚙️ Configuration

- **General**: Toggle the minimap icon, set default sort scope, and manage combat deferral.
- **Sorting**: Select your preferred algorithm and toggle automatic stacking.
- **Filters**: Define the priority of sort keys (Quality > Type > Level, etc.) and junk placement.
- **Profiles**: Full AceDB-3.0 profile support to share settings across characters or accounts.

Access settings with `/ds config` or by clicking the minimap icon.

## 🤝 Contributing

Contributions are welcome! Please follow the existing code style (4-space indents, PascalCase files, camelCase locals). Refer to [AGENTS.md](AGENTS.md) in the repository for detailed technical standards and the development workflow.

## ❤️ Support

If you would like to support Dragon Sort, you can sponsor the project on [GitHub Sponsors](https://github.com/sponsors/Xerrion) or buy me a coffee on [Ko-fi](https://ko-fi.com/Xerrion).

## 📄 License

This project is licensed under the **MIT License**. See the [LICENSE](LICENSE) file for details.

Made with ❤️ by [Xerrion](https://github.com/Xerrion)
