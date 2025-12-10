#!/bin/bash

# Ensure esptool.py is installed/in path
if ! command -v esptool.py &> /dev/null; then
    echo "Error: esptool.py is not found. Please install it (pip install esptool) or check your PATH."
    exit 1
fi

echo "Scanning for ESP device... (Please wait)"

# Run esptool flash_id. Capture stdout and stderr.
RAW_OUTPUT=$(esptool.py flash_id 2>&1)

# Extract serial port from output
SERIAL_PORT=$(echo "$RAW_OUTPUT" | grep -o "Serial port [^ ]*" | awk '{print $3}')

# --- DETECT BOARD MANUFACTURER via USB ---
BOARD_MANUFACTURER="Unknown"
USB_CHIP=""

if [ ! -z "$SERIAL_PORT" ]; then
    # macOS detection using system_profiler
    if [[ "$OSTYPE" == "darwin"* ]]; then
        USB_INFO=$(system_profiler SPUSBDataType 2>/dev/null | grep -A 20 "$SERIAL_PORT")
        
        # Try alternative approach - get all USB serial devices
        if [ -z "$USB_INFO" ]; then
            # Extract device name from serial port (e.g., cu.usbserial-0001 -> usbserial)
            DEVICE_HINT=$(basename "$SERIAL_PORT" | sed 's/cu\.//' | sed 's/tty\.//' | cut -d'-' -f1)
            USB_INFO=$(system_profiler SPUSBDataType 2>/dev/null | grep -B 5 -A 15 -i "serial\|uart\|usb")
        fi
        
        # Check for specific manufacturers in USB device info
        if echo "$USB_INFO" | grep -iq "Silicon Labs"; then
            USB_CHIP="CP210x (Silicon Labs)"
        elif echo "$USB_INFO" | grep -iq "CH340\|CH341\|QinHeng\|wch.cn"; then
            USB_CHIP="CH340 (WCH)"
        elif echo "$USB_INFO" | grep -iq "FTDI"; then
            USB_CHIP="FTDI"
        elif echo "$USB_INFO" | grep -iq "Prolific"; then
            USB_CHIP="PL2303 (Prolific)"
        fi
        
        # Detect board manufacturer from product strings
        if echo "$USB_INFO" | grep -iq "Espressif"; then
            BOARD_MANUFACTURER="Espressif (Official)"
        elif echo "$USB_INFO" | grep -iq "Seeed\|Seeedstudio"; then
            BOARD_MANUFACTURER="Seeed Studio"
        elif echo "$USB_INFO" | grep -iq "Elecrow"; then
            BOARD_MANUFACTURER="Elecrow"
        elif echo "$USB_INFO" | grep -iq "Adafruit"; then
            BOARD_MANUFACTURER="Adafruit"
        elif echo "$USB_INFO" | grep -iq "SparkFun"; then
            BOARD_MANUFACTURER="SparkFun"
        elif echo "$USB_INFO" | grep -iq "M5Stack"; then
            BOARD_MANUFACTURER="M5Stack"
        elif echo "$USB_INFO" | grep -iq "LilyGO\|TTGO"; then
            BOARD_MANUFACTURER="LilyGO / TTGO"
        elif echo "$USB_INFO" | grep -iq "Waveshare"; then
            BOARD_MANUFACTURER="Waveshare"
        elif echo "$USB_INFO" | grep -iq "DFRobot"; then
            BOARD_MANUFACTURER="DFRobot"
        elif echo "$USB_INFO" | grep -iq "Heltec"; then
            BOARD_MANUFACTURER="Heltec"
        fi
        
    # Linux detection using lsusb and udevadm
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if command -v lsusb &> /dev/null; then
            # Get device info
            if command -v udevadm &> /dev/null; then
                USB_INFO=$(udevadm info -q property -n "$SERIAL_PORT" 2>/dev/null)
                VID=$(echo "$USB_INFO" | grep "ID_VENDOR_ID=" | cut -d'=' -f2)
                PID=$(echo "$USB_INFO" | grep "ID_MODEL_ID=" | cut -d'=' -f2)
                VENDOR_NAME=$(echo "$USB_INFO" | grep "ID_VENDOR=" | cut -d'=' -f2)
                MODEL_NAME=$(echo "$USB_INFO" | grep "ID_MODEL=" | cut -d'=' -f2)
                
                # Identify USB chip
                if echo "$VENDOR_NAME" | grep -iq "Silicon_Labs"; then
                    USB_CHIP="CP210x (Silicon Labs)"
                elif echo "$VENDOR_NAME" | grep -iq "QinHeng\|wch.cn" || [[ "$VID" == "1a86" ]]; then
                    USB_CHIP="CH340 (WCH)"
                elif echo "$VENDOR_NAME" | grep -iq "FTDI"; then
                    USB_CHIP="FTDI"
                fi
                
                # Identify board manufacturer
                if echo "$VENDOR_NAME $MODEL_NAME" | grep -iq "Espressif"; then
                    BOARD_MANUFACTURER="Espressif (Official)"
                elif echo "$VENDOR_NAME $MODEL_NAME" | grep -iq "Seeed"; then
                    BOARD_MANUFACTURER="Seeed Studio"
                elif echo "$VENDOR_NAME $MODEL_NAME" | grep -iq "Elecrow"; then
                    BOARD_MANUFACTURER="Elecrow"
                fi
            fi
        fi
    fi
fi

