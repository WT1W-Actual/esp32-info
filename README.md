# ESP32 Info Tool

A comprehensive bash script that detects and displays detailed information about any connected ESP32 device, including board manufacturer, chip specifications, and USB connection details.

## Features

- 🔍 **Auto-detects** all ESP32 variants (ESP32, ESP32-S2, ESP32-S3, ESP32-C3, ESP32-C6, etc.)
- 📍 **Shows serial port** the device is connected to
- 🏭 **Identifies board manufacturer** (Espressif, Seeed Studio, Elecrow, Adafruit, etc.)
- 🔌 **Detects USB-to-serial chip** type (CP210x, CH340, FTDI, etc.)
- 💾 **Reports flash memory** size and manufacturer
- 🧠 **Shows PSRAM** availability and size
- ⚡ **Displays chip specifications** including crystal frequency and rated CPU speed
- 🏷️ **Extracts MAC address** and silicon revision

## Requirements

- **Python 3** (for esptool)
- **esptool.py** - Install with:
  ```bash
  pip install esptool
  ```

### Platform-Specific Requirements

- **macOS**: No additional requirements (uses built-in `system_profiler`)
- **Linux**: Optionally install `lsusb` and `udevadm` for better manufacturer detection

## Installation

1. Download the script:
   ```bash
   curl -O https://raw.githubusercontent.com/YOUR_USERNAME/esp32-info/main/esp-info.sh
   ```

2. Make it executable:
   ```bash
   chmod +x esp-info.sh
   ```

3. Run it:
   ```bash
   ./esp-info.sh
   ```

## Usage

Simply connect your ESP32 device via USB and run:

```bash
./esp-info.sh
```

### Example Output

```
Scanning for ESP device... (Please wait)

==========================================
       ESP32 DEVICE SPEC REPORT           
==========================================
  • Serial Port : /dev/cu.usbserial-0001
  • USB Chip    : CH340 (WCH)
  • Manufacturer: Seeed Studio
  • Model       : ESP32-S3
  • Silicon     : ESP32-S3 (revision v0.1)
  • Flash Size  : 8MB
  • Flash Mfg   : XMC (20h)
  • Flash ID    : 4017h
  • PSRAM       : Embedded PSRAM 8MB
  • Crystal     : 40MHz
  • Rated Speed : 240 MHz
  • MAC Address : 34:85:18:xx:xx:xx
  • Features    : WiFi BGN, BLE
==========================================
```

## Detected Board Manufacturers

The script can identify boards from the following manufacturers:

- 🏭 **Espressif** (Official development boards)
- 🌱 **Seeed Studio**
- 🦅 **Elecrow**
- 🎨 **Adafruit**
- ⚡ **SparkFun**
- 📦 **M5Stack**
- 🦋 **LilyGO / TTGO**
- 🌊 **Waveshare**
- 🤖 **DFRobot**
- 📡 **Heltec**

## Detected USB-to-Serial Chips

- CP210x (Silicon Labs)
- CH340/CH341 (WCH)
- FTDI
- PL2303 (Prolific)

## Supported ESP32 Variants

- ESP32 (Original)
- ESP32-S2
- ESP32-S3
- ESP32-C2
- ESP32-C3
- ESP32-C6
- ESP32-H2

## Troubleshooting

### "esptool.py is not found"
Install esptool:
```bash
pip install esptool
```

### "Could not connect to an ESP device"
- Check your USB cable (some cables are power-only)
- Try holding the BOOT button while connecting
- Check that the device appears in `ls /dev/tty*` (Linux/macOS) or Device Manager (Windows)

### "Unknown" manufacturer
- The script relies on USB device strings which vary by manufacturer
- Some clone boards may not identify their manufacturer
- Generic development boards often show as "Unknown"

### Permission denied on Linux
Add your user to the dialout group:
```bash
sudo usermod -a -G dialout $USER
```
Then log out and back in.

## How It Works

1. Runs `esptool.py flash_id` to query the connected ESP32
2. Parses the output to extract chip specifications
3. Queries USB device information via system tools
4. Cross-references USB vendor/product strings against known manufacturers
5. Formats and displays all gathered information

## Contributing

Contributions are welcome! If you have:
- Additional manufacturer detection patterns
- Support for new ESP32 variants
- Bug fixes or improvements

Please open an issue or submit a pull request.

## License

MIT License - See [LICENSE](LICENSE) file for details

## Credits

This script uses [esptool.py](https://github.com/espressif/esptool) by Espressif Systems to communicate with ESP32 devices.

## Related Projects

- [esptool](https://github.com/espressif/esptool) - Official Espressif flashing tool
- [ESP-IDF](https://github.com/espressif/esp-idf) - Official ESP32 development framework
- [PlatformIO](https://platformio.org/) - Cross-platform IDE for embedded development
