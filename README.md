# AYN-Odin-3-Microphone-Fix-On-Wired-Earphones
Fixes Microphone on certain wired earphones

## Requirements:

•Need root on device
•Need Magisk 
•Only works with AYN Odin 3

## How To Use:

Install the .zip file in release using the Magisk manager

## Fixing the earphone volume buttons

On the Odin 3 the volume buttons on a wired earphone remote may not work, even on stock firmware.
The kernel can send keycodes for them (for example `BTN_2`/`BTN_3`) that no key layout maps, so Android ignores the presses.
The module includes a button mapper that records the codes your earphones actually send and writes a matching key layout:

1. Install the module and reboot.
2. Plug in the wired earphones.
3. In the Magisk app, open Modules and tap **Action** on *Mic Fix*.
   You can also run `su -c sh /data/adb/modules/odin3_headset_fix/action.sh` from a terminal.
4. Press the middle, volume up and volume down buttons when asked.
5. Reboot.

If the mapper reports that no presses reached the kernel, or that two buttons send the same code, the kernel can't tell those buttons apart.
A key layout can't fix that, and the mapper changes nothing.

## Sound quality (v3.2)

By default the Odin 3 runs the wired headphone amplifier in its ultra-low-power mode (`CLS_H_ULP`) and the earphone mic in low-power mode (`ADC_LP`).
From v3.2 the module switches them to HiFi mode while wired earphones are in use:

- Earphone playback uses `RX HPH Mode` = `CLS_H_HIFI`, for a lower noise floor and less distortion.
- The earphone mic uses `TX1 MODE` = `ADC_HIFI`.

The speakers and built-in mics are unchanged. The cost is slightly higher battery use while wired earphones are in use.