# Check connection
if [[ $RAW_OUTPUT == *"A fatal error occurred"* ]] || [[ $RAW_OUTPUT == *"Could not open port"* ]]; then
    echo "❌ Error: Could not connect to an ESP device."
    echo "   - Check your USB cable (some are power-only!)."
    echo "   - Hold the BOOT button while connecting if detection fails."
    exit 1
fi

# --- CLEANUP FUNCTION ---
# Removes ANSI color codes and carriage returns for cleaner parsing
clean_text() {
    sed -r "s/\x1B\[([0-9]{1,2}(;[0-9]{1,2})?)?[mGK]//g" | tr -d '\r'
}

# --- PARSING ---

# 1. Detect Model
CHIP_MODEL=$(echo "$RAW_OUTPUT" | clean_text | grep "Detecting chip type" | sed 's/.*type... //')

# 2. Detect Silicon
SILICON_INFO=$(echo "$RAW_OUTPUT" | clean_text | grep "Chip is" | sed 's/Chip is //g')

# 3. Detect Features

FEATURES=$(echo "$RAW_OUTPUT" | clean_text | grep "Features:" | sed 's/Features: //g')

# 4. Detect Crystal
CRYSTAL=$(echo "$RAW_OUTPUT" | clean_text | grep "Crystal is" | awk '{print $3}')

# 5. Detect MAC
MAC_ADDR=$(echo "$RAW_OUTPUT" | clean_text | grep "MAC:" | awk '{print $2}')

# 6. Detect Flash Size
FLASH_SIZE=$(echo "$RAW_OUTPUT" | clean_text | grep "Detected flash size:" | awk -F ': ' '{print $2}')

# 6b. Detect Flash Manufacturer & ID
FLASH_MANUF=$(echo "$RAW_OUTPUT" | clean_text | grep "Manufacturer:" | awk -F ': ' '{print $2}')
FLASH_ID=$(echo "$RAW_OUTPUT" | clean_text | grep "Device:" | awk -F ': ' '{print $2}')

# 7. Detect PSRAM (Pseudo Static RAM)
if [[ "$FEATURES" == *"PSRAM"* ]]; then
    PSRAM_STATUS="Yes (Embedded)"
    PSRAM_DETAIL=$(echo "$FEATURES" | grep -o "Embedded PSRAM [0-9]*MB")
    if [ ! -z "$PSRAM_DETAIL" ]; then
        PSRAM_STATUS="$PSRAM_DETAIL"
    fi
else
    PSRAM_STATUS="No / External (Not detectable via esptool)"
fi

# --- CLEANUP FEATURES LIST ---
FEATURES=$(echo "$FEATURES" | sed 's/240MHz, //g' | sed 's/160MHz, //g') # Remove speed
FEATURES=$(echo "$FEATURES" | sed 's/Embedded PSRAM, //g' | sed 's/Embedded PSRAM//g') # Remove PSRAM

# Fallbacks
if [ -z "$CHIP_MODEL" ]; then CHIP_MODEL="Unknown"; fi
if [ -z "$FLASH_SIZE" ]; then FLASH_SIZE="Unknown/External"; fi

# --- DETERMINE RATED MAX SPEED ---
MAX_SPEED="Unknown"

if [[ "$CHIP_MODEL" == *"ESP32-S3"* ]]; then MAX_SPEED="240 MHz"
elif [[ "$CHIP_MODEL" == *"ESP32-S2"* ]]; then MAX_SPEED="240 MHz"
elif [[ "$CHIP_MODEL" == *"ESP32-C3"* ]]; then MAX_SPEED="160 MHz (RISC-V)"
elif [[ "$CHIP_MODEL" == *"ESP32-C6"* ]]; then MAX_SPEED="160 MHz (RISC-V)"
elif [[ "$CHIP_MODEL" == *"ESP32-C2"* ]]; then MAX_SPEED="120 MHz"
elif [[ "$CHIP_MODEL" == *"ESP32-H2"* ]]; then MAX_SPEED="96 MHz"
elif [[ "$CHIP_MODEL" == "ESP32" ]]; then MAX_SPEED="240 MHz (Dual Core)"
fi

if [[ "$MAX_SPEED" == "Unknown" ]]; then
    if [[ "$SILICON_INFO" == *"ESP32-D0WD"* ]]; then
         CHIP_MODEL="ESP32 (Original)"
         MAX_SPEED="240 MHz (Dual Core)"
    fi
fi

# --- FINAL REPORT ---

echo ""
echo "=========================================="
echo "       ESP32 DEVICE SPEC REPORT           "
echo "=========================================="
echo "  • Serial Port : $SERIAL_PORT"
if [ ! -z "$USB_CHIP" ]; then
echo "  • USB Chip    : $USB_CHIP"
fi
echo "  • Manufacturer: $BOARD_MANUFACTURER"
echo "  • Model       : $CHIP_MODEL"
echo "  • Silicon     : $SILICON_INFO"
echo "  • Flash Size  : $FLASH_SIZE"
if [ ! -z "$FLASH_MANUF" ]; then
echo "  • Flash Mfg   : $FLASH_MANUF"
fi
if [ ! -z "$FLASH_ID" ]; then
echo "  • Flash ID    : $FLASH_ID"
fi
echo "  • PSRAM       : $PSRAM_STATUS"
echo "  • Crystal     : $CRYSTAL"
echo "  • Rated Speed : $MAX_SPEED"
echo "  • MAC Address : $MAC_ADDR"
echo "  • Features    : $FEATURES"
echo "=========================================="
echo ""
