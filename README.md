# SuperPOS

[Download the Windows demo](https://github.com/Mohamed-Elrefaey/supermarket-cachir/releases/download/v1.0-demo/SuperPOS-windows-demo.zip). It is a debug-signed sideload build with no printer support, and it needs no GitHub account.

Supermarket point of sale and inventory system for Windows, built with Flutter. It runs on the shop machine with a local SQLite database and prints receipts on a thermal printer.

![logo](assets/logo.png)

## What it does

- Point of sale with barcode input, held sales, discounts and multiple payment types
- Product catalogue with categories, units, pricing and barcode labels
- Goods receipts from suppliers, with partial delivery and purchase costs
- Stocktakes, stock transfers between locations, and expiry tracking
- Suppliers, customers and shift handling with cash reconciliation
- Reports and charts over sales, profit and stock movement
- Excel export, database backup and restore
- Arabic and English interface

## Tech stack

| Layer | Technology |
|---|---|
| UI | Flutter (Windows desktop) with `flutter_localizations` |
| State | Riverpod |
| Database | Drift over SQLite |
| Printing | `esc_pos_utils` / `esc_pos_printer`, `pdf` |
| Barcode | `flutter_barcode_listener`, `barcode_widget` |
| Charts | `fl_chart` |
| Models | `freezed`, `json_serializable` |
| Installer | Inno Setup, plus a Win32 named mutex so the installer can detect a running instance |

## Project structure

```
lib/
  core/      theme, settings, services, widgets, l10n
  data/      Drift database, tables, DAOs, repositories, services
  features/  pos, products, inventory, purchases, stocktake, transfers,
             suppliers, shifts, reports, dashboard, settings
pos_supermarket installer/   Inno Setup script, icon, built setup exe
```

## Run it

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows
```

## Build and install

```bash
flutter build windows --release
```

`pos_supermarket installer/VelocityPOS-Setup.iss` packages the release folder with Inno Setup. A built `MarketPOS-Setup-v1.0.0.exe` is already in `pos_supermarket installer/output/`, and `README_INSTALL.md` next to it covers the install steps.

## Notes

The app creates a named mutex at startup (`MarketPOSMutex`) so the installer blocks install and uninstall while the app is open. A backup of the database is taken on every startup and the last 7 are kept.

## Author

Built by [Mohamed Elrefaey](https://github.com/Mohamed-Elrefaey), Flutter developer.
[LinkedIn](https://www.linkedin.com/in/mohamed-elrefaey-flutter/) · [Portfolio](https://mohamedelrefaey.surge.sh)
